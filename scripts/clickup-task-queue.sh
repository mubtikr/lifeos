#!/usr/bin/env bash
#
# clickup-task-queue.sh — sequential ClickUp task runner for LifeOS.
#
# Tasks are NOT hardcoded: the queue discovers them from the LifeOS list
# (workspace 1200450000009634, space 1200450000095288, list 1200450000123192)
# by status and ClickUp Waiting On dependencies, strictly in task-id order:
#
#   1. pick the next "Spec Ready" task whose Waiting On dependencies are all
#      "Ready for Founder UAT" or "Done"
#   2. checkout main + pull, require a clean tree
#   3. set the task to "In Progress (Agent)" (ClickUp REST)
#   4. new opencode session, GLM-5.3-Flash: lifeos-clickup-task-plan
#   5. same session, DeepSeek V4.1 Flash: lifeos-clickup-task-implement
#      - opens the PR, sets the task to "PR Open" and writes the PR URL into
#        the task's "PR URL" custom field
#      - loops on the mubtikr-opencode-reviewer bot: validates every thread,
#        fixes or rebuts, replies, resolves, pushes — never stops before APPROVED
#        (workflow: .github/workflows/opencode-review.yml; contract:
#        .opencode/skills/pr-review.md; rubric: /docs Doc 07 Section 5)
#      - merge into main sets the task to "Ready for Founder UAT"
#   6. back to main, next task
#
# The queue NEVER stops on a task failure: the task is retried in later
# queue keeps running until every TASK-* reaches Done: completed tasks promote
# the next Backlog wave, and it only stops after MAX_STALL_PASSES idle passes.
#
# Usage:
#   scripts/clickup-task-queue.sh                     # run the whole queue
#   MAX_STALL_PASSES=5 scripts/clickup-task-queue.sh  # idle passes before stopping
#   RESUME_SESSION=ses_… RESUME_URL=https://app.clickup.com/t/… scripts/clickup-task-queue.sh
#                                                     # drive one existing session only
#
# Requires: opencode, gh, curl, python3, git, CLICKUP_API_KEY in the
# environment or in .env at the repo root.

set -euo pipefail

# ─────────────────────────── Configuration ───────────────────────────

REPO_DIR="/Users/mubtikr/Work/lifeos"
TEAM_ID="1200450000009634"
SPACE_ID="1200450000095288"
LIST_ID="1200450000123192"             # LifeOS execution list ("List")
PR_URL_FIELD_ID="8138dfc2-06b5-42c2-9b5e-3e8d264ab610"  # "PR URL" custom field
PLAN_MODEL="opencode-go/glm-5.3-flash"
BUILD_MODEL="opencode-go/deepseek-v4.1-flash"
REVIEW_POLL_MINUTES=10
MAX_STALL_PASSES="${MAX_STALL_PASSES:-3}"  # idle passes (no active work, no completions) before stopping
IMPL_ATTEMPTS="${IMPL_ATTEMPTS:-6}"    # opencode attempts per implementation
RETRY_SLEEP="${RETRY_SLEEP:-180}"      # seconds between implementation attempts
PASS_SLEEP="${PASS_SLEEP:-300}"        # seconds between queue passes
LOG_ROOT="$REPO_DIR/.opencode/tmp/task-queue"
STATE_FILE="$LOG_ROOT/sessions.tsv"    # task id <TAB> session id

# LifeOS workflow statuses (Doc 08 §1). Create once via List settings:
#   Backlog -> Spec Ready -> In Progress (Agent) -> PR Open
#   -> AI Review Changes -> Ready for Founder UAT -> Done
# (ClickUp stores them lowercased via the API; matching is case-insensitive.)
ST_SPEC_READY="Spec Ready"
ST_IN_PROGRESS="In Progress (Agent)"
ST_PR_OPEN="PR Open"
ST_AI_REVIEW="AI Review Changes"
ST_UAT="Ready for Founder UAT"
ST_DONE="Done"
# A dependency counts as satisfied at UAT (merged) or Done.
DEP_SATISFIED_STATUSES=("$ST_UAT" "$ST_DONE")

# LifeOS Task ID format (Doc 08): TASK-001, TASK-103A, TASK-304B, TASK-505B …
TASK_ID_RE='TASK-[0-9]{3}[A-Z]?'

# ─────────────────────────────── Helpers ──────────────────────────────

say()  { printf '\n\033[1;36m== %s ==\033[0m\n' "$*"; }
warn() { printf '\033[1;33m!! %s\033[0m\n' "$*"; }
die()  { warn "$*"; exit 1; }

cu_get() {
  curl -sS -H "Authorization: ${CLICKUP_API_KEY:?CLICKUP_API_KEY is not set}" "$1"
}

