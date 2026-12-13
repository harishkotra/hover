//
//  GlobalTriggerManager.swift
//  Hover
//
//  Created by Hover Contributors on 2026-05-26.
//  Registers the global shortcut, copies the active text selection, and reports cursor coordinates.
//

import AppKit
import ApplicationServices
import Carbon
import Foundation

struct SelectionContext {
    let selectedText: String?
    let mouseLocation: CGPoint
    let capturedAt: Date
    let sourceApplicationProcessIdentifier: pid_t?
    var isClipboard = false
    var replacement: ReplacementTarget?
}

struct ReplacementTarget {
    let pid: pid_t
    let focus: ScreenContextService.Focus
    let original: String

    @MainActor
    func stillSelected() async -> Bool {
        guard GlobalTriggerManager.isFrontmost(pid),
              let current = ScreenContextService.focus(in: pid), focus.matches(current) else { return false }
        if let text = current.text, !text.isEmpty { return text == original }
        guard await GlobalTriggerManager.copySelection(from: pid) == original,
              let after = ScreenContextService.focus(in: pid) else { return false }
        return focus.matches(after)
    }
}

@MainActor
final class GlobalTriggerManager {
    var wantsReplacement: () -> Bool = { false }
    var onSelectionCaptured: ((SelectionContext) -> Void)?
    var onCaptureFailed: ((String, CGPoint) -> Void)?

    private static let maxSelectionCharacters = 24_000
    private static let hotKeySignature = OSType(fourCharacterCode("PAIX"))
    private static let tripleRightClickInterval: TimeInterval = 0.72
    private static let tripleRightClickMovementTolerance: CGFloat = 18

    private var eventHandlerRef: EventHandlerRef?
    private var hotKeyRef: EventHotKeyRef?
    private var rightClickMonitor: Any?
    private var isEnabled = false
    private var isTripleRightClickEnabled = false
    private var isCaptureInFlight = false
    private var rightClickCount = 0
    private var lastRightClickDate = Date.distantPast
    private var firstRightClickLocation = CGPoint.zero

    deinit {
        if let rightClickMonitor {
            NSEvent.removeMonitor(rightClickMonitor)
        }

        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
        }

