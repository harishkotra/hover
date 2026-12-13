//
//  SettingsView.swift
//  Hover
//
//  Created by Hover Contributors on 2026-05-26.
//  Renders the native SwiftUI settings panel for local and OpenAI-compatible endpoints.
//

import AppKit
import ApplicationServices
import SwiftUI

struct SettingsView: View {
    @ObservedObject var viewModel: SettingsViewModel
    @ObservedObject var customActionStore: CustomActionStore
    let onSave: () -> Void
    @State private var revealAPIKey = false
    @State private var isClosingAfterSave = false
    @State private var isShowingActionEditor = false
    @State private var editingAction: CustomAction?
    @State private var isCreatingAction = false
    private let providerPrivacyLinks = [
        ProviderPrivacyLink(
            title: "OpenAI Privacy Policy",
            detail: "Remote API provider",
            urlString: "https://openai.com/policies/privacy-policy"
        ),
        ProviderPrivacyLink(
            title: "OpenAI API Data Controls",
            detail: "API retention and training controls",
            urlString: "https://developers.openai.com/api/docs/guides/your-data"
        ),
        ProviderPrivacyLink(
            title: "Featherless Privacy Policy",
            detail: "Remote API provider",
            urlString: "https://featherless.ai/legal/privacy-policy"
        ),
        ProviderPrivacyLink(
            title: "LM Studio App Privacy",
            detail: "Local model app",
            urlString: "https://lmstudio.ai/app-privacy"
        ),
        ProviderPrivacyLink(
            title: "Ollama Privacy Policy",
            detail: "Local and cloud model provider",
            urlString: "https://ollama.com/privacy"
        )
    ]
    var body: some View {
        ZStack {
            VisualEffectView(material: .windowBackground, blendingMode: .behindWindow, state: .active)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                titleBar

                Divider()
                    .opacity(0.55)

                TabView {
                    SettingsTabPage {
                        inferenceSection
                        promptSection
                    }
                    .tabItem {
                        Label("Inference", systemImage: "cpu")
                    }

                    SettingsTabPage {
                        triggersSection
                    }
                    .tabItem {
                        Label("Triggers", systemImage: "switch.2")
                    }

                    SettingsTabPage {
                        contextSection
                    }
                    .tabItem {
                        Label("Context", systemImage: "eye")
                    }

                    SettingsTabPage {
                        privacySection
                    }
                    .tabItem {
                        Label("Privacy", systemImage: "hand.raised")
                    }

                    SettingsTabPage {
                        actionsSection
                    }
                    .tabItem {
                        Label("Actions", systemImage: "square.text.square")
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 16)
                .padding(.bottom, 10)

                Divider()
                    .opacity(0.55)

                footer
            }
        }
        .frame(width: 700, height: 700)
        .sheet(isPresented: $isShowingActionEditor) {
            ActionEditorSheet(
                action: editingAction,
                isCreating: isCreatingAction,
                        onSave: { savedAction in
                            if isCreatingAction {
                                customActionStore.add(savedAction)
                            } else {
                                customActionStore.update(savedAction)
                            }
                    isShowingActionEditor = false
                    editingAction = nil
                    isCreatingAction = false
                },
                onCancel: {
                    isShowingActionEditor = false
                    editingAction = nil
                    isCreatingAction = false
                }
            )
        }
        .onChange(of: viewModel.baseURLString) { _, _ in
            viewModel.baseURLDidChange()
        }
    }

    private var titleBar: some View {
        HStack(spacing: 14) {
            Image(nsImage: .hoverLogo)
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .shadow(color: Color.accentColor.opacity(0.16), radius: 10, y: 3)
            .frame(width: 42, height: 42)

            VStack(alignment: .leading, spacing: 2) {
                Text("Hover")
                    .font(.system(size: 17, weight: .semibold))
                Text("Settings")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)

            StatusPill(
                title: viewModel.isGlobalListenerEnabled ? "Listener On" : "Listener Off",
                systemImage: viewModel.isGlobalListenerEnabled ? "checkmark.circle.fill" : "pause.circle.fill",
                color: viewModel.isGlobalListenerEnabled ? .green : .secondary
            )
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 20)
    }