cu_put() {
  curl -sS -X PUT -H "Authorization: ${CLICKUP_API_KEY:?}" \
    -H 'Content-Type: application/json' -d "$2" "$1"
}

# put_status <task_id> <status> — plain update endpoint first (API-created tasks
# have their id as the real id), then the custom-id form as fallback.
put_status() {
  local id="$1" status="$2" code
  code=$(curl -sS -o /dev/null -w '%{http_code}' -X PUT \
    -H "Authorization: ${CLICKUP_API_KEY:?}" -H 'Content-Type: application/json' \
    -d "{\"status\":\"${status}\"}" \
    "https://api.clickup.com/api/v2/task/${id}") || return 1
  if [[ ! "$code" =~ ^2 ]]; then
    code=$(curl -sS -o /dev/null -w '%{http_code}' -X PUT \
      -H "Authorization: ${CLICKUP_API_KEY:?}" -H 'Content-Type: application/json' \
      -d "{\"status\":\"${status}\"}" \
      "https://api.clickup.com/api/v2/task/${id}/status?custom_task_ids=true&team_id=${TEAM_ID}") || return 1
  fi
  [[ "$code" =~ ^2 ]]
}

get_status() {
  cu_get "https://api.clickup.com/api/v2/task/${1}" \
    | python3 -c 'import json,sys;print(json.load(sys.stdin).get("status",{}).get("status",""))' 2>/dev/null || true
}

