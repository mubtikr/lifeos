# Apple Family Controls — Distribution Entitlement Request Manifest

**Task:** TASK-005 — Private iOS Signing, fastlane Internal TestFlight & App Store Readiness
**Source of truth:** Doc 06 §5.1 — *Critical Apple Technical Detail: The FamilyControls Entitlement*
**ClickUp:** https://app.clickup.com/t/1200450000009634/123tp5xghcy (task `123tp5xghcy`)

## 1. Why there are two tiers

LifeOS blocks distracting apps with Apple's Screen Time API (`FamilyControls`,
`DeviceActivity`, `ManagedSettings`). Apple gates that capability behind two separate
entitlements:

| Tier | Entitlement key | Availability | Used for |
| --- | --- | --- | --- |
| Development | `com.apple.developer.family-controls.development` | Immediate with a paid Apple Developer Program membership, zero approval wait | Stage 1 — local Xcode / direct device installs (`scripts/install-dev-ios.sh`) |
| Distribution | *Family Controls (Distribution)* — requested in App Store Connect | Manual Apple review (typically 4 business days to 2–3 weeks) | Stage 2 — TestFlight, Ad Hoc, App Store |

The development entitlement is configured in `client/apps/lifeos_app/ios/Runner/Runner.entitlements`.
The distribution tier **must not** be added to the entitlement file until Apple approves it.

### Current status — 2026-12-16

- **Part 1 portal setup (done):** App Group `group.com.lifeos.lifeosApp` registered and assigned to
  all five App IDs (`com.lifeos.lifeosApp` + the four extensions); Family Controls (development)
  capability enabled on the main app and the three Screen Time extensions.
- **Distribution request (submitted, pending Apple review):** Request ID `QX2Y2SD8T6`.
  Apple reviews per App ID — follow up in *Identifiers → App ID → Capability Requests* that
  `com.lifeos.lifeosApp.DeviceActivityMonitor`, `.ShieldConfiguration` and `.ShieldAction`
  each have their own request on file.
- **Release builds are gated off until approval:** the TestFlight/App Store build uses
  `*.Release.entitlements`, which omit Family Controls and keep HealthKit + App Groups, so the
  archive/export/upload succeeds without the distribution entitlement. In Dart,
  `kFocusShieldDistributionApproved = false` in
  `client/apps/lifeos_app/lib/features/focus_shield/data/native_focus_shield_host.dart` keeps
  Focus Shield disabled on iOS Release builds (the bypass screen shows the calm "coming soon"
  state). Debug/Profile builds still carry the development entitlement, so direct Xcode/USB
  installs (`flutter run`) have the full Focus Shield today.
- **To re-enable after Apple approves:** add `com.apple.developer.family-controls` to the four
  `*.Release.entitlements` files (and enable the approved capability on the 4 App IDs), set
  `kFocusShieldDistributionApproved = true`, update the `validate_config` check in
  `fastlane/Fastfile` (it currently asserts the Release entitlements carry no Family Controls),
  and let the next release regenerate profiles via `sigh`.

## 2. Bundle IDs to submit — each one separately

Apple requires the request for the **main app bundle ID AND separately for every Screen Time
app extension bundle ID** (Doc 06 §5.1, "crucial gotcha"). Submit one request per row:

| # | Surface | Bundle ID | State today |
| --- | --- | --- | --- |
| 1 | Main app (`Runner`, iOS) | `com.lifeos.lifeosApp` | Live (built in this repo) |
| 2 | Device Activity Monitor extension | `com.lifeos.lifeosApp.DeviceActivityMonitor` | Reserved — target created by TASK-105 |
| 3 | Shield Configuration extension | `com.lifeos.lifeosApp.ShieldConfiguration` | Reserved — target created by TASK-105 |
| 4 | Shield Action extension | `com.lifeos.lifeosApp.ShieldAction` | Reserved — target created by TASK-105 |

`com.lifeos.lifeosApp` is the live `PRODUCT_BUNDLE_IDENTIFIER` of the iOS `Runner` target
(verified in `client/apps/lifeos_app/ios/Runner.xcodeproj/project.pbxproj`). The extension IDs
follow the same `com.lifeos.lifeosApp.<Extension>` convention already used by
`com.lifeos.lifeosApp.RunnerTests`; the extension targets themselves do not exist yet — TASK-105
creates them. Each reserved ID must be re-verified against the real target's
`PRODUCT_BUNDLE_IDENTIFIER` before the Distribution request is filed.

## 3. Request flow

1. Sign in to App Store Connect ▸ *Users and Access* (Account Holder or Admin role).
2. Open the LifeOS app record and go to the *App Information* / *Capabilities* section.
3. Register each bundle ID from §2 in *Certificates, Identifiers & Profiles* first (main app
   already registered; the three extension IDs are added when TASK-105 creates the targets).
4. For **each** identifier, request the *Family Controls (Distribution)* capability and submit
   the justification below.
5. Wait for Apple's approval per identifier; only then add `com.apple.developer.family-controls`
   to the distribution provisioning profiles and enable the `internal_testflight` lane's
   signed export.

## 4. Justification text (reuse per identifier)

> LifeOS is a personal productivity and wellbeing app that helps a single user protect
> focused deep-work sessions and prayer times. It uses FamilyControls, DeviceActivity and
> ManagedSettings to let the user choose which apps to shield during a focus session, to
> present a calm custom shield screen with an emergency-unlock flow, and to report the
> user's own daily screen-time ledger back to the user. The blocking data is stored only on
> the user's device and in the user's private account (encrypted, per-user tenancy); it is
> never sold, shared with third parties, or used for advertising or tracking. The app has no
> public social features and no advertising SDKs.

## 5. Verification

`bundle exec fastlane ios validate_config` (CI job `ios-signing-validate`) asserts that this
manifest exists and lists all four bundle IDs, that both privacy manifests are valid and wired
into the targets, that all five Info.plist usage strings are present, that the Debug/Profile
entitlements carry the Family Controls development entitlement, that the Release entitlements
keep the shared App Group and carry **no** Family Controls entitlement while approval is
pending (and are wired into the Xcode Release configurations), and that both signing lanes are
in place.