    private var triggersSection: some View {
        SettingsSection(title: "Triggers", systemImage: "switch.2") {
            SettingsRow(title: "Global Listener", detail: "Use selected text first, then clipboard text.") {
                Toggle("", isOn: $viewModel.isGlobalListenerEnabled)
                    .labelsHidden()
                    .toggleStyle(.switch)
            }

            SettingsDivider()

            SettingsRow(title: "Triple Right-Click", detail: "Three secondary clicks near the pointer opens Hover.") {
                Toggle("", isOn: $viewModel.isTripleRightClickEnabled)
                    .labelsHidden()
                    .toggleStyle(.switch)
            }

            SettingsDivider()

            SettingsRow(title: "Command-Shift-X", detail: "Triple right-click always opens the action menu.") {
                Picker("Shortcut action", selection: $viewModel.translateOnShortcut) {
                    Text("Choose an action").tag(false)
                    Text("Translate and replace").tag(true)
                }
                .labelsHidden()
                .frame(width: 235)
            }

            SettingsDivider()

            SettingsRow(title: "Translate into", detail: "Applies to Translate and the shortcut.") {
                TextField("e.g. Dutch", text: $viewModel.translationLanguage)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 235)
            }
            if viewModel.translateOnShortcut {
                Text("With Accessibility enabled, the shortcut sends only the selected text to your provider and replaces it in the original field. Clipboard text always opens the action menu.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 14)
                    .padding(.bottom, 10)
            }
        }
    }

    private var inferenceSection: some View {
        SettingsSection(title: "Inference", systemImage: "cpu") {
            SettingsRow(title: "Provider", detail: "Local providers are detected automatically.") {
                PresetPicker(viewModel: viewModel)
                    .frame(width: 438)
            }

            SettingsDivider()

            SettingsRow(title: "Local Models", detail: viewModel.localDiscoverySummary) {
                Button {
                    Task {
                        await viewModel.refreshLocalModels()
                    }
                } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .disabled(viewModel.isDiscoveringLocalModels)
            }

            SettingsDivider()

            SettingsRow(title: "Base URL") {
                PremiumTextField(
                    prompt: "http://localhost:1234/v1",
                    text: $viewModel.baseURLString
                )
            }

            SettingsDivider()

            SettingsRow(title: "Model") {
                ModelField(viewModel: viewModel)
            }

            SettingsDivider()

            SettingsRow(title: "API Key", detail: viewModel.apiKeyHelperText) {
                if viewModel.currentProviderRequiresAPIKey {
                    HStack(spacing: 8) {
                        Group {
                            if revealAPIKey {
                                PremiumTextField(
                                    prompt: "Paste provider key",
                                    text: $viewModel.apiKey
                                )
                            } else {
                                PremiumSecureField(
                                    prompt: "Paste provider key",
                                    text: $viewModel.apiKey
                                )
                            }
                        }

                        Button {
                            revealAPIKey.toggle()
                        } label: {
                            Image(systemName: revealAPIKey ? "eye.slash" : "eye")
                                .frame(width: 18, height: 18)
                        }
                        .buttonStyle(.borderless)
                        .help(revealAPIKey ? "Hide API key" : "Reveal API key")

                        Button {
                            viewModel.clearCurrentAPIKey()
                        } label: {
                            Image(systemName: "trash")
                                .frame(width: 18, height: 18)
                        }
                        .buttonStyle(.borderless)
                        .help("Clear API key from Keychain")
                    }
                } else {
                    HStack(spacing: 8) {
                        Image(systemName: "lock.shield")
                            .foregroundStyle(.secondary)
                        Text("No API key is stored or sent for \(viewModel.currentProviderTitle).")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            SettingsDivider()

            SettingsRow(title: "Health Check", detail: "Verifies the endpoint, key, model, and streaming support.") {
                HStack(spacing: 10) {
                    ConnectionTestStatusView(state: viewModel.connectionTestState)

                    Button {
                        Task {
                            await viewModel.testConnection()
                        }
                    } label: {
                        Label("Test Connection", systemImage: "bolt.horizontal.circle")
                    }
                    .disabled(viewModel.connectionTestState == .testing)
                }
            }
        }
    }

    private var contextSection: some View {
        SettingsSection(title: "Context", systemImage: "eye") {
            SettingsRow(title: "Screen Context", detail: "Attach active app and focused UI text to each request.") {
                Toggle("", isOn: $viewModel.isScreenContextEnabled)
                    .labelsHidden()
                    .toggleStyle(.switch)
            }

            SettingsDivider()

            SettingsRow(title: "Screenshot Context", detail: "Send a compact screenshot only to vision-capable models.") {
                Toggle("", isOn: $viewModel.isScreenshotContextEnabled)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .disabled(!viewModel.isScreenContextEnabled)
            }

            SettingsDivider()

            SettingsRow(title: "Voice Input", detail: "Push-to-talk transcription in the Hover panel.") {
                Toggle("", isOn: $viewModel.isVoiceInputEnabled)
                    .labelsHidden()
                    .toggleStyle(.switch)
            }
        }
    }

    private var promptSection: some View {
        SettingsSection(title: "Prompt", systemImage: "text.alignleft") {
            VStack(alignment: .leading, spacing: 8) {
                Text("System Prompt")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.primary)

                TextEditor(text: $viewModel.systemPrompt)
                    .font(.system(size: 13))
                    .lineSpacing(3)
                    .scrollContentBackground(.hidden)
                    .padding(10)
                    .frame(minHeight: 136)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color(nsColor: .textBackgroundColor).opacity(0.82))
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(Color(nsColor: .separatorColor).opacity(0.9), lineWidth: 1)
                    }
            }
            .padding(14)
        }
    }

