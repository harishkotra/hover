# Changelog

All notable changes to Hover are documented here.

## 0.2.1 - 2026-07-11

### Added

- Added Express Mode: auto-runs the last action and replaces the selection inline, skipping the floating panel entirely. Hold ⌥ while triggering to show the grid instead.
- Added Bring Back Last Response: press Command-Shift-Z to recall the last generated response in a floating panel.
- Added streaming Stop button: a stop icon appears in the panel header while the model is generating, letting users cancel mid-stream.

### Changed

- The global trigger capture now detects the Option (⌥) modifier key for Express Mode bypass.

## 0.2.0 - 2026-07-09

### Added

- Added custom actions: users can now create, edit, and delete their own named prompt presets alongside the 7 built-in actions, with a choice of 20 SF Symbol icons.
- Added a local-only token and cost meter that tracks daily/weekly usage with no prompts, completions, or API keys ever stored to disk.
- Added a new Usage tab in Settings with today's token counts, estimated cost, a 7-day stacked bar chart, and per-model breakdown.
- Added atomic plist-based persistence for usage data at `~/Library/Application Support/Hover/usage.plist`.
- Added a price table covering 30+ cloud models for cost estimation; local models (LM Studio, Ollama) are detected and reported as free.

### Changed

- The floating panel action grid now renders built-in presets and user-defined custom actions in one unified layout.

### Notes

- The token meter is fully offline. No network calls, no telemetry, no third-party dependencies.
- Usage data can be cleared at any time from the Settings > Usage tab.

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
