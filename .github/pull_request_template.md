## Read first
- PLAN.md section(s):
- RESEARCH.md section(s):
- SCREEN_RESEARCH.md chapter/section(s):
- Repo docs/skills consulted: AGENTS.md, docs/01, docs/09 (Guards 1–3), `ui-ux-pro-max`, Impeccable (Operate/native references), `ux-writing-arabic` (if copy changed)

## What changed
- Summary:
- Technical decisions / open questions:

## Design review oracle (required for UI PRs — blocking)
- Existing skills only: `ui-ux-pro-max` routing + Impeccable Operate/native oracle + `ux-writing-arabic` copy oracle (no new skill folder/file; optional `DESIGN.md`/`PRODUCT.md` notes derived from tokens only):
- Impeccable references applied: `operate.md`, `mode-operate.md`, `critique-rubric.md`, `adapt.native.md`, `ios.md`, `android.md`, `harden.md`, `clarify.md`, `layout.md`, `typeset.md`, `animate.md` (list which)
- Doc 01 contract checks: tokens only (no hardcoded colors/margins), hierarchy, single gold primary CTA, restrained accents, layout-matched skeletons, 150–250ms state-only motion + Reduce Motion, 44pt iOS / 48dp Android targets, WCAG AA contrast, 1.3× text safety
- States covered: default / hover / focus / active / disabled / loading / empty / offline / error
- Mobile vs desktop (window classes): structural adaptation verified (not stretched phone)
- Route/entry visibility & truthfulness (blocking): every `GoRoute` and off-router surface mapped in `route_catalog.dart` + `docs/10 — Route & Surface Visibility Matrix.md`, reachable or explicitly platform-gated with honest guidance; visibility test passes; no orphan route, dead control or fake affordance

## Localization / Arabic completeness (blocking if user-visible copy or locale surface changed)
- `ux-writing-arabic` review + chapter fix table applied:
- No untranslated English (Dart / native / server payloads / enums / dates / errors):
- ICU plurals, locale number/date/currency formatting, bidi isolation, RTL icon direction verified:
- Glossary terms used:
- Golden/screenshot evidence in EN, AR RTL, dark/light, 1.3×:

## Tests & evidence
- Backend: `cargo fmt --check`, `cargo clippy ...`, `cargo test`/nextest results:
- Client: `flutter analyze --fatal-infos`, `melos run test`, `melos run test:goldens` results:
- API request/response evidence (redacted, no secrets):
- Device verification (Android Genymotion → iOS Simulator/device → macOS; Windows/tablet when affected) — real-data screenshots attached to PR body only, never committed:
- Route/surface visibility proof:

## Deploy / release impact
- Path classification (`git diff --name-only origin/main...HEAD | bash scripts/release/classify_changes.sh`):
  - Client release: yes/no
  - Backend CI / deploy: yes/no
- Confirmations: no docs-only release/deploy; no secrets printed/committed; unrelated dirty files untouched.
