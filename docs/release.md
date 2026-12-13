# Direct distribution without an Apple developer account

Hover targets macOS 14 and newer on Apple silicon and Intel. The default
DMG contains an ad hoc signed app. This signature does not establish publisher
identity or provide Apple notarization. Gatekeeper may require approval for
each new build. Managed Macs may prevent installation entirely.

## Build

Use Xcode or compatible Command Line Tools. Leave DEVELOPER_ID_APPLICATION
and NOTARYTOOL_PROFILE unset. Increment MARKETING_VERSION and
CURRENT_PROJECT_VERSION in both target configurations for each new build.
Run from the repository root in a logged-in macOS session.

```bash
bash scripts/test.sh
scripts/build_dmg.sh
```

The tests create temporary Keychain items with dummy values, then delete them.
The build prefers Xcode. The command-line fallback uses the macOS 26.5 SDK
when available because Command Line Tools 27.2 lacks SwiftUIMacros.
Set HOVER_SDK to override the SDK for tests and command-line builds.

The script verifies both architectures, applies hardened runtime, verifies
the signature, adds the install guide, checks the image and creates a SHA-256
checksum. Distribute the exact same DMG to all buyers for this version.
Rebuilding can change its identity and trigger new permission prompts.

## Before purchase

Disclose the macOS requirements and Apple verification warning on the sales
page. Explain that installation requires a Mac that allows manual approval.
Provide the [install guide](../release/Install.txt) alongside the download.
Publish the SHA-256 digest on a trusted page separate from the DMG.
A checksum helps identify a changed file but cannot authenticate the developer.

## Deliver the update

1. Complete the [DMG checks](../release/DMG_CHECKLIST.md).
2. Deploy the private [buyer download](https://hoverformac.com/download)
   with the same DMG and checksum. Replace the paid download in Dodo Payments.
   Verify both downloads before announcing the update. Buyers on 0.2.0 need
   the manual download link because their old updater cannot discover this release.
3. Publish build/release/updates.json at https://hoverformac.com/updates.json
   on the separate marketing site. Only version metadata is public.
4. Verify the public response matches the generated file and check from the menu.

```bash
curl -fsSL https://hoverformac.com/updates.json | diff - build/release/updates.json
```

Check for Updates compares the public version with the installed version.
It never downloads or installs a binary. If the site is offline or metadata
is missing, Hover displays manual download and support instructions.
