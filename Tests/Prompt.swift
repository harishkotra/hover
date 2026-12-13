import Foundation

@main
struct PromptTests {
    @MainActor
    static func main() async throws {
        precondition(GlobalTriggerManager.sanitize("  foo\r\nbar ") == "foo\nbar")
        precondition(GlobalTriggerManager.sanitize(String(repeating: "x", count: 25_000)).count == 24_000)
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