# set_status_tree <task_id> <status> — the task and every unfinished subtask.
set_status_tree() {
  local id="$1" status="$2" ids
  ids=$(cu_get "https://api.clickup.com/api/v2/task/${id}?include_subtasks=true" \
    | python3 -c '
import json, sys
d = json.load(sys.stdin)
print(d.get("id", ""))
for s in d.get("subtasks") or []:
    st = (s.get("status") or {}).get("status")
    if st not in ("complete", "Done"):
        print(s.get("id", ""))
' 2>/dev/null) || { warn "Could not fetch task $id from ClickUp"; return 1; }
  local failed=0 sid
  while IFS= read -r sid; do
    [[ -n "$sid" ]] || continue
    if put_status "$sid" "$status"; then
      echo "   ✓ $sid → $status"
    else
      warn "status update failed for $sid ($status)"
      failed=1
    fi
  done <<< "$ids"
  return $failed
}

task_id_from_url() { printf '%s' "${1##*/}"; }

# lifeos_task_id <text> — extract the TASK-XXX[A] id (supports TASK-103A …).
lifeos_task_id() {
  printf '%s' "$1" | grep -oE "$TASK_ID_RE" | head -n1
}

# write_pr_url <custom_task_id> <pr_url> — fills the "PR URL" custom field via
# the dedicated Set-Field-Value endpoint (PUT /task custom_fields does not
# persist values on API-created tasks).
write_pr_url() {
  local id="$1" url="$2"
  python3 - "$url" <<PYEOF > /dev/null
import json, os, sys, urllib.request
url = sys.argv[1]
body = json.dumps({"value": url}).encode()
req = urllib.request.Request(
    "https://api.clickup.com/api/v2/task/${id}/field/${PR_URL_FIELD_ID}",
    data=body, method="POST")
req.add_header("Authorization", os.environ["CLICKUP_API_KEY"])
req.add_header("Content-Type", "application/json")
urllib.request.urlopen(req)
PYEOF
}

# urlencode <text> — percent-encode for query strings (status names contain spaces).
urlencode() { python3 -c 'import sys,urllib.parse;print(urllib.parse.quote(sys.argv[1], safe=""))' "$1"; }

# next_task — discovers the next runnable task: status Spec Ready, all
# Waiting On dependencies in UAT/Done. Chooses the lowest task id.
# Prints "<custom_task_id> <task_id>" or nothing when the queue is drained.
# Returns 2 on an infrastructure/API failure (caller must NOT treat as drained).
next_task() {
  local st_enc; st_enc="$(urlencode "$ST_SPEC_READY")"
  local out
  out=$(cu_get "https://api.clickup.com/api/v2/list/${LIST_ID}/task?statuses[]=${st_enc}&include_closed=false&subtasks=false") \
    || { warn "ClickUp API unreachable — task discovery failed"; return 2; }
  [[ -n "$out" ]] || { warn "empty response from ClickUp task discovery"; return 2; }
  printf '%s' "$out" | python3 -c '
import json, os, re, sys, urllib.request
try:
    tasks = json.load(sys.stdin).get("tasks", [])
except Exception:
    sys.exit(3)
key = os.environ.get("CLICKUP_API_KEY", "")
best = None
for t in tasks:
    name = t.get("name", "")
    m = re.search(r"TASK-[0-9]{3}[A-Z]?", name)
    if not m:
        continue
    deps_ok = True
    for d in t.get("dependencies", []):
        if d.get("task_id") != t.get("id"):
            continue  # edge owned by the dependency, not this task
        dep_id = d.get("depends_on")
        if not dep_id:
            continue
        try:
            req = urllib.request.Request(
                f"https://api.clickup.com/api/v2/task/{dep_id}")
            req.add_header("Authorization", key)
            dep = json.loads(urllib.request.urlopen(req).read())
            st = (dep.get("status") or {}).get("status", "")
        except Exception:
            st = ""
        if st not in ("ready for founder uat", "done"):
            deps_ok = False
            break
    if not deps_ok:
        continue
    if best is None or m.group(0) < best[1]:
        best = (t.get("id", ""), m.group(0))
if best:
    print(best[0], best[1])
' 2>/dev/null || { warn "task discovery parse failed"; return 2; }
}

# promote_runnable — Backlog tasks whose Waiting On dependencies are all
# UAT/Done get promoted to Spec Ready (Doc 08 pipeline semantics: Spec Ready =
# ready to be picked by the queue). Without this, tasks never leave Backlog.
promote_runnable() {
  local st_enc; st_enc="$(urlencode "backlog")"
  local out
  out=$(cu_get "https://api.clickup.com/api/v2/list/${LIST_ID}/task?statuses[]=${st_enc}&include_closed=false&subtasks=false") \
    || { warn "ClickUp API unreachable — promotion skipped this pass"; return 2; }
  [[ -n "$out" ]] || return 0
  printf '%s' "$out" | python3 -c '
import json, os, re, sys, time, urllib.request
key = os.environ.get("CLICKUP_API_KEY", "")
tasks = json.load(sys.stdin).get("tasks", [])
def dep_status(dep_id):
    for attempt in range(3):
        try:
            req = urllib.request.Request(f"https://api.clickup.com/api/v2/task/{dep_id}")
            req.add_header("Authorization", key)
            return (json.loads(urllib.request.urlopen(req).read()).get("status") or {}).get("status", "")
        except Exception:
            time.sleep(2 + 2 * attempt)
    return ""
promoted = 0
for t in tasks:
    m = re.search(r"TASK-[0-9]{3}[A-Z]?", t.get("name", ""))
    if not m:
        continue
    ok = True
    for d in t.get("dependencies", []):
        if d.get("task_id") != t.get("id"):
            continue
        dep_id = d.get("depends_on")
        if dep_id and dep_status(dep_id) not in ("ready for founder uat", "done"):
            ok = False
            break
    if not ok:
        continue
    for attempt in range(3):
        try:
            req = urllib.request.Request("https://api.clickup.com/api/v2/task/" + t["id"],
                data=json.dumps({"status": "spec ready"}).encode(), method="PUT")
            req.add_header("Authorization", key)
            req.add_header("Content-Type", "application/json")
            urllib.request.urlopen(req)
            print(f"promoted {m.group(0)} -> Spec Ready", flush=True)
            promoted += 1
            break
        except Exception:
            time.sleep(2 + 2 * attempt)
' 2>/dev/null || { warn "promotion parse/exec failed"; return 2; }
  return 0
}

# reset_stuck_tasks — pass-retry semantics: tasks that a previous pass left in
# an active status with no recorded session go back to Spec Ready so the next
# pass can pick them again (mirrors the original queue's failed[] retry).
reset_stuck_tasks() {
  local st_enc
  for st in "$ST_IN_PROGRESS" "$ST_PR_OPEN" "$ST_AI_REVIEW"; do
    st_enc="$(urlencode "$st")"
    cu_get "https://api.clickup.com/api/v2/list/${LIST_ID}/task?statuses[]=${st_enc}&include_closed=false&subtasks=false" \
      | python3 -c '
import json, re, sys
try:
    tasks = json.load(sys.stdin).get("tasks", [])
except Exception:
    sys.exit(0)
for t in tasks:
    m = re.search(r"TASK-[0-9]{3}[A-Z]?", t.get("name", ""))
    if m:
        print(t.get("id", ""), m.group(0))
' 2>/dev/null | while read -r cid tid; do
      [[ -n "$cid" ]] || continue
      if ! grep -q "^${tid}	" "$STATE_FILE" 2>/dev/null; then
        if ! ( cd "$REPO_DIR" && gh pr list --state merged --limit 50 --json number,title,body 2>/dev/null ) \
            | python3 -c 'import json,sys; tid=sys.argv[1]; prs=json.load(sys.stdin) if sys.stdin.readable() else []; sys.exit(0 if any(tid in ((p.get("title") or "")+(p.get("body") or "")) for p in prs) else 1)' "$tid" 2>/dev/null; then
          warn "[$tid] stuck in '$st' with no session — resetting to '$ST_SPEC_READY'"
          put_status "$cid" "$ST_SPEC_READY" || true
        fi
      fi
    done
  done
  return 0
}

git_ensure_main() {
  local dirty
  dirty=$(git -C "$REPO_DIR" status --porcelain) || { warn "not a git repo: $REPO_DIR"; return 1; }
  if [[ -n "$dirty" ]]; then
    warn "working tree is dirty — cannot start a new task on main:"
    printf '%s\n' "$dirty" | sed 's/^/     /' | head -10
    return 1
  fi
  git -C "$REPO_DIR" checkout main --quiet || { warn "git checkout main failed"; return 1; }
  git -C "$REPO_DIR" pull --ff-only --quiet || { warn "git pull failed on main"; return 1; }
}

session_id_from_log() {
  # head -n1 is essential: BSD grep -o prints EVERY match on the matched line,
  # and opencode's first JSON event contains the sessionID twice.
  grep -o '"sessionID":"ses_[^"]*"' "$1" 2>/dev/null | head -n1 | cut -d'"' -f4 || true
}

# newest_root_id — the session `--continue` would resume (list is newest first,
# root sessions only). Empty on failure.
newest_root_id() {
  opencode session list -n 1 --format json 2>/dev/null \
    | python3 -c 'import json,sys
d=json.load(sys.stdin)
print(d[0]["id"] if d else "")' 2>/dev/null || true
}

record_session() {
  local tid="$1" sid="$2" tmp="$STATE_FILE.tmp"
  { grep -v "^${tid}	" "$STATE_FILE" 2>/dev/null || true; printf '%s\t%s\n' "$tid" "$sid"; } > "$tmp"
  mv "$tmp" "$STATE_FILE"
}

session_for_task() {
  awk -F'\t' -v t="$1" '$1==t{print $2; exit}' "$STATE_FILE" 2>/dev/null || true
}

# pr_merged_for_task <tid> — true when a merged PR mentions the task id.
pr_merged_for_task() {
  local tid="$1"
  ( cd "$REPO_DIR" && gh pr list --state merged --limit 50 --json number,title,body 2>/dev/null ) \
    | python3 -c '
import json, sys
tid = sys.argv[1]
try:
    prs = json.load(sys.stdin)
except Exception:
    sys.exit(1)
for pr in prs:
    blob = (pr.get("title") or "") + " " + (pr.get("body") or "")
    if tid in blob:
        sys.exit(0)
sys.exit(1)
' "$tid"
}

# phase_complete_label <tid> — TASK-011 / Doc 09 v3.9: when the task that was
# just merged + set to UAT is the last open task of its `phase-N` tag, label
# its merged PR `phase-complete` so the next release is major-bumped.
# The decision logic lives in scripts/release/phase_complete.sh (unit-tested).
phase_complete_label() {
  local tid="$1" pr_number script task_file list_file
  script="$REPO_DIR/scripts/release/phase_complete.sh"
  [[ -f "$script" ]] || return 0
  pr_number=$(cd "$REPO_DIR" && gh pr list --state merged --limit 50 --json number,title,body 2>/dev/null \
    | python3 -c '
import json, sys
tid = sys.argv[1]
try:
    prs = json.load(sys.stdin)
except Exception:
    sys.exit(0)
for pr in prs:
    blob = (pr.get("title") or "") + " " + (pr.get("body") or "")
    if tid in blob:
        print(pr.get("number", ""))
        break
' "$tid" 2>/dev/null || true)
  [[ -n "$pr_number" ]] || return 0
  task_file="$LOG_ROOT/${tid}-task.json"
  list_file="$LOG_ROOT/${tid}-list.json"
  cu_get "https://api.clickup.com/api/v2/task/${tid}?custom_task_ids=true&team_id=${TEAM_ID}" \
    > "$task_file" 2>/dev/null || return 0
  cu_get "https://api.clickup.com/api/v2/list/${LIST_ID}/task?include_closed=false&subtasks=false" \
    > "$list_file" 2>/dev/null || return 0
  bash "$script" --task "$task_file" --list "$list_file" \
    --apply --pr "$pr_number" --repo "$REPO_DIR" \
    || warn "[$tid] phase-complete labeling skipped"
}

# ──────────────── opencode invocations (build agent, --auto) ────────────────

# run_new <model> <log> <title> <prompt> — create a session.
run_new() {
  local model="$1" log="$2" title="$3" prompt="$4"
  opencode run --auto --agent build --model "$model" --format json --title "$title" \
    "$prompt" >"$log" 2>"$log.err"
}

# run_impl <sid> <log> <prompt> — continue the session.
# opencode 1.18.34 cannot resolve a FRESH session id (`--session` reports
# "Session not found" while the row exists), so use `--continue` when the
# newest root session is exactly ours, and fall back to `--session` otherwise.
run_impl() {
  local sid="$1" log="$2" prompt="$3"
  local args=(run --auto --agent build --model "$BUILD_MODEL" --format json)
  if [[ -n "$sid" && "$(newest_root_id)" == "$sid" ]]; then
    args+=(--continue)
  else
    args+=(--session "$sid")
  fi
  opencode "${args[@]}" "$prompt" >"$log" 2>"$log.err"
}

# ───────────────────────────── Prompts ────────────────────────────────

plan_prompt() {
  cat <<EOF
You are working in the git repository at $REPO_DIR. Work fully autonomously;
nobody will answer questions — decide yourself and keep going.

Goal: run the lifeos-clickup-task-plan skill end to end for this ClickUp task:
  $1

Load the skill from .opencode/skills/lifeos-clickup-task-plan/SKILL.md and execute
every step exactly as written: preflight, read the ClickUp task via the
shelvo-clickup MCP (the task description carries the full verbatim Doc 08 spec,
Doc 08 Section 4 Global Non-Negotiable Rules, and live PRD page links under doc
123tp5x4ed2-915; the same docs live in /docs), verify against the codebase with
explore subagents, then write the plan file, then the completion report.
The governance rules are the repo /docs: Doc 06 Engineering Constitution,
Doc 01 Section 8 (10 UI/UX Laws), Doc 07 Section 5 (6-point PR Reviewer Rubric).

Boundaries:
- PLANNING ONLY. Stop right after the completion report. Do NOT run
  lifeos-clickup-task-implement, do not implement anything, do not open a PR.
- The task is already "In Progress (Agent)"; do not change any ClickUp status
  in this phase.
EOF
}

implement_prompt() {
  cat <<EOF
You are continuing the planning session for this ClickUp task:
  $1
Work fully autonomously; nobody will answer questions. Do not stop until the
PR is merged into main and the task is "Ready for Founder UAT" on ClickUp.

1. Load .opencode/skills/lifeos-clickup-task-implement/SKILL.md and execute it
   end to end: implement every step of the plan file, the local
   lifeos-task-pr-review pass, fix every valid finding, commit, push, open the
   PR with gh using the skill's detailed body format.
   If the plan file is missing, run lifeos-clickup-task-plan first, then continue.
   Honor the Doc 09 Execution Guards carried in the task description: load
   .opencode/skills/ui-ux-pro-max before any UI work; iterate on the Genymotion
   Android device (adb, 127.0.0.1:6555) and verify iOS (Simulator/device) and
   macOS before the PR; icons only via scripts/generate-app-icons.sh.

2. The moment the PR is open, with the shelvo-clickup MCP:
   - set the task to "PR Open"
   - write the PR URL into the task's "PR URL" custom field (REST:
     POST /api/v2/task/{id}/field/$PR_URL_FIELD_ID with {"value": <pr url>})
   - post a one-line comment on the task with the PR URL.

3. Automated review loop — this OVERRIDES the implement skill's note that the
   CI review happens outside the run; in this session you own it:
   - The repo reviewer bot mubtikr-opencode-reviewer[bot] posts a formal review
     plus inline threads ~${REVIEW_POLL_MINUTES} minutes after the PR opens and after every push
     (workflow: .github/workflows/opencode-review.yml; protocol and the exact
     GraphQL/REST calls: .opencode/skills/pr-review.md; rubric: /docs Doc 07
     Section 5).
   - While changes are requested, set the task to "AI Review Changes" (once).
   - Loop until approved: sleep ${REVIEW_POLL_MINUTES} minutes, then check:
       a) gh pr view <num> --json reviewDecision
       b) the bot's unresolved reviewThreads (GraphQL, as in pr-review.md)
   - For every unresolved thread opened by the bot, validate it against the
     code, the ClickUp task, and the /docs rules (Doc 06 constitution, Doc 01
     Section 8, Doc 07 Section 5):
       - VALID → fix it, commit and push (never force-push), reply in the
         thread "Fixed in <short sha> — <what changed>", then resolve the thread.
       - INVALID → reply citing the exact rule or line that contradicts it,
         then resolve the thread.
     Resolve a thread only after your reply is posted.
   - Every push triggers a fresh bot review. Keep looping until reviewDecision
     is APPROVED and no bot thread is unresolved. Never approve the PR yourself;
     never merge before APPROVED. If no bot review has appeared after 30
     minutes, comment "/review" on the PR to re-trigger it.