    private var privacySection: some View {
        SettingsSection(title: "Privacy", systemImage: "hand.raised") {
            VStack(alignment: .leading, spacing: 14) {
                PermissionControls()
                Divider()

                PrivacyNoticeRow(
                    systemImage: "checkmark.shield",
                    title: "Hover does not track your work",
                    message: "Hover does not record, sell, or store your prompts, selected text, screen context, screenshots, voice input, model responses, or usage history. This app does not include first-party analytics or a Hover server that receives your requests."
                )

                Divider()

                PrivacyNoticeRow(
                    systemImage: "key",
                    title: "Secrets stay in macOS Keychain",
                    message: "External provider keys are saved in a non-syncing Keychain item that is protected by your local Keychain. Provider URLs, model names, and toggles are stored locally in app settings."
                )

                Divider()

                PrivacyNoticeRow(
                    systemImage: "doc.on.clipboard",
                    title: "Clipboard access is temporary",
                    message: "Hover checks the selection and can briefly use Copy. If no selection is available, you can review or remove clipboard text before choosing an action."
                )

                Divider()

                PrivacyNoticeRow(
                    systemImage: "arrow.up.right.circle",
                    title: "Remote providers are separate services",
                    message: "If you choose OpenAI, Featherless, or another remote OpenAI-compatible endpoint, Hover sends your prompt and any enabled context to that provider. Their privacy policy, account settings, retention rules, and terms control what happens next. Hover cannot control or take responsibility for third-party processing."
                )

                ProviderPolicyLinksView(links: providerPrivacyLinks)

                Divider()

                PrivacyNoticeRow(
                    systemImage: "network",
                    title: "Local Network",
                    message: "Lets Hover detect and connect to local LM Studio or Ollama servers."
                )

                Divider()

                PrivacyNoticeRow(
                    systemImage: "exclamationmark.triangle",
                    title: "Use care with sensitive information",
                    message: "Hover only gathers context when you trigger it, but that context can include selected text, focused UI text, screenshots, or dictated prompts if those features are enabled. Prefer local LM Studio or Ollama for confidential work, disable screenshot context when it is not needed, and review AI answers before relying on them."
                )

                Divider()

                PrivacyNoticeRow(
                    systemImage: "slider.horizontal.3",
                    title: "You stay in control",
                    message: "You can turn off the listener, screen context, screenshot context, voice input, and right-click gesture here. macOS permissions can be revoked any time in System Settings > Privacy & Security."
                )

                Divider()

                HStack(alignment: .center, spacing: 12) {
                    PrivacyNoticeRow(
                        systemImage: "stethoscope",
                        title: "Privacy-safe diagnostics",
                        message: "Copies app version, macOS version, provider type, settings toggles, and permission status. It never includes prompts, responses, screenshots, selected text, or API keys."
                    )

                    Button {
                        viewModel.copyDiagnosticsToClipboard()
                    } label: {
                        Label("Copy", systemImage: "doc.on.doc")
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding(14)
        }
    }

    private var actionsSection: some View {
        SettingsSection(title: "Custom Actions", systemImage: "square.text.square") {
            if customActionStore.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "wand.and.stars")
                        .font(.system(size: 22))
                        .foregroundStyle(.secondary)
                    Text("No custom actions yet.")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.secondary)
                    Text("Create reusable prompts for any task — translate to French, write a commit message, or code review.")
                        .font(.system(size: 11))
                        .foregroundStyle(.tertiary)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .padding(.horizontal, 14)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(customActionStore.actions.enumerated()), id: \.element.id) { index, action in
                        if index > 0 {
                            SettingsDivider()
                        }
                        CustomActionRow(
                            action: action,
                            onEdit: {
                                editingAction = action
                                isCreatingAction = false
                                isShowingActionEditor = true
                            },
                            onDuplicate: {
                                customActionStore.duplicate(action)
                            },
                            onDelete: {
                                customActionStore.delete(action)
                            }
                        )
                    }
                }
            }

