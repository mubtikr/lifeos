#!/usr/bin/env bash
# compute_version.sh — phase-based SemVer for LifeOS (TASK-011, Doc 09 v3.9).
#
# Computes the next release version from the merged PRs since the last v*
# tag. Conventional PR-title prefixes drive the bump:
#   fix:   -> patch
#   feat:  -> minor
#   ! / BREAKING CHANGE: -> major
# A PR labelled `phase-complete` whose title names "Phase N" bumps to
# (N + 1).0.0 — the Doc 05 phase plan mapped onto SemVer (phase 0 -> 1.0.0,
# phase 1 -> 2.0.0, ...). While phase 0 is open the scheme yields 0.x.y.
#
# A release is published only when the computed version advances past the
# last tag (monotonic guard); unrelated docs/chore PRs produce RELEASE=no.
#
# Usage:
#   compute_version.sh [--repo DIR] [--prs FILE] [--since ISO8601]
#                      [--last-tag vX.Y.Z|none]
#
# Without --prs, conventional commit subjects from git history are used
# (local fallback). Output is KEY=VALUE lines: RELEASE, VERSION, TAG,
# LAST_TAG, BUMP, REASON.
set -euo pipefail

REPO="."
PRS=""
SINCE=""
LAST_TAG=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --repo) REPO="$2"; shift 2 ;;
    --prs) PRS="$2"; shift 2 ;;
    --since) SINCE="$2"; shift 2 ;;
    --last-tag) LAST_TAG="$2"; shift 2 ;;
    -h|--help) sed -n '2,23p' "$0"; exit 0 ;;
    *) echo "compute_version.sh: unknown argument: $1" >&2; exit 2 ;;
  esac
done

if [[ -z "$LAST_TAG" ]]; then
  LAST_TAG="$(git -C "$REPO" tag --list 'v[0-9]*' --sort=-v:refname 2>/dev/null | head -n1 || true)"
  [[ -n "$LAST_TAG" ]] || LAST_TAG="none"
fi

if [[ -z "$SINCE" && "$LAST_TAG" != "none" ]]; then
  SINCE="$(git -C "$REPO" log -1 --format=%cI "$LAST_TAG" 2>/dev/null || true)"
fi

GIT_LOG=""
if [[ -z "$PRS" ]]; then
  # Local/offline fallback: subjects since the last tag (or all history).
  if [[ "$LAST_TAG" != "none" ]]; then
    GIT_LOG="$(git -C "$REPO" log --format=%s "${LAST_TAG}..HEAD" 2>/dev/null || true)"
  else
    GIT_LOG="$(git -C "$REPO" log --format=%s 2>/dev/null || true)"
  fi
fi

PRS="$PRS" SINCE="$SINCE" LAST_TAG="$LAST_TAG" GIT_LOG="$GIT_LOG" python3 - <<'PY'
import json, os, re, sys
from datetime import datetime, timezone

def parse_iso(value):
    if not value:
        return None
    try:
        parsed = datetime.fromisoformat(value.replace("Z", "+00:00"))
        if parsed.tzinfo is None:
            parsed = parsed.replace(tzinfo=timezone.utc)
        return parsed
    except ValueError:
        return None

def parse_version(tag):
    if not tag or tag == "none":
        return (0, 0, 0)
    m = re.match(r"^v?(\d+)\.(\d+)\.(\d+)$", tag.strip())
    if not m:
        sys.stderr.write(f"compute_version.sh: last tag is not SemVer: {tag}\n")
        sys.exit(2)
    return (int(m.group(1)), int(m.group(2)), int(m.group(3)))

last_tag = os.environ.get("LAST_TAG", "none")
since = parse_iso(os.environ.get("SINCE", ""))
prs_path = os.environ.get("PRS", "")

bump_rank = 0  # 0 none, 1 patch, 2 minor, 3 major
phase_major = None
reasons = []
breaking = False

def label_names(labels):
    names = []
    for label in labels or []:
        if isinstance(label, dict):
            names.append(str(label.get("name", "")))
        else:
            names.append(str(label))
    return [n.strip().lower() for n in names if n]

def is_phase_complete_labels(names):
    return any(
        n == "phase-complete" or re.match(r"^phase-\d+-complete$", n)
        for n in names
    )

