fastlane documentation
----

# Installation

Make sure you have the latest version of the Xcode command line tools installed:

```sh
xcode-select --install
```

For _fastlane_ installation instructions, see [Installing _fastlane_](https://docs.fastlane.tools/#installing-fastlane)

# Available Actions

## iOS

### ios validate_config

```sh
[bundle exec] fastlane ios validate_config
```

Validate the privacy manifest, every Info.plist usage string, the Family Controls development entitlement and the signing lanes with zero errors (TASK-005 acceptance criterion).

### ios internal_testflight

```sh
[bundle exec] fastlane ios internal_testflight
```

Stage 2 — build and upload a private Internal TestFlight build (zero public listing, internal testers only).

----


## macos

### macos notarize_macos

```sh
[bundle exec] fastlane macos notarize_macos
```

macOS Developer ID signing + notarytool notarization + stapling (Doc 06 §5.3-5).

----

This README.md is auto-generated and will be re-generated every time [_fastlane_](https://fastlane.tools) is run.

More information about _fastlane_ can be found on [fastlane.tools](https://fastlane.tools).

The documentation of _fastlane_ can be found on [docs.fastlane.tools](https://docs.fastlane.tools).