            SettingsDivider()

            Button {
                editingAction = nil
                isCreatingAction = true
                isShowingActionEditor = true
            } label: {
                Label("Add Custom Action", systemImage: "plus.circle")
                    .font(.system(size: 13, weight: .medium))
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.plain)
            .foregroundStyle(Color.accentColor)
        }
    }

    private var footer: some View {
        HStack(spacing: 12) {
            if let statusMessage = viewModel.statusMessage {
                HStack(spacing: 7) {
                    Image(systemName: statusMessage == "Settings saved." ? "checkmark.circle.fill" : "info.circle")
                        .foregroundStyle(statusMessage == "Settings saved." ? .green : .secondary)
                    Text(statusMessage)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)

            Button {
                viewModel.restoreDefaults()
                isClosingAfterSave = false
            } label: {
                Label("Restore Defaults", systemImage: "arrow.counterclockwise")
            }
            .disabled(isClosingAfterSave)

            Button {
                guard !isClosingAfterSave else {
                    return
                }

                if viewModel.save() {
                    isClosingAfterSave = true
                    Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 850_000_000)
                        onSave()
                    }
                }
            } label: {
                Label(
                    isClosingAfterSave ? "Settings Saved" : "Save Changes",
                    systemImage: isClosingAfterSave ? "checkmark.circle.fill" : "checkmark"
                )
            }
            .keyboardShortcut(.defaultAction)
            .buttonStyle(.borderedProminent)
            .disabled(isClosingAfterSave)
        }
        .controlSize(.regular)
        .padding(.horizontal, 28)
        .padding(.vertical, 14)
    }
}

struct OnboardingView: View {
    @ObservedObject var viewModel: SettingsViewModel
    let onFinish: () -> Void
    @State private var step = 0

    private let steps = ["Welcome", "Permissions", "Inference", "Ready"]

