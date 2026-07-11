//
//  AppEnvironment.swift
//  Hover
//
//  Created by Hover Contributors on 2026-05-26.
//  Wires together shared services for the menu bar app without leaking dependencies into views.
//

import AppKit
import Foundation
import SwiftUI

@MainActor
final class AppEnvironment {
    let settingsViewModel: SettingsViewModel
    let updateController: UpdateController
    let customActionStore: CustomActionStore

    private let llmClient: LLMClient
    private let screenContextService: ScreenContextService
    private let globalTriggerManager: GlobalTriggerManager
    private let floatingPanelController: FloatingPanelController
    private var onboardingWindow: NSWindow?

    init() {
        let keychainStore = KeychainStore()
        let settingsViewModel = SettingsViewModel(keychainStore: keychainStore)
        let customActionStore = CustomActionStore()
        let llmClient = LLMClient()
        let screenContextService = ScreenContextService()
        let updateController = UpdateController()
        let floatingPanelController = FloatingPanelController(
            llmClient: llmClient,
            screenContextService: screenContextService,
            settingsProvider: settingsViewModel,
            customActionStore: customActionStore
        )
        let globalTriggerManager = GlobalTriggerManager()

        self.settingsViewModel = settingsViewModel
        self.customActionStore = customActionStore
        self.updateController = updateController
        self.llmClient = llmClient
        self.screenContextService = screenContextService
        self.floatingPanelController = floatingPanelController
        self.globalTriggerManager = globalTriggerManager

        self.globalTriggerManager.onSelectionCaptured = { [weak self] context in
            guard self != nil else { return }

            if settingsViewModel.isExpressModeEnabled,
               !context.isOptionHeld,
               settingsViewModel.lastActionId != nil {
                floatingPanelController.processExpressMode(
                    context: context,
                    settings: settingsViewModel,
                    store: customActionStore,
                    llm: llmClient,
                    screen: screenContextService
                )
            } else {
                floatingPanelController.present(context: context)
            }
        }

        self.globalTriggerManager.onCaptureFailed = { [weak floatingPanelController] message, point in
            floatingPanelController?.present(errorMessage: message, at: point)
        }

        self.globalTriggerManager.onRecallRequested = { [weak floatingPanelController] in
            floatingPanelController?.presentLastResponse(mouseLocation: NSEvent.mouseLocation)
        }

        self.settingsViewModel.onListenerPreferenceChanged = { [weak self] isEnabled in
            self?.globalTriggerManager.setEnabled(isEnabled)
        }

        self.settingsViewModel.onTripleRightClickPreferenceChanged = { [weak self] isEnabled in
            self?.globalTriggerManager.setTripleRightClickEnabled(isEnabled)
        }
    }

    func start() {
        globalTriggerManager.setTripleRightClickEnabled(settingsViewModel.isTripleRightClickEnabled)
        globalTriggerManager.setEnabled(settingsViewModel.isGlobalListenerEnabled)

        // Proactively request Accessibility and CGEvent posting permissions at startup.
        // With ad-hoc signing, each build has a unique identity and macOS may not recognize
        // an authorization granted to a previous build. Prompting early avoids the broken
        // UX of the permission system dialog stealing focus mid-trigger and swallowing
        // the Cmd+C keystroke.
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 600_000_000)
            GlobalTriggerManager.requestPermissionsIfNeeded()
        }

        if !settingsViewModel.isOnboardingCompleted {
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 350_000_000)
                presentOnboarding()
            }
        }
    }

    func stop() {
        globalTriggerManager.setEnabled(false)
    }

    func presentOnboardingFromMenu() {
        // MenuBarExtra actions run while AppKit is still tearing down the menu.
        // Opening an accessory app window in that tracking cycle can briefly flash
        // and then lose ordering, so defer to the next foreground-safe moment.
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 120_000_000)
            presentOnboarding()
        }
    }

    func presentOnboarding() {
        // Keep onboarding as a separate AppKit window rather than another Settings tab so
        // first-run users see permissions and provider setup before entering the full app.
        if let onboardingWindow {
            bringOnboardingWindowForward(onboardingWindow)
            return
        }

        let contentView = OnboardingView(
            viewModel: settingsViewModel,
            onFinish: { [weak self] in
                self?.settingsViewModel.completeOnboarding()
                self?.onboardingWindow?.close()
                self?.onboardingWindow = nil
            }
        )

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 720, height: 560),
            styleMask: [.titled, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Welcome to Hover"
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: contentView)
        window.center()

        onboardingWindow = window
        bringOnboardingWindowForward(window)
    }

    private func bringOnboardingWindowForward(_ window: NSWindow) {
        NSApp.activate(ignoringOtherApps: true)
        window.collectionBehavior.insert(.fullScreenAuxiliary)
        window.level = .floating
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
    }
}
