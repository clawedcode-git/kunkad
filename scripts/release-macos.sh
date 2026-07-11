#!/usr/bin/env bash
#
# Build a signed + notarized + stapled KunKad release for macOS.
#
# Tauri signs and notarizes automatically during `tauri build` when the right
# credentials are in the environment. This wrapper just validates that they're
# present (so you fail fast instead of shipping an unsigned DMG), runs the
# build, then verifies the result with the same checks Gatekeeper uses.
#
# See docs/SIGNING.md for how to obtain the certificate and credentials and
# which variables to export.
#
# Required:
#   APPLE_SIGNING_IDENTITY   e.g. "Developer ID Application: Jane Doe (AB12CD34EF)"
#
# Notarization — provide EITHER the Apple-ID trio…
#   APPLE_ID                 your Apple ID email
#   APPLE_PASSWORD           an app-specific password (not your Apple ID password)
#   APPLE_TEAM_ID            your 10-char Developer Team ID
# …OR an App Store Connect API key:
#   APPLE_API_ISSUER, APPLE_API_KEY, APPLE_API_KEY_PATH
#
set -euo pipefail
cd "$(dirname "$0")/.."

fail() { printf '\033[31m✗ %s\033[0m\n' "$1" >&2; exit 1; }
ok()   { printf '\033[32m✓ %s\033[0m\n' "$1"; }
info() { printf '\033[36m→ %s\033[0m\n' "$1"; }

# --- 1. Validate credentials -------------------------------------------------
[ -n "${APPLE_SIGNING_IDENTITY:-}" ] || fail \
  "APPLE_SIGNING_IDENTITY is not set. See docs/SIGNING.md."

# Confirm the identity actually exists in the keychain before a long build.
if ! security find-identity -v -p codesigning | grep -qF "${APPLE_SIGNING_IDENTITY}"; then
  fail "Signing identity '${APPLE_SIGNING_IDENTITY}' not found in the keychain.
       Run: security find-identity -v -p codesigning"
fi
ok "Signing identity present in keychain"

has_apple_id=0; has_api_key=0
[ -n "${APPLE_ID:-}" ] && [ -n "${APPLE_PASSWORD:-}" ] && [ -n "${APPLE_TEAM_ID:-}" ] && has_apple_id=1
[ -n "${APPLE_API_ISSUER:-}" ] && [ -n "${APPLE_API_KEY:-}" ] && [ -n "${APPLE_API_KEY_PATH:-}" ] && has_api_key=1
if [ "$has_apple_id" -eq 0 ] && [ "$has_api_key" -eq 0 ]; then
  fail "No notarization credentials found. Set either APPLE_ID + APPLE_PASSWORD +
       APPLE_TEAM_ID, or APPLE_API_ISSUER + APPLE_API_KEY + APPLE_API_KEY_PATH.
       See docs/SIGNING.md."
fi
ok "Notarization credentials present ($([ "$has_apple_id" -eq 1 ] && echo "Apple ID" || echo "API key"))"

# --- 2. Build (Tauri signs + notarizes + staples inline) ---------------------
info "Building — Tauri will sign, submit to Apple notarization, and staple…"
bun run tauri build

# --- 3. Verify the artifacts -------------------------------------------------
app="src-tauri/target/release/bundle/macos/KunKad.app"
dmg=$(ls -t src-tauri/target/release/bundle/dmg/KunKad_*_aarch64.dmg 2>/dev/null | head -1)
[ -d "$app" ] || fail "Built app not found at $app"
[ -n "$dmg" ] || fail "Built DMG not found under bundle/dmg/"

info "Verifying code signature (strict)…"
codesign --verify --deep --strict --verbose=2 "$app" || fail "codesign verification failed"
ok "Code signature valid"

info "Verifying Gatekeeper assessment…"
spctl --assess --type execute --verbose=4 "$app" || fail "Gatekeeper rejected the app"
ok "Gatekeeper accepts the app"

info "Checking the notarization ticket is stapled…"
xcrun stapler validate "$app" || fail "App is not stapled"
xcrun stapler validate "$dmg" || fail "DMG is not stapled"
ok "Notarization ticket stapled to app and DMG"

printf '\n\033[32m✓ Release ready:\033[0m %s\n' "$dmg"
printf '  It will open with a double-click on any Mac — no Gatekeeper warning.\n'