    var body: some View {
        ZStack {
            VisualEffectView(material: .windowBackground, blendingMode: .behindWindow, state: .active)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                onboardingHeader

                Divider()
                    .opacity(0.55)

                content
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(28)

                Divider()
                    .opacity(0.55)

                footer
            }
        }
        .frame(width: 720, height: 560)
    }

    private var onboardingHeader: some View {
        HStack(spacing: 12) {
            Image(nsImage: .hoverLogo)
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .shadow(color: Color.accentColor.opacity(0.16), radius: 10, y: 3)
                .frame(width: 42, height: 42)

            VStack(alignment: .leading, spacing: 3) {
                Text("Set Up Hover")
                    .font(.system(size: 20, weight: .semibold))
                Text("AI anywhere on your Mac, without accounts or cloud lock-in.")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)

            HStack(spacing: 6) {
                ForEach(steps.indices, id: \.self) { index in
                    Capsule()
                        .fill(index <= step ? Color.accentColor : Color(nsColor: .separatorColor))
                        .frame(width: index == step ? 22 : 8, height: 8)
                        .animation(.easeOut(duration: 0.16), value: step)
                }
            }
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 20)
    }

    @ViewBuilder
    private var content: some View {
        switch step {
        case 0:
            VStack(alignment: .leading, spacing: 16) {
                Text("Hover lives next to your cursor.")
                    .font(.system(size: 24, weight: .semibold))

                Text("Select text anywhere, press Command-Shift-X or triple right-click, choose an action, and put the result back into the app you were using.")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
                    .lineSpacing(4)
                    .frame(maxWidth: 540, alignment: .leading)

                OnboardingFeatureGrid(items: [
                    ("Local-first", "Use LM Studio or Ollama when privacy matters.", "desktopcomputer"),
                    ("Bring your own key", "OpenAI, Featherless, and compatible APIs are supported.", "key"),
                    ("No Hover cloud", "Hover does not run a backend for your prompts.", "lock.shield"),
                    ("Fast actions", "Explain, rewrite, summarize, translate, reply, and more.", "bolt")
                ])
            }
        case 1:
            VStack(alignment: .leading, spacing: 9) {
                Text("Choose which features to enable")
                    .font(.system(size: 19, weight: .semibold))
                Text("All permissions are optional. Voice input needs both Microphone and Speech Recognition.")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)

                PermissionControls()
            }
        case 2:
            SettingsSection(title: "Choose Inference", systemImage: "cpu") {
                SettingsRow(title: "Provider", detail: "Local providers are detected automatically.") {
                    PresetPicker(viewModel: viewModel)
                        .frame(width: 438)
                }

                SettingsDivider()

                SettingsRow(title: "Base URL") {
                    PremiumTextField(
                        prompt: "http://localhost:1234/v1",
                        text: $viewModel.baseURLString
                    )
                }

                SettingsDivider()

                SettingsRow(title: "Model") {
                    ModelField(viewModel: viewModel)
                }

                SettingsDivider()

                SettingsRow(title: "API Key", detail: viewModel.apiKeyHelperText) {
                    if viewModel.currentProviderRequiresAPIKey {
                        PremiumSecureField(prompt: "Paste provider key", text: $viewModel.apiKey)
                    } else {
                        Text("No API key needed for \(viewModel.currentProviderTitle).")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                }

                SettingsDivider()

                SettingsRow(title: "Test") {
                    HStack(spacing: 10) {
                        ConnectionTestStatusView(state: viewModel.connectionTestState)
                        Button {
                            Task {
                                await viewModel.testConnection()
                            }
                        } label: {
                            Label("Test Connection", systemImage: "bolt.horizontal.circle")
                        }
                        .disabled(viewModel.connectionTestState == .testing)
                    }
                }
            }
        default:
            VStack(alignment: .leading, spacing: 16) {
                Text("You are ready to use Hover.")
                    .font(.system(size: 24, weight: .semibold))

                VStack(alignment: .leading, spacing: 12) {
                    OnboardingChecklistItem(text: "Select text in any app, then press Command-Shift-X.")
                    OnboardingChecklistItem(text: "Choose Explain, Rewrite, Summarize, Reply, Translate, Fix grammar, or Ask.")
                    OnboardingChecklistItem(text: "Use Copy, Replace Selection, or Paste to Active App to finish the workflow.")
                    OnboardingChecklistItem(text: "Open Settings anytime from the menu bar to change provider, privacy, or trigger options.")
                }
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 12) {
            Button {
                onFinish()
            } label: {
                Text("Skip Setup")
            }

            Spacer(minLength: 0)

            Button {
                step = max(0, step - 1)
            } label: {
                Label("Back", systemImage: "chevron.left")
            }
            .disabled(step == 0)

            Button {
                if step >= steps.count - 1 {
                    viewModel.save()
                    onFinish()
                } else {
                    step += 1
                }
            } label: {
                Label(step >= steps.count - 1 ? "Finish Setup" : "Continue", systemImage: step >= steps.count - 1 ? "checkmark" : "chevron.right")
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 14)
    }
}

private struct ProviderPrivacyLink: Identifiable {
    let title: String
    let detail: String
    let urlString: String

    var id: String {
        title
    }

    var url: URL? {
        URL(string: urlString)
    }
}

private struct ConnectionTestStatusView: View {
    let state: ConnectionTestState

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: systemImage)
                .foregroundStyle(color)

            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(color)
                .lineLimit(2)
                .multilineTextAlignment(.trailing)
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
    }

    private var label: String {
        switch state {
        case .idle:
            "Not tested"
        case .testing:
            "Testing..."
        case .success(let message):
            message
        case .failed(let message):
            message
        }
    }

    private var systemImage: String {
        switch state {
        case .idle:
            "circle"
        case .testing:
            "clock"
        case .success:
            "checkmark.circle.fill"
        case .failed:
            "exclamationmark.triangle.fill"
        }
    }

    private var color: Color {
        switch state {
        case .idle:
            .secondary
        case .testing:
            .accentColor
        case .success:
            .green
        case .failed:
            .orange
        }
    }
}

