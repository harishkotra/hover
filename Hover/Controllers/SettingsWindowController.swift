import AppKit
import SwiftUI

// Both the menu and the standalone NSPanel need the same settings window.
// The panel's NSHostingView lives outside SwiftUI's scene hierarchy.
@MainActor
final class SettingsWindowController: NSObject, NSWindowDelegate {
    private var window: NSWindow?

    func windowWillClose(_ notification: Notification) {
        window = nil
    }

    func show(viewModel: SettingsViewModel, actions: CustomActionStore) {
        let target: NSWindow
        if let window {
            target = window
        } else {
            target = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 700, height: 700),
                styleMask: [.titled, .closable, .miniaturizable],
                backing: .buffered,
                defer: false
            )
            target.title = "Hover Settings"
            target.isReleasedWhenClosed = false
            target.delegate = self
            target.collectionBehavior.insert(.fullScreenAuxiliary)
            target.contentView = NSHostingView(rootView: SettingsView(
                viewModel: viewModel,
                customActionStore: actions,
                onSave: { [weak target] in target?.close() }
            ))
            target.center()
            window = target
        }
        NSApp.activate(ignoringOtherApps: true)
        if target.isMiniaturized { target.deminiaturize(nil) }
        target.makeKeyAndOrderFront(nil)
        target.orderFrontRegardless()
    }
}
