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

**Design review oracle (Doc 09, Guard 1):** the existing **Impeccable** skill
(installed in the founder's Ops tooling) is the acceptance/review oracle
alongside `ui-ux-pro-max` routing — reference its Operate/native checklist
(`operate.md`, `mode-operate.md`, `critique-rubric.md`, `adapt.native.md`,
`ios.md`, `android.md`, `harden.md`, `clarify.md`, `layout.md`, `typeset.md`,
`animate.md`) in the PR body and verify states, hierarchy, typography, accent,
motion/reduced motion, native conventions, window-class adaptation, WCAG AA,
touch targets and 1.3× text. `ux-writing-arabic` is the copy/translation
oracle. **Do not create any new skill folder or file** — adopt the existing
skills only. Optional `DESIGN.md`/`PRODUCT.md` notes are derived from the
existing tokens, never a skill replacement.

**Localization completeness gate (Doc 09, Guard 1):** every user-visible copy
change gets a `ux-writing-arabic` review, a parity check across English and
Arabic (shared ARB + feature-local strings + native resources), zero
untranslated English, ICU plurals/selects for counts, locale number/date/
currency formatting, bidi isolation, RTL icon direction, and 1.3× overflow
evidence. Missing translations or untranslated English are blocking.

**Visibility / truthfulness gate (Doc 09, Guard 1):** every shipped route,
sheet, dialog, popover or banner must map to a reachable entry or an explicit
platform-gated state in the route/surface visibility catalog and matrix
(`docs/10 — Route & Surface Visibility Matrix.md`). No orphan route, no dead
control, no fake affordance. New routes/screens require a catalog entry,
platform-gating note, back/accessibility/state coverage and tests.

**Device testing is mandatory before any UI PR (Doc 09, Guard 2):** iterate
on the Genymotion Android device (already connected via adb, e.g.
`127.0.0.1:6555`), then verify the same screen/flow on **iOS** (Simulator or
device) and **macOS** before opening the PR. Android-first is the fast loop;
iOS + macOS parity is the merge bar.

**Evidence (Doc 09 v3.5/v3.6):** embed real, populated device screenshots in
the PR body only — never commit screenshots and never present golden renders as
device evidence. Goldens still load the real bundled fonts and cover EN/AR RTL,
dark/light and 1.3×.

App icons and brand marks come only from `scripts/generate-app-icons.sh`
(sources in `design/logo/`) — never hand-place icon PNGs.

Never print a ClickUp key, a GitHub token, or a password.