4. When APPROVED: merge into main with gh pr merge <num> --merge --delete-branch,
   then git checkout main && git pull --ff-only.

5. Set the task to "Ready for Founder UAT" with the shelvo-clickup MCP.

6. Post a completion report: PR URL, merge result, review rounds with what was
   fixed vs rebutted, and the final ClickUp status.

Never stop, never hand back control, never ask a question: a blocked step means
retry or route around it, and only a merged PR plus a "Ready for Founder UAT"
task ends the run.
EOF
}

# ─────────────────────────────── Task run ─────────────────────────────

# plan_phase <tid> <url> — sets the session id for the task. Returns 1 on failure.
plan_phase() {
  local tid="$1" url="$2"
  local sid attempt plan_log="$LOG_ROOT/${tid}-plan.log"
  for attempt in 1 2; do
    say "[$tid] planning with $PLAN_MODEL (attempt $attempt, new session)"
    if run_new "$PLAN_MODEL" "$plan_log" "lifeos-queue plan $tid" "$(plan_prompt "$url")"; then
      sid="$(session_id_from_log "$plan_log")"
      if [[ -n "$sid" ]]; then
        record_session "$tid" "$sid"
        grep -qi "completion report" "$plan_log" \
          || warn "[$tid] plan log has no 'Completion Report' — check $plan_log"
        echo "   session: $sid — log: $plan_log"
        return 0
      fi
      warn "[$tid] plan finished but no session id in $plan_log"
    else
      warn "[$tid] planning failed — $plan_log / $plan_log.err"
    fi
    (( attempt < 2 )) && sleep "$RETRY_SLEEP"
  done
  return 1
}

