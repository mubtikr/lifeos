#!/bin/sh
# TASK-012 — emit the effective macOS entitlements for this signing setup.
#
# `keychain-access-groups` (Keychain Sharing) is a restricted entitlement: it
# requires a signed build with a provisioning profile. Ad-hoc / unsigned builds
# (CODE_SIGN_IDENTITY "-", no team — the local Flutter default and the CI
# unsigned release fallback) cannot carry it: Xcode refuses to sign them.
#
# Signed builds (a development team + real signing identity selected in Xcode)
# keep the entitlement so flutter_secure_storage uses the Data Protection
# Keychain with no per-access prompt; ad-hoc builds get it stripped and the
# Dart session falls back to the legacy Keychain at runtime.
#
# The Prepared*.entitlements files are committed in their ad-hoc form so the
# build graph always finds the CODE_SIGN_ENTITLEMENTS input; on ad-hoc builds
# this script rewrites identical bytes (clean git tree).
set -euo pipefail

case "${CONFIGURATION:-Debug}" in
  Release)
    source_entitlements="${SRCROOT}/Runner/Release.entitlements"
    out="${SRCROOT}/Runner/PreparedRelease.entitlements"
    ;;
  *)
    source_entitlements="${SRCROOT}/Runner/DebugProfile.entitlements"
    out="${SRCROOT}/Runner/PreparedDebugProfile.entitlements"
    ;;
esac
cp "${source_entitlements}" "${out}"

if [ -z "${DEVELOPMENT_TEAM:-}" ] || [ -z "${CODE_SIGN_IDENTITY:-}" ] || [ "${CODE_SIGN_IDENTITY}" = "-" ]; then
  /usr/libexec/PlistBuddy -c 'Delete :keychain-access-groups' "${out}" >/dev/null 2>&1 || true
fi
