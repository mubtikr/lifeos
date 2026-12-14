#!/usr/bin/env bash
# phase_complete.sh — decide whether a just-UAT'd task was the last open task
# of its phase, and (with --apply) label its merged PR `phase-complete` so the
# next release is major-bumped (TASK-011 acceptance criterion 2, Doc 09 v3.9).
#
# Usage:
#   phase_complete.sh --task TASK.json --list LIST.json [--apply --pr N --repo DIR]
#
# Without --apply this is a dry run: it prints either
#   label-phase-complete <phase-N>
# or
#   noop: <reason>
set -euo pipefail

TASK_JSON=""
LIST_JSON=""
APPLY=0
PR=""
REPO="."

while [[ $# -gt 0 ]]; do
  case "$1" in
    --task) TASK_JSON="$2"; shift 2 ;;
    --list) LIST_JSON="$2"; shift 2 ;;
    --apply) APPLY=1; shift ;;
    --pr) PR="$2"; shift 2 ;;
    --repo) REPO="$2"; shift 2 ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) echo "phase_complete.sh: unknown argument: $1" >&2; exit 2 ;;
  esac
done

if [[ -z "$TASK_JSON" || -z "$LIST_JSON" ]]; then
  echo "usage: phase_complete.sh --task TASK.json --list LIST.json [--apply --pr N --repo DIR]" >&2
  exit 2
fi

decide() {
  TASK_JSON="$TASK_JSON" LIST_JSON="$LIST_JSON" python3 - <<'PY'
import json, os, re, sys

with open(os.environ["TASK_JSON"], encoding="utf-8") as handle:
    task = json.load(handle)
with open(os.environ["LIST_JSON"], encoding="utf-8") as handle:
    payload = json.load(handle)
tasks = payload.get("tasks", payload if isinstance(payload, list) else [])

def tag_names(raw):
    names = []
    for tag in raw or []:
        names.append(str(tag.get("name", "")) if isinstance(tag, dict) else str(tag))
    return names

task_tags = tag_names(task.get("tags"))
phases = [t for t in task_tags if re.match(r"^phase-\d+$", t)]
if not phases:
    print("noop: task has no phase-N tag")
    sys.exit(0)
phase = phases[0]
task_id = task.get("id", "")
settled = {"ready for founder uat", "done", "complete", "closed"}
for other in tasks:
    if other.get("id") == task_id:
        continue
    if phase not in tag_names(other.get("tags")):
        continue
    status = ((other.get("status") or {}).get("status") or "").strip().lower()
    if status not in settled:
        print(f"noop: {phase} still has open task {other.get('id', '?')} ({status or 'unknown'})")
        sys.exit(0)
print(f"label-phase-complete {phase}")
PY
}

DECISION="$(decide)"
echo "$DECISION"

if [[ "$DECISION" != label-phase-complete* ]]; then
  exit 0
fi

# DECISION is "label-phase-complete phase-N"; carry the phase number into a
# machine-readable label so compute_version.sh never depends on the PR title.
PHASE_LABEL="${DECISION##* }"
PHASE_NUM="${PHASE_LABEL#phase-}"
PHASE_COMPLETE_LABEL="phase-${PHASE_NUM}-complete"

if [[ "$APPLY" -ne 1 ]]; then
  exit 0
fi
if [[ -z "$PR" ]]; then
  echo "phase_complete.sh: --apply requires --pr <number>" >&2
  exit 2
fi

cd "$REPO"
# The labels must exist before they can be attached; create them once (idempotent).
gh label create phase-complete \
  --description "Last task of the phase reached founder UAT — major bump" \
  --color 0E8A16 --force >/dev/null 2>&1 || true
gh label create "$PHASE_COMPLETE_LABEL" \
  --description "Phase ${PHASE_NUM} complete — next release maps to $((PHASE_NUM + 1)).0.0" \
  --color 0E8A16 --force >/dev/null 2>&1 || true
gh pr edit "$PR" --add-label "phase-complete,${PHASE_COMPLETE_LABEL}" >/dev/null
echo "labelled PR #$PR phase-complete,${PHASE_COMPLETE_LABEL}"