# impl_phase <tid> <url> <sid> — implementation, review loop, merge, UAT.
impl_phase() {
  local tid="$1" url="$2" sid="$3"
  local attempt impl_log="$LOG_ROOT/${tid}-impl.log" ran_sid
  for attempt in $(seq 1 "$IMPL_ATTEMPTS"); do
    say "[$tid] implementing with $BUILD_MODEL (attempt $attempt/$IMPL_ATTEMPTS)"
    if run_impl "$sid" "$impl_log" "$(implement_prompt "$url")"; then
      ran_sid="$(session_id_from_log "$impl_log")"
      if [[ -n "$ran_sid" && "$ran_sid" != "$sid" ]]; then
        warn "[$tid] implementation ran in session $ran_sid, expected $sid — continuing"
      fi
      if ! pr_merged_for_task "$tid"; then
        warn "[$tid] session finished but no merged PR mentions the task — not at UAT, retrying"
        (( attempt < IMPL_ATTEMPTS )) && sleep "$RETRY_SLEEP"
        continue
      fi
      local final; final="$(get_status "$tid")"
      if [[ "$final" != "$ST_UAT" && "$final" != "$ST_DONE" ]]; then
        warn "[$tid] PR merged but task status is '$final' — setting '$ST_UAT'"
        set_status_tree "$tid" "$ST_UAT" || true
      fi
      # TASK-011 / Doc 09 v3.9: label the PR `phase-complete` when this was
      # the last open task of its phase (drives the next major release).
      phase_complete_label "$tid"
      git_ensure_main || warn "[$tid] could not return to main — next task will retry"
      say "[$tid] done — merged and Ready for Founder UAT"
      return 0
    fi
    warn "[$tid] implementation attempt $attempt failed — $impl_log / $impl_log.err"
    tail -n 2 "$impl_log.err" 2>/dev/null | sed 's/^/     /' || true
    (( attempt < IMPL_ATTEMPTS )) && sleep "$RETRY_SLEEP"
  done
  return 1
}

