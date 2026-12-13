//
//  HoverApp.swift
//  Hover
//
//  Created by Hover Contributors on 2026-05-26.
//  Defines the background application lifecycle and owns the menu bar commands.
//

import AppKit
import SwiftUI

@main
struct HoverApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra("Hover", systemImage: "cursorarrow.rays") {
            HoverMenuView(
                viewModel: appDelegate.environment.settingsViewModel,
                updateController: appDelegate.environment.updateController,
                openSettings: {
                    Task { @MainActor in
                        await Task.yield()
                        appDelegate.environment.showSettings()
                    }
                },
                openPrompt: {
                    Task { @MainActor in
                        await Task.yield()
                        appDelegate.environment.showMainWindow()
                    }
                },
                askWithClipboard: {
                    let text = GlobalTriggerManager.clipboardText() ?? ""
                    Task { @MainActor in
                        await Task.yield()
                        appDelegate.environment.presentImportedText(text, clipboard: true)
                    }
                },
                openOnboarding: {
                    appDelegate.environment.presentOnboardingFromMenu()
                }
            )
        }
        .menuBarExtraStyle(.menu)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let environment = AppEnvironment()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        NSApp.servicesProvider = self
        environment.start()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        environment.showMainWindow()
        return false
    }

    @objc(askHover:userData:error:)
    func askHover(_ pasteboard: NSPasteboard, userData: String?,
                  error: AutoreleasingUnsafeMutablePointer<NSString?>) {
        guard let text = pasteboard.string(forType: .string) else {
            error.pointee = "Select plain text to use Ask Hover."
            return
        }
        environment.presentImportedText(text)
    }

    func applicationWillTerminate(_ notification: Notification) {
        environment.stop()
    }
}

private struct HoverMenuView: View {
    @ObservedObject var viewModel: SettingsViewModel
    @ObservedObject var updateController: UpdateController
    let openSettings: () -> Void
    let openPrompt: () -> Void
    let askWithClipboard: () -> Void
    let openOnboarding: () -> Void

    var body: some View {
        Button(action: openPrompt) {
            Label("Open Hover", systemImage: "text.bubble")
        }

        Button(action: askWithClipboard) {
            Label("Ask with Clipboard", systemImage: "doc.on.clipboard")
        }

        Button {
            viewModel.isGlobalListenerEnabled.toggle()
        } label: {
            Label(listenerTitle, systemImage: viewModel.isGlobalListenerEnabled ? "pause.circle" : "play.circle")
        }

        Divider()

        Button {
            openOnboarding()
        } label: {
            Label("Setup Guide...", systemImage: "wand.and.stars")
        }

        Button(action: openSettings) {
            Label("Settings...", systemImage: "gearshape")
        }
        .keyboardShortcut(",", modifiers: [.command])

        Divider()

        Button {
            updateController.checkForUpdates()
        } label: {
            Label("Check for Updates...", systemImage: "arrow.down.circle")
        }
        .disabled(updateController.isChecking)

        Divider()

        Button {
            NSApp.terminate(nil)
        } label: {
            Label("Quit Hover", systemImage: "power")
        }
        .keyboardShortcut("q", modifiers: [.command])
    }

    private var listenerTitle: String {
        viewModel.isGlobalListenerEnabled
            ? "Disable Global Listener"
            : "Enable Global Listener"
    }
}