def consider(title, labels, body, ident):
    global bump_rank, phase_major, breaking
    title = (title or "").strip()
    names = label_names(labels)
    if is_phase_complete_labels(names):
        # The queue applies `phase-complete` plus a machine-readable
        # `phase-N-complete` label (from the task's ClickUp phase-N tag).
        # Fall back to "Phase N" in the title for manual labels.
        phase = None
        for name in names:
            m = re.match(r"^phase-(\d+)-complete$", name)
            if m:
                phase = int(m.group(1))
                break
        if phase is None:
            m = re.search(r"phase\s+(\d+)", title, re.IGNORECASE)
            if m:
                phase = int(m.group(1))
        if phase is None:
            sys.stderr.write(
                "compute_version.sh: PR #%s carries a phase-complete label "
                "but neither a phase-N-complete label nor 'Phase N' in its "
                "title — cannot map the phase to (N+1).0.0\n" % ident
            )
            sys.exit(3)
        candidate = phase + 1
        phase_major = candidate if phase_major is None else max(phase_major, candidate)
        reasons.append(f"#{ident} phase-complete (Phase {phase}) -> {candidate}.0.0")
        return
    m = re.match(r"^([A-Za-z]+)(\([^)]*\))?(!)?:\s*", title)
    if not m:
        # Queue PRs are titled "[TASK-XXX] — Task Title" (Doc 08 naming), not
        # conventional commits. Every coding task is a product change: classify
        # it as feat (minor), unless the task title signals a fix (patch).
        if re.match(r"^\[TASK-[0-9]{3}[A-Z]?\]", title):
            if re.match(r"^\[TASK-[0-9]{3}[A-Z]?\] — \[?(fix|bugfix)\b", title, re.IGNORECASE):
                bump_rank = max(bump_rank, 1)
                reasons.append(f"#{ident} queue fix-task -> patch")
            else:
                bump_rank = max(bump_rank, 2)
                reasons.append(f"#{ident} queue task -> minor")
        return
    kind = m.group(1).lower()
    if m.group(3):
        bump_rank = max(bump_rank, 3)
        breaking = True
        reasons.append(f"#{ident} breaking ({kind}!)")
        return
    if kind == "feat":
        bump_rank = max(bump_rank, 2)
        reasons.append(f"#{ident} feat -> minor")
    elif kind == "fix":
        bump_rank = max(bump_rank, 1)
        reasons.append(f"#{ident} fix -> patch")
    if re.search(r"BREAKING[ -]CHANGE", body or ""):
        bump_rank = max(bump_rank, 3)
        breaking = True
        reasons.append(f"#{ident} BREAKING CHANGE footer -> major")

if prs_path:
    with open(prs_path, encoding="utf-8") as handle:
        prs = json.load(handle)
    if isinstance(prs, dict):
        prs = prs.get("prs", [])
    for pr in prs:
        merged_at = parse_iso(pr.get("mergedAt", ""))
        # `phase-complete` is applied by the queue AFTER the PR merges, so its
        # mergedAt can predate the last tag (the merge itself produced a
        # minor/patch release). Always consider phase-complete PRs; the
        # monotonic guard below prevents re-releasing an already-stamped phase.
        is_phase_complete = is_phase_complete_labels(
            label_names(pr.get("labels", [])))
        if (since is not None and merged_at is not None
                and merged_at <= since and not is_phase_complete):
            continue
        consider(pr.get("title", ""), pr.get("labels", []), pr.get("body", ""),
                 pr.get("number", "?"))
else:
    for subject in (os.environ.get("GIT_LOG", "") or "").splitlines():
        subject = subject.strip()
        if not subject:
            continue
        if "[phase-complete]" in subject.lower():
            pr_phase = re.search(r"phase\s+(\d+)", subject, re.IGNORECASE)
            if not pr_phase:
                sys.stderr.write(
                    "compute_version.sh: [phase-complete] commit does not name a phase\n")
                sys.exit(3)
            phase = int(pr_phase.group(1))
            candidate = phase + 1
            phase_major = candidate if phase_major is None else max(phase_major, candidate)
            reasons.append(f"commit '[phase-complete]' Phase {phase} -> {candidate}.0.0")
            continue
        consider(subject, [], "", "commit")

major, minor, patch = parse_version(last_tag)
last_tuple = (major, minor, patch)
if phase_major is not None and (phase_major, 0, 0) > last_tuple:
    version = (phase_major, 0, 0)
    bump = "major"
elif bump_rank == 3:
    version = (major + 1, 0, 0)
    bump = "major"
elif bump_rank == 2:
    version = (major, minor + 1, 0)
    bump = "minor"
elif bump_rank == 1:
    version = (major, minor, patch + 1)
    bump = "patch"
else:
    version = None
    bump = "none"

if version is None:
    print("RELEASE=no")
    print("VERSION=")
    print("TAG=")
    print(f"LAST_TAG={last_tag}")
    print("BUMP=none")
    print("REASON=no bump-driving conventional PRs since last release")
elif version <= last_tuple:
    print("RELEASE=no")
    print("VERSION=")
    print("TAG=")
    print(f"LAST_TAG={last_tag}")
    print(f"BUMP={bump}")
    print(f"REASON=computed {version[0]}.{version[1]}.{version[2]} is not newer than {last_tag}")
else:
    text = f"{version[0]}.{version[1]}.{version[2]}"
    print("RELEASE=yes")
    print(f"VERSION={text}")
    print(f"TAG=v{text}")
    print(f"LAST_TAG={last_tag}")
    print(f"BUMP={bump}")
    print("REASON=" + "; ".join(reasons))
PY