# run_task <tid> <url> — never aborts the queue. Returns 1 if still not at UAT.
run_task() {
  local tid="$1" url="$2" status sid
  status="$(get_status "$tid")"
  echo "   current status: ${status:-<unknown>}"
  [[ "$status" == "$ST_UAT" || "$status" == "$ST_DONE" ]] && { echo "   already at UAT/Done"; return 0; }

  sid="$(session_for_task "$tid")"
  [[ -n "$sid" ]] || sid="$(session_id_from_log "$LOG_ROOT/${tid}-plan.log")"

  if [[ -z "$sid" ]]; then
    # No planned session: (re)start the task from a clean main.
    if [[ "$status" != "$ST_SPEC_READY" ]]; then
      warn "[$tid] status '$status' but no session — resetting to \"$ST_SPEC_READY\""
      put_status "$tid" "$ST_SPEC_READY" || true
    fi
    git_ensure_main || { warn "[$tid] cannot start on a clean main — retry next pass"; return 1; }
    say "[$tid] → $ST_IN_PROGRESS"
    set_status_tree "$tid" "$ST_IN_PROGRESS" || warn "status update incomplete; continuing"
    plan_phase "$tid" "$url" || { warn "[$tid] planning failed for this pass"; return 1; }
    sid="$(session_for_task "$tid")"
    [[ -n "$sid" ]] || { warn "[$tid] no session id recorded"; return 1; }
  else
    echo "   resuming session: $sid"
  fi

  impl_phase "$tid" "$url" "$sid"
}

