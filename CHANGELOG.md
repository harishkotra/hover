# Changelog

All notable changes to Hover are documented here.

## 0.2.2 - 2026-12-14

- Open Choose an action by default, with a removable preview of selected or copied text.
- Read browser text selections by range and wait for shortcut keys to lift before trying Copy.
- Add a translation target and opt-in Translate and replace shortcut for editable selections.
- Keep clipboard fallback manual and preserve the original field when focus or selection changes.

## 0.2.1 - 2026-12-13

- Show live permission checks in Setup Guide and Settings → Privacy.
- Retry selection capture after a right-click menu closes and use neutral wording when no text is available.
- Add a draggable prompt header and direct Settings access. Use a system cursor symbol in the menu bar.
- Show the prompt on launch and reopen after setup. Add Open Hover to the menu bar.
- Remove temporary packaging copies so they do not accumulate in Spotlight.
- Open the matching System Settings pane for each permission, with separate controls for Microphone and Speech Recognition.
- Open the prompt when keyboard automation is unavailable and prefer direct Accessibility selection reads.
- Save provider keys in the local login Keychain on builds without data protection access groups.
- Check version metadata on hoverformac.com and direct buyers to their original purchase for downloads.
- Add Services > Ask Hover and Ask with Clipboard for selection actions without Accessibility.
- Build universal ad hoc DMGs with installation instructions and SHA-256 checksums.

## 0.1.0 - 2026-06-02

### Added

- Added the first paid/supporter preview release of Hover for Mac.
- Added a macOS menu bar app that opens an AI assistant beside the cursor.
- Added global `Command-Shift-X` triggering and optional triple right-click triggering.
- Added action presets for explain, rewrite, summarize, reply, translate, fix grammar, and ask.
- Added empty prompt mode so users can ask Hover without selecting text first.
- Added output actions for copy result, replace selection, and paste to active app.
- Added local-first provider support for LM Studio and Ollama.
- Added OpenAI, Featherless, and custom OpenAI-compatible endpoint support.
- Added automatic local model discovery for LM Studio and Ollama when their local servers are available.
- Added secure API key storage through non-syncing macOS Keychain items.
- Added first-run onboarding for permissions, providers, model setup, and connection testing.
- Added connection health checks with plain-language error states.
- Added optional screen context and Accessibility text extraction.
- Added optional push-to-talk voice input.
- Added context transparency inside the floating panel so users can see what context is being used.
- Added a privacy tab explaining what stays local, what may be sent to external providers, and why permissions are needed.
- Added GitHub Releases-backed in-app updates through Sparkle.
- Added release automation that generates a DMG, Sparkle update ZIP, and signed `appcast.xml` for each GitHub release.
- Added OSS documentation, release guidance, security policy, contribution guide, and privacy policy.

### Notes

- This release can be distributed as an unsigned supporter-preview DMG. macOS Gatekeeper will warn users until Hover is signed and notarized with a Developer ID certificate.
- Sparkle update archives are signed separately from Apple Developer ID signing so Hover can reject tampered update downloads.

## 0.0.1 - 2026-06-02

### Added

- Added the initial public launch build of Hover for Mac.