private struct OnboardingFeatureGrid: View {
    let items: [(title: String, detail: String, systemImage: String)]
    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 12) {
            ForEach(items, id: \.title) { item in
                VStack(alignment: .leading, spacing: 8) {
                    Image(systemName: item.systemImage)
                        .font(.system(size: 17, weight: .semibold))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(Color.accentColor)

                    Text(item.title)
                        .font(.system(size: 13, weight: .semibold))

                    Text(item.detail)
                        .font(.system(size: 12))
                        .lineSpacing(2)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color(nsColor: .controlBackgroundColor).opacity(0.72))
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Color(nsColor: .separatorColor).opacity(0.65), lineWidth: 1)
                }
            }
        }
        .frame(maxWidth: 600)
    }
}

private struct PermissionControls: View {
    @State private var granted = PrivacyPane.grantedPermissions()
    @State private var message: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            row(.accessibility, "keyboard", "Read selected text and paste results into other apps.")
            row(.screenRecording, "rectangle.on.rectangle", "Include screenshots when you ask a vision model.")
            row(.microphone, "mic", "Capture audio while you use push-to-talk.")
            row(.speechRecognition, "waveform", "Turn your spoken question into text.")
            if let message {
                Text(message)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
            } else if !granted.contains(.accessibility) {
                Text("Already enabled? Quit and reopen Hover to check access for this copy.")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            refresh()
        }
        .task {
            // Update while System Settings is beside Hover. SwiftUI cancels
            // this task when the permissions view disappears.
            while !Task.isCancelled {
                refresh()
                try? await Task.sleep(for: .seconds(2))
            }
        }
    }

    private func refresh() {
        let current = PrivacyPane.grantedPermissions()
        if current != granted {
            granted = current
            message = nil
        }
    }

    private func row(_ pane: PrivacyPane, _ icon: String, _ detail: String) -> some View {
        PermissionSetupRow(title: pane.title, detail: detail, systemImage: icon,
                           isGranted: granted.contains(pane)) {
            Task { @MainActor in
                await pane.requestIfNeeded()
                refresh()
                message = pane.open() ? nil : "Open System Settings → Privacy & Security → \(pane.title)."
            }
        }
    }
}

private struct PermissionSetupRow: View {
    let title: String
    let detail: String
    let systemImage: String
    let isGranted: Bool
    let action: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 15, weight: .semibold))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.accentColor)
                .frame(width: 28, height: 28)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                Text(detail)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)

            if isGranted {
                Button(action: action) {
                    Label("Granted", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .font(.system(size: 12, weight: .semibold))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(title) granted")
                .help("Manage \(title) in System Settings")
            } else {
                Button("Open", action: action)
                    .buttonStyle(.bordered)
                    .accessibilityLabel("Open \(title) settings")
            }
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(Color(nsColor: .controlBackgroundColor).opacity(0.72))
        )
        .overlay {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(Color(nsColor: .separatorColor).opacity(0.65), lineWidth: 1)
        }
    }
}

private struct OnboardingChecklistItem: View {
    let text: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 9) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
            Text(text)
                .font(.system(size: 14))
                .lineSpacing(3)
        }
    }
}

private struct SettingsTabPage<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                content
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct SettingsSection<Content: View>: View {
    let title: String
    let systemImage: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Label(title, systemImage: systemImage)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)
                .labelStyle(.titleAndIcon)

            VStack(spacing: 0) {
                content
            }
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor).opacity(0.72))
            )
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Color(nsColor: .separatorColor).opacity(0.72), lineWidth: 1)
            }
        }
    }
}

private struct PrivacyNoticeRow: View {
    let systemImage: String
    let title: String
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 15, weight: .semibold))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.accentColor)
                .frame(width: 22, height: 22)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.primary)

                Text(message)
                    .font(.system(size: 12))
                    .lineSpacing(2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct ProviderPolicyLinksView: View {
    let links: [ProviderPrivacyLink]
    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("Provider policy links")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.secondary)

            LazyVGrid(columns: columns, alignment: .leading, spacing: 8) {
                ForEach(links) { policy in
                    if let url = policy.url {
                        Link(destination: url) {
                            HStack(spacing: 8) {
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(Color.accentColor)

                                VStack(alignment: .leading, spacing: 1) {
                                    Text(policy.title)
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)

                                    Text(policy.detail)
                                        .font(.system(size: 10))
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }

                                Spacer(minLength: 0)
                            }
                            .padding(.vertical, 6)
                            .padding(.horizontal, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(Color(nsColor: .textBackgroundColor).opacity(0.55))
                            )
                            .overlay {
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .strokeBorder(Color(nsColor: .separatorColor).opacity(0.65), lineWidth: 1)
                            }
                        }
                        .buttonStyle(.plain)
                        .help(policy.urlString)
                    }
                }
            }
        }
    }
}

