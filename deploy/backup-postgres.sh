#!/bin/sh
# deploy/backup-postgres.sh — nightly encrypted PostgreSQL backup to Garage (DEP-001).
#
# Runs inside the compose `postgres` container as the Coolify scheduled task
# `lifeos-nightly-backup`, fetched from the pinned release tag at run time
# (see deploy/README.md §6):
#   curl -fsSL -o /tmp/lifeos-backup.sh https://raw.githubusercontent.com/mubtikr/lifeos/v0.30.0/deploy/backup-postgres.sh && sh /tmp/lifeos-backup.sh
# Restore smoke check (downloads the newest object, decrypts, verifies the
# gzip stream and dump-complete marker without touching the database):
#   curl -fsSL -o /tmp/lifeos-backup.sh https://raw.githubusercontent.com/mubtikr/lifeos/v0.30.0/deploy/backup-postgres.sh && sh /tmp/lifeos-backup.sh verify
#
# Required env (forwarded into the postgres service by docker-compose.yml):
#   POSTGRES_USER, POSTGRES_DB,
#   S3_ENDPOINT, S3_ACCESS_KEY_ID, S3_SECRET_ACCESS_KEY, S3_BUCKET,
#   BACKUP_ENCRYPTION_KEY
# Optional env:
#   S3_REGION (default garage), BACKUP_PREFIX (default daily),
#   BACKUP_DIR (default /tmp/lifeos-backups)
#
# Garage has no server-side encryption and no versioning: the dump is
# encrypted client-side (AES-256-CBC + PBKDF2) and stored under a dated key
#   ${BACKUP_PREFIX}/<yyyy-mm-dd>/lifeos-<stamp>.sql.gz.enc
set -eu

: "${POSTGRES_USER:=lifeos}"
: "${POSTGRES_DB:=lifeos}"
: "${S3_REGION:=garage}"
: "${BACKUP_PREFIX:=daily}"
: "${BACKUP_DIR:=/tmp/lifeos-backups}"

for name in S3_ENDPOINT S3_ACCESS_KEY_ID S3_SECRET_ACCESS_KEY S3_BUCKET BACKUP_ENCRYPTION_KEY; do
  eval "value=\${$name:-}"
  if [ -z "$value" ]; then
    echo "backup-error missing-env $name" >&2
    exit 1
  fi
done

if [ "${1:-}" = "verify" ]; then
  mkdir -p "$BACKUP_DIR"
  VERIFY_ENC="$BACKUP_DIR/lifeos-verify-$$.enc"
  trap 'rm -f "$VERIFY_ENC"' EXIT
  BACKUP_FILE="$VERIFY_ENC" BACKUP_PREFIX="$BACKUP_PREFIX" python3 - <<'PY'
import os

import boto3
from botocore.config import Config

client = boto3.session.Session().client(
    "s3",
    endpoint_url=os.environ["S3_ENDPOINT"],
    aws_access_key_id=os.environ["S3_ACCESS_KEY_ID"],
    aws_secret_access_key=os.environ["S3_SECRET_ACCESS_KEY"],
    region_name=os.environ["S3_REGION"],
    config=Config(signature_version="s3v4", s3={"addressing_style": "path"}),
)
prefix = os.environ["BACKUP_PREFIX"].rstrip("/") + "/"
bucket = os.environ["S3_BUCKET"]
response = client.list_objects_v2(Bucket=bucket, Prefix=prefix)
objects = [
    item
    for item in response.get("Contents", [])
    if item["Key"].endswith(".sql.gz.enc")
]
if not objects:
    raise SystemExit("backup-error no-backups")
latest = max(objects, key=lambda item: (item["LastModified"], item["Key"]))
path = os.environ["BACKUP_FILE"]
client.download_file(bucket, latest["Key"], path)
print(
    "backup-verify-target s3://%s/%s bytes=%d"
    % (bucket, latest["Key"], os.path.getsize(path))
)
PY
  BYTES="$(wc -c < "$VERIFY_ENC" | tr -d ' ')"
  if openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 -md sha256 \
    -pass env:BACKUP_ENCRYPTION_KEY -in "$VERIFY_ENC" \
    | gzip -dc | tail -c 200 | grep -q "PostgreSQL database dump complete"; then
    echo "backup-verify-ok bytes=$BYTES"
  else
    echo "backup-error verify-failed bytes=$BYTES" >&2
    exit 1
  fi
  exit 0
fi

STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
DAY="$(date -u +%Y-%m-%d)"
mkdir -p "$BACKUP_DIR"
PLAIN="$BACKUP_DIR/lifeos-$STAMP.sql"
GZ="$PLAIN.gz"
ENC="$GZ.enc"
trap 'rm -f "$PLAIN" "$GZ" "$ENC"' EXIT

pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" --no-owner --no-privileges > "$PLAIN"
gzip -9 -c "$PLAIN" > "$GZ"
rm -f "$PLAIN"

if ! gzip -dc "$GZ" | tail -c 200 | grep -q "PostgreSQL database dump complete"; then
  echo "backup-error dump-incomplete" >&2
  exit 1
fi

openssl enc -aes-256-cbc -salt -pbkdf2 -iter 200000 -md sha256 \
  -pass env:BACKUP_ENCRYPTION_KEY -in "$GZ" -out "$ENC"
rm -f "$GZ"

KEY="${BACKUP_PREFIX}/${DAY}/lifeos-${STAMP}.sql.gz.enc"
BYTES="$(wc -c < "$ENC" | tr -d ' ')"

BACKUP_KEY="$KEY" BACKUP_FILE="$ENC" python3 - <<'PY'
import os

import boto3
from botocore.config import Config

client = boto3.session.Session().client(
    "s3",
    endpoint_url=os.environ["S3_ENDPOINT"],
    aws_access_key_id=os.environ["S3_ACCESS_KEY_ID"],
    aws_secret_access_key=os.environ["S3_SECRET_ACCESS_KEY"],
    region_name=os.environ["S3_REGION"],
    config=Config(signature_version="s3v4", s3={"addressing_style": "path"}),
)
path = os.environ["BACKUP_FILE"]
with open(path, "rb") as body:
    client.put_object(
        Bucket=os.environ["S3_BUCKET"],
        Key=os.environ["BACKUP_KEY"],
        Body=body,
        ContentType="application/octet-stream",
    )
print(
    "backup-ok s3://%s/%s bytes=%d"
    % (os.environ["S3_BUCKET"], os.environ["BACKUP_KEY"], os.path.getsize(path))
)
PY

echo "backup-done $KEY bytes=$BYTES"
