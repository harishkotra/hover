import Foundation

@main
struct PromptTests {
    @MainActor
    static func main() async throws {
        precondition(GlobalTriggerManager.sanitize("  foo\r\nbar ") == "foo\nbar")
        precondition(GlobalTriggerManager.sanitize(String(repeating: "x", count: 25_000)).count == 24_000)
        for mask in 0..<16 {
            let expected = Set(PrivacyPane.allCases.enumerated().compactMap { index, pane in
                (mask & (1 << index)) != 0 ? pane : nil
            })
            precondition(PrivacyPane.grantedPermissions(check: expected.contains) == expected)
        }
        print("All 16 permission combinations passed")
        for pane in PrivacyPane.allCases {
            var attempts: [URL] = []
            let opened = pane.open { url in
                attempts.append(url)
                return true
            }
            precondition(opened && attempts.count == 1 && attempts.first?.query == pane.rawValue)
            attempts.removeAll()
            let fallback = pane.open { url in
                attempts.append(url)
                return url.query == nil
            }
            precondition(!fallback && attempts.count == 3 && attempts.last?.query == nil)
        }
        print("Privacy pane routing and fallback passed")
        let version = UpdateController.latestVersion(from: Data(#"{"version":"0.2.10"}"#.utf8))
        precondition(version == "0.2.10")
        precondition(version?.compare("0.2.9", options: .numeric) == .orderedDescending)
        for invalid in ["Not Found", "{}", #"{"version":"oops"}"#] {
            precondition(UpdateController.latestVersion(from: Data(invalid.utf8)) == nil)
        }

        let suite = "dev.hover.test.\(UUID())"
        guard let preferences = UserDefaults(suiteName: suite) else { fatalError("Test suite unavailable") }
        defer { preferences.removePersistentDomain(forName: suite) }
        let store = KeychainStore(service: suite)
        let settings = SettingsViewModel(keychainStore: store, userDefaults: preferences)
        settings.applyPreset(.openAI)
        defer { settings.clearCurrentAPIKey() }
        settings.apiKey = "dummy-test-only"
        guard settings.save() else { fatalError("OpenAI save failed") }
        let reopened = SettingsViewModel(keychainStore: store, userDefaults: preferences)
        let configuration = try reopened.makeConfiguration()
        precondition(reopened.selectedPreset == .openAI && configuration.apiKey == "dummy-test-only")
        reopened.clearCurrentAPIKey()
        let cleared = SettingsViewModel(keychainStore: store, userDefaults: preferences)
        precondition(cleared.apiKey.isEmpty)
        print("OpenAI settings save, reload and clear passed")

        // No selected text or source app, no AX calls, no real provider.
        let model = FloatingResponseViewModel(
            selectedText: nil, sourceApplicationProcessIdentifier: nil,
            llmClient: LLMClient(), speechTranscriptionService: nil,
            configurationProvider: { throw TestError.reachedConfiguration },
            screenContextProvider: { nil }
        )
        precondition(!model.hasInput && model.availableActions.contains(.preset(.translate)))
        let noSelection = FloatingResponseViewModel(
            selectedText: nil, sourceApplicationProcessIdentifier: 123,
            llmClient: LLMClient(), speechTranscriptionService: nil,
            configurationProvider: { throw TestError.reachedConfiguration },
            screenContextProvider: { nil }
        )
        precondition(noSelection.availableActions == model.availableActions)
        noSelection.promptText = "Guten Abend!"
        precondition(noSelection.hasInput)
        noSelection.submitPreset(.translate)
        precondition(noSelection.selectedText == "Guten Abend!")
        let clipboard = FloatingResponseViewModel(
            selectedText: "Guten Abend!", sourceApplicationProcessIdentifier: 123,
            llmClient: LLMClient(), speechTranscriptionService: nil,
            configurationProvider: { throw TestError.reachedConfiguration },
            screenContextProvider: { nil }, isClipboard: true
        )
        clipboard.start()
        precondition(clipboard.phase == .composing && !clipboard.isQuickTranslation)
        precondition(clipboard.contextSummary?.label == "Clipboard text")
        clipboard.clearInput()
        precondition(!clipboard.hasInput && !clipboard.isClipboard)
        let selection = GlobalTriggerManager.input(selection: " Hallo ") { fatalError("Unexpected clipboard read") }
        precondition(selection.text == "Hallo" && !selection.isClipboard)
        let fallback = GlobalTriggerManager.input(selection: "  ") { " Kopiert " }
        precondition(fallback.text == "Kopiert" && fallback.isClipboard)
        precondition(GlobalTriggerManager.input(selection: nil) { nil }.text == nil)
        precondition(ScreenContextService.substring("🌷 Grüße!", range: CFRange(location: 3, length: 5)) == "Grüße")
        for bad in [CFRange(location: -1, length: 1), CFRange(location: 1, length: Int.max),
                    CFRange(location: 0, length: 1), CFRange(location: 2, length: 0)] {
            precondition(ScreenContextService.substring("🌷", range: bad) == nil)
        }
        precondition(FloatingResponseViewModel.preservingWhitespace(of: "  Hallo!\n", translation: " Hoi! ") == "  Hoi!\n")
        precondition(!settings.translateOnShortcut && settings.translationLanguage == "English")
        settings.translateOnShortcut = true
        settings.translationLanguage = "Dutch"
        let quick = SettingsViewModel(keychainStore: store, userDefaults: preferences)
        precondition(quick.translateOnShortcut && HoverActionPreset.translationPrompt(into: quick.translationLanguage).contains("natural Dutch"))
        print("Selection, clipboard, typed actions and translation settings passed")
        model.start()
        precondition(model.phase == .composing && !model.canPasteResult)
        model.promptText = "Typed prompt"
        model.submitPrompt()
        for _ in 0..<100 where model.phase == .loading {
            try await Task.sleep(nanoseconds: 10_000_000)
        }
        precondition(model.phase == .failed("Reached configuration"))
        print("Version parsing and typed prompt passed")
    }

    enum TestError: LocalizedError {
        case reachedConfiguration
        var errorDescription: String? { "Reached configuration" }
    }
}