private struct SettingsRow<Content: View>: View {
    let title: String
    let detail: String?
    @ViewBuilder let content: Content

    init(
        title: String,
        detail: String? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.detail = detail
        self.content = content()
    }

    var body: some View {
        HStack(alignment: .center, spacing: 18) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.primary)

                if let detail {
                    Text(detail)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(width: 174, alignment: .leading)

            content
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .frame(minHeight: 52)
    }
}

private struct SettingsDivider: View {
    var body: some View {
        Divider()
            .padding(.leading, 188)
    }
}

private struct PremiumTextField: View {
    let prompt: String
    @Binding var text: String

    var body: some View {
        TextField(prompt, text: $text)
            .textFieldStyle(.plain)
            .font(.system(size: 13))
            .padding(.horizontal, 10)
            .frame(height: 30)
            .background(fieldBackground)
            .overlay(fieldStroke)
    }

    private var fieldBackground: some View {
        RoundedRectangle(cornerRadius: 6, style: .continuous)
            .fill(Color(nsColor: .textBackgroundColor).opacity(0.86))
    }

    private var fieldStroke: some View {
        RoundedRectangle(cornerRadius: 6, style: .continuous)
            .strokeBorder(Color(nsColor: .separatorColor).opacity(0.85), lineWidth: 1)
    }
}

private struct PremiumSecureField: View {
    let prompt: String
    @Binding var text: String

    var body: some View {
        SecureField(prompt, text: $text)
            .textFieldStyle(.plain)
            .font(.system(size: 13))
            .padding(.horizontal, 10)
            .frame(height: 30)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Color(nsColor: .textBackgroundColor).opacity(0.86))
            )
            .overlay {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(Color(nsColor: .separatorColor).opacity(0.85), lineWidth: 1)
            }
    }
}

private struct PresetPicker: View {
    @ObservedObject var viewModel: SettingsViewModel

    var body: some View {
        HStack(spacing: 6) {
            ForEach(EndpointPreset.allCases) { preset in
                Button {
                    viewModel.applyPreset(preset)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: preset.systemImage)
                            .font(.system(size: 11, weight: .semibold))
                        Text(preset.title)
                            .font(.system(size: 12, weight: .semibold))
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .padding(.horizontal, 8)
                    .background(background(for: preset))
                    .overlay(stroke(for: preset))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func background(for preset: EndpointPreset) -> some View {
        RoundedRectangle(cornerRadius: 7, style: .continuous)
            .fill(viewModel.isCurrentPreset(preset) ? Color.accentColor.opacity(0.18) : Color.clear)
    }

    private func stroke(for preset: EndpointPreset) -> some View {
        RoundedRectangle(cornerRadius: 7, style: .continuous)
            .strokeBorder(
                viewModel.isCurrentPreset(preset)
                    ? Color.accentColor.opacity(0.45)
                    : Color(nsColor: .separatorColor).opacity(0.8),
                lineWidth: 1
            )
    }
}

private struct ModelField: View {
    @ObservedObject var viewModel: SettingsViewModel

    var body: some View {
        let options = viewModel.selectedProviderModelOptions

        if options.isEmpty {
            PremiumTextField(
                prompt: viewModel.selectedPreset.modelName,
                text: $viewModel.modelName
            )
        } else {
            Picker("", selection: $viewModel.modelName) {
                ForEach(options, id: \.self) { model in
                    Text(model)
                        .tag(model)
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }
}

private struct StatusPill: View {
    let title: String
    let systemImage: String
    let color: Color

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: systemImage)
                .font(.system(size: 11, weight: .semibold))
            Text(title)
                .font(.system(size: 12, weight: .semibold))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(color.opacity(0.12))
        )
    }
}

private struct CustomActionRow: View {
    let action: CustomAction
    let onEdit: () -> Void
    let onDuplicate: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: action.icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.accentColor)
                .frame(width: 22, height: 22)

            VStack(alignment: .leading, spacing: 2) {
                Text(action.name)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Text(action.prompt)
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
                    .lineLimit(2)
            }

            Spacer(minLength: 0)

            HStack(spacing: 4) {
                Button { onEdit() } label: {
                    Image(systemName: "pencil")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(width: 24, height: 24)
                }
                .buttonStyle(.plain)
                .help("Edit action")

                Button { onDuplicate() } label: {
                    Image(systemName: "plus.square.on.square")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(width: 24, height: 24)
                }
                .buttonStyle(.plain)
                .help("Duplicate action")

                Button { onDelete() } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.red)
                        .frame(width: 24, height: 24)
                }
                .buttonStyle(.plain)
                .help("Delete action")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(minHeight: 52)
    }
}