# ─────────────────────────────── Preflight ────────────────────────────

for bin in opencode gh curl python3 git; do
  command -v "$bin" >/dev/null || die "$bin is not installed or not on PATH"
done

if [[ -z "${CLICKUP_API_KEY:-}" && -f "$REPO_DIR/.env" ]]; then
  # shellcheck disable=SC1091
  set -a; source "$REPO_DIR/.env"; set +a
fi
[[ -n "${CLICKUP_API_KEY:-}" ]] || die "CLICKUP_API_KEY is not set in the environment or .env"
[[ -d "$REPO_DIR" ]] || die "repo not found: $REPO_DIR"
export CLICKUP_API_KEY TEAM_ID

# Sanity: the list must exist and the LifeOS statuses must be configured.
# (ClickUp returns status names lowercased via the API.)
LIST_NAME=$(cu_get "https://api.clickup.com/api/v2/list/${LIST_ID}" \
  | python3 -c 'import json,sys;print(json.load(sys.stdin).get("name",""))' 2>/dev/null || true)
[[ -n "$LIST_NAME" ]] || die "list $LIST_ID not found in space $SPACE_ID (team $TEAM_ID)"
STATUSES=$(cu_get "https://api.clickup.com/api/v2/list/${LIST_ID}" \
  | python3 -c 'import json,sys;print(",".join(s.get("status","") for s in json.load(sys.stdin).get("statuses",[])))' 2>/dev/null || true)
for st in "$ST_SPEC_READY" "$ST_IN_PROGRESS" "$ST_PR_OPEN" "$ST_AI_REVIEW" "$ST_UAT" "$ST_DONE"; do
  grep -qiF "$st" <<<"$STATUSES" || die "status '$st' missing on list '$LIST_NAME' — add the Doc 08 §1 statuses once in List settings, then re-run"
done

mkdir -p "$LOG_ROOT"

# ───────────────────────────── Resume mode ────────────────────────────
# RESUME_SESSION=ses_… RESUME_URL=https://app.clickup.com/t/… skips discovery
# and the planning phase, and drives the existing session through
# implementation → review → merge → Ready for Founder UAT.
if [[ -n "${RESUME_SESSION:-}" ]]; then
  [[ -n "${RESUME_URL:-}" ]] || die "RESUME_URL is required together with RESUME_SESSION"
  tid="$(lifeos_task_id "$RESUME_URL" || true)"
  [[ -n "$tid" ]] || tid="$(task_id_from_url "$RESUME_URL")"
  record_session "$tid" "$RESUME_SESSION"
  say "Resume $tid into session $RESUME_SESSION"
  if impl_phase "$tid" "$RESUME_URL" "$RESUME_SESSION"; then
    say "Resume finished: $tid ready for founder UAT"
    exit 0
  fi
  die "Resume failed for $tid"
fi

# ─────────────────────────────── Main loop ────────────────────────────

# --discover: debug mode — run preflight + promotion + discovery, then exit.
if [[ "${1:-}" == "--discover" ]]; then
  say "Discovery check (no task will be started)"
  promote_runnable || true
  next_task && echo "   ^ next runnable task (id, task-id)"
  exit $?
fi

[[ -f "$STATE_FILE" ]] || : > "$STATE_FILE"

# board_counts python runs under <3.12: avoid backslashes inside f-strings.
board_counts() {
  cu_get "https://api.clickup.com/api/v2/list/${LIST_ID}/task?include_closed=true&subtasks=false" \
    | python3 -c '
import json, re, sys
tasks = json.load(sys.stdin).get("tasks", [])
c = {"done": 0, "uat": 0, "active": 0, "ready": 0, "backlog": 0, "other": 0}
total = 0
for t in tasks:
    if not re.search(r"TASK-[0-9]{3}[A-Z]?", t.get("name", "")):
        continue
    total += 1
    st = (t.get("status") or {}).get("status", "?")
    if st in ("done", "complete"):
        c["done"] += 1
    elif st == "ready for founder uat":
        c["uat"] += 1
    elif st in ("in progress (agent)", "pr open", "ai review changes"):
        c["active"] += 1
    elif st == "spec ready":
        c["ready"] += 1
    elif st in ("backlog", "to do"):
        c["backlog"] += 1
    else:
        c["other"] += 1
print("done=%d uat=%d active=%d ready=%d backlog=%d other=%d total=%d" % (
    c["done"], c["uat"], c["active"], c["ready"], c["backlog"], c["other"], total))
' 2>/dev/null
}

