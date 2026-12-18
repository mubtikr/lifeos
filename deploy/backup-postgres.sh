#!/bin/sh
# deploy/backup-postgres.sh — nightly encrypted PostgreSQL backup to Garage (DEP-001).
#
# Runs inside the compose `postgres` container (bind-mounted read-only at
# /usr/local/bin/lifeos-backup.sh) as the Coolify scheduled task
# `lifeos-nightly-backup`. Manual run on the host:
#   docker compose exec postgres sh /usr/local/bin/lifeos-backup.sh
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