        if let eventHandlerRef {
            RemoveEventHandler(eventHandlerRef)
        }
    }

    func setEnabled(_ enabled: Bool) {
        guard enabled != isEnabled else {
            return
        }

        isEnabled = enabled
        enabled ? registerHotKey() : unregisterHotKey()
        updateRightClickMonitor()
    }

    func setTripleRightClickEnabled(_ enabled: Bool) {
        guard enabled != isTripleRightClickEnabled else {
            return
        }

        isTripleRightClickEnabled = enabled
        resetRightClickGesture()
        updateRightClickMonitor()
    }

    static func requestAccessibilityTrustIfNeeded() {
        if !AXIsProcessTrusted() {
            let promptKey = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
            _ = AXIsProcessTrustedWithOptions([promptKey: true] as CFDictionary)
        } else if !CGPreflightPostEventAccess() {
            _ = CGRequestPostEventAccess()
        }
    }

    private func registerHotKey() {
        guard eventHandlerRef == nil, hotKeyRef == nil else {
            return
        }

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        let handlerStatus = InstallEventHandler(
            GetApplicationEventTarget(),
            Self.hotKeyEventHandler,
            1,
            &eventType,
            UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque()),
            &eventHandlerRef
        )

        guard handlerStatus == noErr else {
            onCaptureFailed?("Hover could not install the global shortcut handler.", NSEvent.mouseLocation)
            eventHandlerRef = nil
            return
        }

        let hotKeyID = EventHotKeyID(signature: Self.hotKeySignature, id: 1)
        let hotKeyStatus = RegisterEventHotKey(
            UInt32(kVK_ANSI_X),
            UInt32(cmdKey | shiftKey),
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )

        guard hotKeyStatus == noErr else {
            onCaptureFailed?("Hover could not register Command-Shift-X. Another app may already own it.", NSEvent.mouseLocation)
            unregisterHotKey()
            return
        }
    }

    private func unregisterHotKey() {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }

        if let eventHandlerRef {
            RemoveEventHandler(eventHandlerRef)
            self.eventHandlerRef = nil
        }
    }

    private func updateRightClickMonitor() {
        let shouldMonitor = isEnabled && isTripleRightClickEnabled

        if shouldMonitor, rightClickMonitor == nil {
            rightClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.rightMouseDown]) { [weak self] event in
                Task { @MainActor in
                    self?.handleRightMouseDown(event)
                }
            }
        } else if !shouldMonitor, let rightClickMonitor {
            NSEvent.removeMonitor(rightClickMonitor)
            self.rightClickMonitor = nil
        }
    }

    private func handleRightMouseDown(_ event: NSEvent) {
        guard isEnabled, isTripleRightClickEnabled, !isCaptureInFlight else {
            return
        }

        let now = Date()
        let location = NSEvent.mouseLocation
        let isContinuation = now.timeIntervalSince(lastRightClickDate) <= Self.tripleRightClickInterval
            && distance(from: firstRightClickLocation, to: location) <= Self.tripleRightClickMovementTolerance

        if isContinuation {
            rightClickCount += 1
        } else {
            rightClickCount = 1
            firstRightClickLocation = location
        }

        lastRightClickDate = now

        guard rightClickCount >= 3 else {
            return
        }

        resetRightClickGesture()
        handleTriggerPressed(mouseLocation: location, dismissContextMenuBeforeCopy: true)
    }

    private func handleHotKeyPressed() {
        handleTriggerPressed(mouseLocation: NSEvent.mouseLocation, dismissContextMenuBeforeCopy: false)
    }

    private func handleTriggerPressed(mouseLocation: CGPoint, dismissContextMenuBeforeCopy: Bool) {
        guard isEnabled, !isCaptureInFlight else {
            return
        }

        isCaptureInFlight = true
        let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier
        Task { @MainActor in
            defer { isCaptureInFlight = false }
            var context = SelectionContext(selectedText: nil, mouseLocation: mouseLocation,
                                           capturedAt: Date(), sourceApplicationProcessIdentifier: nil)
            if let pid, pid != ProcessInfo.processInfo.processIdentifier {
                context = await Self.capture(
                    from: pid, at: mouseLocation, dismissMenu: dismissContextMenuBeforeCopy,
                    wantsReplacement: !dismissContextMenuBeforeCopy && wantsReplacement()
                )
                guard Self.isFrontmost(pid) else { return }
            }
            guard isEnabled else { return }
            onSelectionCaptured?(context)
        }
    }

    static func isFrontmost(_ pid: pid_t) -> Bool {
        !Task.isCancelled && NSWorkspace.shared.frontmostApplication?.processIdentifier == pid
    }

    static func input(selection: String?, clipboard: () -> String?) -> (text: String?, isClipboard: Bool) {
        let text = sanitize(selection ?? "")
        if !text.isEmpty { return (text, false) }
        let fallback = sanitize(clipboard() ?? "")
        return fallback.isEmpty ? (nil, false) : (fallback, true)
    }

    static func clipboardText() -> String? {
        let board = NSPasteboard.general
        let privateTypes = ["org.nspasteboard.ConcealedType", "org.nspasteboard.TransientType"]
        guard !privateTypes.contains(where: { board.types?.contains(.init($0)) == true }) else { return nil }
        return board.string(forType: .string)
    }

    static func capture(from pid: pid_t, at point: CGPoint, dismissMenu: Bool, wantsReplacement: Bool) async -> SelectionContext {
        let empty = SelectionContext(selectedText: nil, mouseLocation: point, capturedAt: Date(),
                                     sourceApplicationProcessIdentifier: nil)
        if dismissMenu && CGPreflightPostEventAccess() {
            try? await Task.sleep(for: .milliseconds(60))
            guard isFrontmost(pid) else { return empty }
            postEscapeKeystroke()
            try? await Task.sleep(for: .milliseconds(100))
        }
        guard isFrontmost(pid) else { return empty }
        var focus = ScreenContextService.focus(in: pid)
        guard focus?.secure != true else { return empty }
        var activatingBrowser = false
        if focus?.text?.isEmpty != false, AXIsProcessTrusted() {
            activatingBrowser = ScreenContextService.enableBrowserAccessibility(in: pid)
            try? await Task.sleep(for: .milliseconds(120))
            guard isFrontmost(pid) else { return empty }
            focus = ScreenContextService.focus(in: pid)
            guard focus?.secure != true else { return empty }
        }
        var selection = focus?.text
        if selection?.isEmpty != false {
            selection = await copySelection(from: pid)
            guard isFrontmost(pid) else { return empty }
            focus = ScreenContextService.focus(in: pid) ?? focus
            guard focus?.secure != true else { return empty }
        }
        // Chrome can delay creating its accessibility tree on first use. A copy
        // alone is enough for the chooser, but never identifies a field for replacement.
        if wantsReplacement, activatingBrowser, let selection, !selection.isEmpty {
            for _ in 0..<24 where focus?.editable != true {
                try? await Task.sleep(for: .milliseconds(100))
                guard isFrontmost(pid) else { return empty }
                focus = ScreenContextService.focus(in: pid)
                guard focus?.secure != true else { return empty }
            }
        }
        let input = input(selection: selection, clipboard: clipboardText)
        var result = SelectionContext(selectedText: input.text, mouseLocation: point, capturedAt: Date(),
                                      sourceApplicationProcessIdentifier: pid, isClipboard: input.isClipboard)
        if wantsReplacement, !dismissMenu, !input.isClipboard, let selection, input.text != nil,
           let focus, focus.editable, focus.range?.length != 0, selection.count <= maxSelectionCharacters,
           (focus.text?.isEmpty != false || focus.text == selection), CGPreflightPostEventAccess() {
            result.replacement = ReplacementTarget(pid: pid, focus: focus, original: selection)
        }
        return result
    }

    static func waitForKeyRelease() async -> Bool {
        for _ in 0..<60 {
            let flags = CGEventSource.flagsState(.combinedSessionState)
            if flags.intersection([.maskShift, .maskCommand, .maskAlternate, .maskControl]).isEmpty {
                return !Task.isCancelled
            }
            do { try await Task.sleep(for: .milliseconds(20)) } catch { return false }
        }
        return false
    }

    static func copySelection(from pid: pid_t) async -> String? {
        guard CGPreflightPostEventAccess(), await waitForKeyRelease(), isFrontmost(pid) else { return nil }
        let board = NSPasteboard.general
        let snapshot = PasteboardSnapshot(pasteboard: board)
        let before = board.changeCount
        guard isFrontmost(pid), postCommand(kVK_ANSI_C, to: pid) else { return nil }
        // Chrome may clear the board before publishing the actual string.
        for _ in 0..<35 {
            try? await Task.sleep(for: .milliseconds(25))
            guard isFrontmost(pid) else { return nil }
            let change = board.changeCount
            if change != before, let text = board.string(forType: .string), !text.isEmpty {
                guard board.changeCount == change else { continue }
                snapshot.restore(to: board)
                return text
            }
        }
        if board.changeCount != before { snapshot.restore(to: board) }
        return nil
    }

    static func postCommand(_ key: Int, to pid: pid_t) -> Bool {
        guard isFrontmost(pid), CGPreflightPostEventAccess(),
              let source = CGEventSource(stateID: .combinedSessionState),
              let down = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(key), keyDown: true),
              let up = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(key), keyDown: false) else { return false }
        down.flags = .maskCommand
        up.flags = .maskCommand
        down.postToPid(pid)
        up.postToPid(pid)
        return true
    }

    private static func postEscapeKeystroke() {
        guard let eventSource = CGEventSource(stateID: .combinedSessionState),
              let keyDown = CGEvent(keyboardEventSource: eventSource, virtualKey: CGKeyCode(kVK_Escape), keyDown: true),
              let keyUp = CGEvent(keyboardEventSource: eventSource, virtualKey: CGKeyCode(kVK_Escape), keyDown: false) else {
            return
        }

        keyDown.post(tap: .cghidEventTap)
        keyUp.post(tap: .cghidEventTap)
    }

    private func resetRightClickGesture() {
        rightClickCount = 0
        lastRightClickDate = .distantPast
        firstRightClickLocation = .zero
    }

    private func distance(from lhs: CGPoint, to rhs: CGPoint) -> CGFloat {
        hypot(lhs.x - rhs.x, lhs.y - rhs.y)
    }

    static func sanitize(_ text: String) -> String {
        let normalized = text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard normalized.count > maxSelectionCharacters else {
            return normalized
        }

        return String(normalized.prefix(maxSelectionCharacters))
    }

    private static let hotKeyEventHandler: EventHandlerUPP = { _, _, userData in
        guard let userData else {
            return OSStatus(eventNotHandledErr)
        }

        let manager = Unmanaged<GlobalTriggerManager>
            .fromOpaque(userData)
            .takeUnretainedValue()

        Task { @MainActor in
            manager.handleHotKeyPressed()
        }

        return noErr
    }

    private static func fourCharacterCode(_ string: String) -> FourCharCode {
        string.unicodeScalars.reduce(FourCharCode(0)) { result, scalar in
            (result << 8) + FourCharCode(scalar.value)
        }
    }
}

struct PasteboardSnapshot {
    private let items: [[NSPasteboard.PasteboardType: Data]]

    init(pasteboard: NSPasteboard) {
        self.items = pasteboard.pasteboardItems?.map { item in
            item.types.reduce(into: [NSPasteboard.PasteboardType: Data]()) { result, type in
                result[type] = item.data(forType: type)
            }
        } ?? []
    }

    func restore(to pasteboard: NSPasteboard) {
        pasteboard.clearContents()

        let restoredItems = items.map { storedTypes in
            let item = NSPasteboardItem()
            storedTypes.forEach { type, data in
                item.setData(data, forType: type)
            }
            return item
        }

        if !restoredItems.isEmpty {
            pasteboard.writeObjects(restoredItems)
        }
    }
}