private struct ActionEditorSheet: View {
    let action: CustomAction?
    let isCreating: Bool
    let onSave: (CustomAction) -> Void
    let onCancel: () -> Void

    @State private var name: String
    @State private var prompt: String
    @State private var selectedIcon: String

    private let columns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]

    init(
        action: CustomAction?,
        isCreating: Bool,
        onSave: @escaping (CustomAction) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.action = action
        self.isCreating = isCreating
        self.onSave = onSave
        self.onCancel = onCancel
        _name = State(initialValue: action?.name ?? "")
        _prompt = State(initialValue: action?.prompt ?? "")
        _selectedIcon = State(initialValue: action?.icon ?? "sparkles")
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                Image(systemName: selectedIcon)
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 36, height: 36)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color.accentColor.opacity(0.10))
                    )

                VStack(alignment: .leading, spacing: 3) {
                    Text(isCreating ? "New Custom Action" : "Edit Action")
                        .font(.system(size: 17, weight: .semibold))
                    Text("Define a reusable prompt for Hover to use with selected text.")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 18)

            Divider()
                .opacity(0.55)

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Name")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.secondary)
                        PremiumTextField(prompt: "e.g. Translate to French", text: $name)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Prompt")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.secondary)
                        TextEditor(text: $prompt)
                            .font(.system(size: 13))
                            .lineSpacing(3)
                            .scrollContentBackground(.hidden)
                            .padding(10)
                            .frame(minHeight: 100)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(Color(nsColor: .textBackgroundColor).opacity(0.82))
                            )
                            .overlay {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .strokeBorder(Color(nsColor: .separatorColor).opacity(0.9), lineWidth: 1)
                            }
                        Text("Hover sends this instruction together with the selected text.")
                            .font(.system(size: 10))
                            .foregroundStyle(.tertiary)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Icon")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.secondary)

                        LazyVGrid(columns: columns, spacing: 8) {
                            ForEach(CustomAction.availableIcons, id: \.symbol) { icon in
                                Button {
                                    selectedIcon = icon.symbol
                                } label: {
                                    Image(systemName: icon.symbol)
                                        .font(.system(size: 16, weight: .medium))
                                        .frame(width: 36, height: 36)
                                        .background(
                                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                .fill(selectedIcon == icon.symbol
                                                    ? Color.accentColor.opacity(0.18)
                                                    : Color.clear)
                                        )
                                        .overlay {
                                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                .strokeBorder(selectedIcon == icon.symbol
                                                    ? Color.accentColor.opacity(0.45)
                                                    : Color(nsColor: .separatorColor).opacity(0.55),
                                                    lineWidth: 1)
                                        }
                                }
                                .buttonStyle(.plain)
                                .help(icon.name)
                            }
                        }
                    }
                }
                .padding(24)
            }

            Divider()
                .opacity(0.55)

            HStack(spacing: 12) {
                Spacer(minLength: 0)

                Button("Cancel", action: onCancel)
                    .keyboardShortcut(.cancelAction)

                Button {
                    let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
                    let trimmedPrompt = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmedName.isEmpty, !trimmedPrompt.isEmpty else {
                        return
                    }

                    let saved = CustomAction(
                        id: action?.id ?? UUID(),
                        name: trimmedName,
                        prompt: trimmedPrompt,
                        icon: selectedIcon
                    )
                    onSave(saved)
                } label: {
                    Label("Save Action", systemImage: "checkmark")
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    || prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
        }
        .frame(width: 500, height: 520)
        .background(
            VisualEffectView(material: .windowBackground, blendingMode: .behindWindow, state: .active)
                .ignoresSafeArea()
        )
    }
}