queue_status_summary() {
  cu_get "https://api.clickup.com/api/v2/list/${LIST_ID}/task?include_closed=true&subtasks=false" \
    | python3 -c '
import json, re, sys
from collections import Counter
tasks = json.load(sys.stdin).get("tasks", [])
c = Counter()
ops = 0
for t in tasks:
    if not re.search(r"TASK-[0-9]{3}[A-Z]?", t.get("name", "")):
        ops += 1
        continue
    c[(t.get("status") or {}).get("status", "?")] += 1
order = ["spec ready", "backlog", "in progress (agent)", "pr open", "ai review changes", "ready for founder uat", "done", "complete"]
for st in order:
    if c.get(st):
        print("   %3d x %s" % (c[st], st))
for st, n in sorted(c.items()):
    if st not in order:
        print("   %3d x %s" % (n, st))
if ops:
    print("   %3d x ops task(s) (DEP-001 — executed manually, not by this queue)" % ops)
' 2>/dev/null
}

pass=0
drained=""
last_done=-1
last_active=-1
stall=0
while :; do
  pass=$(( pass + 1 ))
  say "Queue pass $pass"
  [[ "$pass" -gt 1 ]] && reset_stuck_tasks
  promote_runnable || true
  while :; do
    if ! next_out="$(next_task)"; then
      warn "task discovery failed — will retry next pass"
      break
    fi
    read -r cid tid <<< "$next_out"
    if [[ -z "${cid:-}" ]]; then
      # Nothing at Spec Ready: promote Backlog tasks whose deps just cleared,
      # then re-discover. Drain only when promotion promotes nothing.
      pr_out=""; rc=0
      pr_out="$(promote_runnable)" || rc=$?
      if [[ "$rc" -ne 0 ]]; then
        warn "promotion failed (API) — will retry next pass"
        break
      fi
      if [[ -n "$(printf '%s' "$pr_out" | tr -d '[:space:]')" ]]; then
        say "Dependencies cleared — promoted to Spec Ready:"
        printf '%s\n' "$pr_out" | sed 's/^/   /'
        continue
      fi
      # Nothing promotable either — the board is idle: founder UAT pending or
      # everything finished. Report and idle; the pass loop decides below.
      say "No runnable task — remaining tasks wait on dependencies or founder UAT"
      drained=1
      break
    fi
    url="https://app.clickup.com/t/${TEAM_ID}/${cid}"
    say "Task $tid — $url"
    if ! run_task "$tid" "$url"; then
      warn "[$tid] not at UAT after pass $pass — will retry next pass (its dependencies still block siblings)"
    fi
  done

  # Progress tracking — the queue keeps running until EVERY TASK-* is Done.
  # A pass counts as progress when a task reached UAT/Done, or work is actively
  # in flight. MAX_STALL_PASSES consecutive idle passes => stop with a report.
  eval "$(board_counts)"
  say "Board: done=${done:-?}/${total:-?} · UAT=${uat:-?} · active=${active:-?} · spec-ready=${ready:-?} · backlog=${backlog:-?}"
  if [[ "${done:-0}" -eq "${total:-1}" && "${total:-0}" -gt 0 ]]; then
    say "ALL TASKS DONE — the LifeOS task graph is complete 🎉"
    exit 0
  fi
  if [[ "${done:-0}" -gt "$last_done" || "${active:-0}" -gt 0 ]]; then
    stall=0
  else
    stall=$(( stall + 1 ))
  fi
  last_done="${done:-0}"
  last_active="${active:-0}"
  if [[ "$stall" -ge "$MAX_STALL_PASSES" ]]; then
    warn "No progress for $MAX_STALL_PASSES consecutive passes and nothing in flight — stopping."
    say "Board snapshot:"
    queue_status_summary
    exit 1
  fi
  if [[ "$pass" -ge 2 || "$drained" == "1" ]]; then
    warn "next check in ${PASS_SLEEP}s (idle waiting for UAT/dependencies)"
    sleep "$PASS_SLEEP"
  fi
  drained=""
done

# queue_status_summary — print a truthful end-of-run board snapshot.
queue_status_summary() {
  cu_get "https://api.clickup.com/api/v2/list/${LIST_ID}/task?include_closed=false&subtasks=false" \
    | python3 -c '
import json, sys
from collections import Counter
tasks = json.load(sys.stdin).get("tasks", [])
c = Counter((t.get("status") or {}).get("status", "?") for t in tasks)
order = ["spec ready", "backlog", "in progress (agent)", "pr open", "ai review changes", "ready for founder uat"]
for st in order:
    if c.get(st):
        print(f"   {c[st]:3} × {st}")
for st, n in sorted(c.items()):
    if st not in order:
        print(f"   {n:3} × {st}")
' 2>/dev/null
}

