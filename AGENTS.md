# LifeOS — agent notes

The product contract lives in `/docs` (Docs 01–08) and on the ClickUp PRD
(doc `123tp5x4ed2-915`, Docs 01–09). Docs exist as **Markdown** (`.md`, read
these directly) alongside the original `.docx` masters — the two are verbatim
equivalents. Task specs are the verbatim Doc 08
sections carried in each ClickUp task description. Execution guards live in
**Doc 09** (`/docs/09 — Execution Guards — UI Skill Routing, Device Testing &
App Icon Pipeline.md`).

**Skill routing is mandatory before any UI work (Doc 09, Guard 1):** load
`ui-ux-pro-max` (repo: `.opencode/skills/ui-ux-pro-max/`) for every UI
surface — new screens, existing screens, states, widgets, and golden tests.
No UI PR may be opened without it. `frontend-design` is for visual-direction
exploration only and never replaces `ui-ux-pro-max` on implementation.

**Device testing is mandatory before any UI PR (Doc 09, Guard 2):** iterate
on the Genymotion Android device (already connected via adb, e.g.
`127.0.0.1:6555`), then verify the same screen/flow on **iOS** (Simulator or
device) and **macOS** before opening the PR. Android-first is the fast loop;
iOS + macOS parity is the merge bar.

App icons and brand marks come only from `scripts/generate-app-icons.sh`
(sources in `design/logo/`) — never hand-place icon PNGs.

Never print a ClickUp key, a GitHub token, or a password.
