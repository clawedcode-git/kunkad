# Signing & notarizing KunKad for macOS

The public DMGs are currently **unsigned**, so Gatekeeper warns on first launch.
To ship a build that opens with a plain double-click, macOS requires two things:

1. **Code signing** with an *Apple Developer ID Application* certificate.
2. **Notarization** — uploading the signed app to Apple, which scans it and
   issues a ticket that gets *stapled* into the app and DMG.

The build is already wired for both: `bun run tauri build` (and the
[`scripts/release-macos.sh`](../scripts/release-macos.sh) wrapper) will sign,
notarize, and staple automatically **when the credentials below are present in
the environment**. With them unset, the build stays unsigned — no change to the
current flow.

## One-time setup

### 1. Join the Apple Developer Program
Signing certificates and notarization both require a paid membership
(USD 99/yr): <https://developer.apple.com/programs/>. Note your **Team ID** (a
10-character code, e.g. `AB12CD34EF`, shown under Membership).

### 2. Create a *Developer ID Application* certificate
In Xcode: **Settings → Accounts → your team → Manage Certificates → +
→ Developer ID Application**. This installs the cert + private key into your
login keychain. Confirm it's there and copy its exact name:

```sh
security find-identity -v -p codesigning
# → "Developer ID Application: Jane Doe (AB12CD34EF)"
```

### 3. Create an app-specific password for notarization
At <https://appleid.apple.com> → **Sign-In and Security → App-Specific
Passwords**, generate one for "KunKad notarization". (Alternatively, use an
App Store Connect API key — see the variables below.)

## Building a signed release

Export the credentials, then run the wrapper (it fails fast if anything is
missing and verifies the result):

```sh
export APPLE_SIGNING_IDENTITY="Developer ID Application: Jane Doe (AB12CD34EF)"
export APPLE_ID="jane@example.com"
export APPLE_PASSWORD="abcd-efgh-ijkl-mnop"   # the app-specific password
export APPLE_TEAM_ID="AB12CD34EF"

bun run release:mac
```

> **Never commit these values or paste them anywhere shared.** Keep them in your
> shell profile, a local `.env` you don't track, or your CI's encrypted secrets.

### Using an App Store Connect API key instead of an Apple ID
Set these in place of the `APPLE_ID` / `APPLE_PASSWORD` / `APPLE_TEAM_ID` trio:

```sh
export APPLE_API_ISSUER="<issuer-uuid>"
export APPLE_API_KEY="<key-id>"
export APPLE_API_KEY_PATH="/absolute/path/to/AuthKey_<key-id>.p8"
```

## What the wrapper verifies

After the build, `scripts/release-macos.sh` runs the same checks Gatekeeper
does, so a green run means the DMG really will open cleanly elsewhere:

- `codesign --verify --deep --strict` — the signature is valid.
- `spctl --assess --type execute` — Gatekeeper accepts the app.
- `xcrun stapler validate` — the notarization ticket is stapled to both the
  app and the DMG (so it verifies even offline).

## CI note

The same variables work in CI. Because signing needs the certificate in a
keychain, import it there first from a base64-encoded `.p12`:

```sh
export APPLE_CERTIFICATE="<base64 of your exported .p12>"
export APPLE_CERTIFICATE_PASSWORD="<.p12 export password>"
```

Tauri imports it into a temporary keychain for the build. See the Tauri macOS
code-signing docs for the full CI recipe.
