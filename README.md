# LifeOS

[![CI — 7 Gates](https://github.com/mubtikr/lifeos/actions/workflows/ci.yml/badge.svg)](https://github.com/mubtikr/lifeos/actions/workflows/ci.yml)
[![Release](https://github.com/mubtikr/lifeos/actions/workflows/release.yml/badge.svg)](https://github.com/mubtikr/lifeos/actions/workflows/release.yml)
[![Latest release](https://img.shields.io/github/v/release/mubtikr/lifeos)](https://github.com/mubtikr/lifeos/releases/latest)

**LifeOS** solves the core failure of modern productivity tools — feeling weeks blur from Saturday to Thursday without meaningful progress toward your Future Self — by unifying **Identity, Time/Focus, Health/Habits, Automated Finance/Assets, Knowledge/Subscriptions, and Spirituality/Relationships** into one self-hosted **Rust + PostgreSQL 16 Context Graph** fronted by a 120fps **Flutter (Impeller)** app for **iPhone, macOS, Windows, and Android**, with thin native OS bridges (Pigeon).

Every push to `main` (every merged PR) is evaluated by the release pipeline and produces a phase-based SemVer GitHub Release with Android, macOS, and Windows artifacts plus a private Internal TestFlight iOS build — see [Download the latest release](#download-the-latest-release) and Doc 09 Addendum v3.9.

## Architecture

Monorepo layout (Doc 07 §1):

```text
lifeos/
├── backend/                    Rust workspace (Axum + Tokio + SQLx)
│   ├── crates/domain/          Pure zero-IO domain structs & math
│   ├── crates/application/     Use-case services, ports, event emission
│   ├── crates/infrastructure/  SQLx Postgres/TimescaleDB/pgvector repos, adapters
│   ├── crates/interface/       Axum HTTP/WebSocket routers, OpenAPI 3.1
│   └── migrations/             Versioned reversible SQLx migrations
├── client/
│   ├── apps/lifeos_app/        Unified Flutter app (iOS, macOS, Windows, Android)
│   └── packages/
│       ├── lifeos_ui/          Design-system widgets, 5-state skeletons, goldens
│       ├── native_bridge/      Pigeon schemas → Dart ↔ Swift/Kotlin bindings
│       └── api_client/         Generated Dart client from the OpenAPI 3.1 spec
├── services/laya-service/      Containerized local Laya System 1 service
├── packages/design-tokens/     Canonical tokens.json → LifeOSTokens generators
├── fastlane/                   Private Internal TestFlight + macOS notarization/DMG lanes
├── scripts/                    Release/versioning tooling, icon pipeline, dev install
├── deploy/                     Coolify v4 deployment runbook + env contract
├── design/logo/                Brand masters (single icon source of truth)
├── docs/                       Product & engineering docs 01–09 (Markdown)
└── .github/workflows/          CI (7 gates) + release pipeline + PR reviewer
```

**Data flow:** Flutter client (Riverpod + go_router + Drift SQLCipher offline cache) ⇄ Rust Axum API/WebSocket hub ⇄ PostgreSQL 16 + TimescaleDB + pgvector + Redis/Valkey, with Laya System 1 (local ONNX) and OpenCode Go System 2 behind a PII-stripping LiteLLM gateway. Apple-only capabilities (FamilyControls, HealthKit, Live Activities, menu-bar companion, Mac pairing QR) sit behind the platform-capability service (`client/apps/lifeos_app/lib/core/platform/platform_capabilities.dart`) and are hidden on platforms that cannot support them — Windows gets the shared core in a desktop layout.

## Quickstart (development)

Prerequisites: Docker, Rust (stable), Flutter 3.50.1 (stable) + Dart 3.14, Melos 8, Ruby 3.3 + Bundler (only for fastlane lanes).

```bash
# 1. Start the local data stack (PostgreSQL 16 + TimescaleDB + pgvector, Valkey)
docker compose up -d

# 2. Run the Rust backend (health: /health/live, /health/ready on :8080)
cd backend && cargo run

# 3. Bootstrap the Dart/Flutter workspace and run the app
flutter pub get
dart pub global activate melos            # melos 8 reads scripts from the root pubspec.yaml
cd client/apps/lifeos_app
flutter run -d macos                      # or: flutter run -d ios / -d <android-device>
```

Checks (all must stay green):

```bash
cd backend && cargo fmt --check && cargo clippy --all-targets --all-features -- -D warnings && cargo test --workspace
melos run format && melos run analyze && melos run test   # from the repo root
melos run test:goldens                                    # macOS renderer, 3 variants
(cd fastlane && bundle exec fastlane ios validate_config)
```

## Download the latest release

Every release is published at **[github.com/mubtikr/lifeos/releases/latest](https://github.com/mubtikr/lifeos/releases/latest)**:

| Platform | Artifact | Notes |
| --- | --- | --- |
| Android | `LifeOS-android.apk` (+ `LifeOS-android.aab`) APK / AAB | Release-signed with the Android keystore when the signing secrets are configured |
| macOS | `LifeOS-macos.dmg` | Developer ID signed + notarized + stapled (Doc 06 §5.3) |
| Windows | `LifeOS-windows-x64.zip` | Extract and run `lifeos_app.exe` — unsigned in v1 |
| iOS | Private Internal TestFlight (internal testers only) | Not a public artifact (Doc 06 §5.2) |

Versions follow the phase-based SemVer rule in [Doc 09 Addendum v3.9](docs/09%20%E2%80%94%20Execution%20Guards%20%E2%80%94%20UI%20Skill%20Routing%2C%20Device%20Testing%20%26%20App%20Icon%20Pipeline.md#addendum-v39--release--versioning-policy-binding): `fix:` → patch, `feat:` → minor, and a `phase-complete` label → `(N+1).0.0` for Doc 05 phase N (phase 0 → 1.0.0, phase 1 → 2.0.0, …); pre-1.0 while phase 0 is open.

## Documentation index

| Doc | Topic |
| --- | --- |
| [Doc 01](docs/01%20%E2%80%94%20UX_UI%20Design%20System%2C%20Color%20Schema%20%26%20Cross-Platform%20Screens.md) | UX/UI design system, color schema, cross-platform screens (10 UI/UX laws) |
| [Doc 02](docs/02%20%E2%80%94%20Core%20Modules%20Spec_%20Identity%2C%20Time_Focus_Blocking%20%26%20Spiritual_Relational.md) | Core modules: Identity, Time/Focus/Blocking, Spiritual/Relational |
| [Doc 03](docs/03%20%E2%80%94%20Core%20Modules%20Spec_%20Automated%20Finance%2C%20Health_Habits%2C%20Knowledge%20%26%20Integrations.md) | Core modules: Finance, Health/Habits, Knowledge, Integrations |
| [Doc 04](docs/04%20%E2%80%94%20AI%20Engine%20(Laya%20System%201%20%2B%20OpenCode%20Go)%2C%20Cross-Module%20Logic%20%26%20Notification%20Matrix.md) | AI engine, cross-module logic, notification matrix |
| [Doc 05](docs/05%20%E2%80%94%20Master%20PRD%20%26%20Prioritized%20Agent%20Execution%20Backlog%20(Source%20of%20Truth).md) | Master PRD, phased roadmap, execution backlog |
| [Doc 06](docs/06%20%E2%80%94%20Engineering%20Constitution%2C%20Best-Practice%20Rules%20%26%20Private%20iOS%20Distribution%20Guide.md) | Engineering constitution, CI gates, private iOS distribution |
| [Doc 07](docs/07%20%E2%80%94%20Spec-Kit%20Contracts%2C%20API%20%26%20Schema%20Baseline%2C%20Test%20Fixtures%20%26%20PR%20Reviewer%20Rubric.md) | Contracts, schema baseline, fixtures, PR reviewer rubric |
| [Doc 08](docs/08%20%E2%80%94%20ClickUp%20Board%20Setup%20%26%20Full%20Agent-Ready%20Task%20Specifications%20(All%2041%20Tasks).md) | Task specifications & global non-negotiable rules |
| [Doc 09](docs/09%20%E2%80%94%20Execution%20Guards%20%E2%80%94%20UI%20Skill%20Routing%2C%20Device%20Testing%20%26%20App%20Icon%20Pipeline.md) | Execution guards, release & versioning policy (v3.9) |
| [Deploy runbook](deploy/README.md) | Coolify v4 deployment, env contract, backups |

## License

Private, proprietary project — all rights reserved. No open-source license is granted; no `LICENSE` file exists by design.
