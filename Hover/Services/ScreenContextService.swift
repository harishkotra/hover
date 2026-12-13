//
//  ScreenContextService.swift
//  Hover
//
//  Created by Hover Contributors on 2026-05-26.
//  Captures lightweight screen and Accessibility context only when Hover is triggered.
//

import AppKit
import ApplicationServices
import Foundation
import ImageIO
import ScreenCaptureKit
import UniformTypeIdentifiers

struct ScreenContext: Equatable {
    let activeApplicationName: String?
    let focusedWindowTitle: String?
    let accessibilityText: String?
    let screenshotDataURL: String?
}

final class ScreenContextService {
    private let maxTextLength = 8_000
    private let maxScreenshotWidth = 1_280

    func captureContext(at point: CGPoint, includeScreenshot: Bool) async -> ScreenContext {
        // AX text and screenshot capture are independent, so gather both concurrently.
        // The caller decides whether screenshot context is allowed for the current request.
        async let appContext = activeApplicationContext()
        async let screenshot = includeScreenshot ? captureScreenshotDataURL(at: point) : nil

        let resolvedAppContext = await appContext
        return ScreenContext(
            activeApplicationName: resolvedAppContext.appName,
            focusedWindowTitle: resolvedAppContext.windowTitle,
            accessibilityText: resolvedAppContext.text,
            screenshotDataURL: await screenshot
        )
    }

    struct Focus {
        let element: AXUIElement
        let range: CFRange?
        let text: String?
        let secure: Bool
        let editable: Bool

        func matches(_ other: Focus) -> Bool {
            guard !secure, !other.secure, CFEqual(element, other.element) else { return false }
            guard let range else { return true }
            return range.location == other.range?.location && range.length == other.range?.length
        }
    }

    static func substring(_ value: String, range: CFRange) -> String? {
        guard range.location >= 0, range.length > 0,
              range.location <= value.utf16.count,
              range.length <= value.utf16.count - range.location,
              let indices = Range(NSRange(location: range.location, length: range.length), in: value)
        else { return nil }
        let text = String(value[indices])
        return text.utf16.count == range.length ? text : nil
    }

    // Chromium builds the web accessibility tree on demand. Request it before
    // retrying a lookup that only returned the browser window.
    static func enableBrowserAccessibility(in pid: pid_t) -> Bool {
        guard AXIsProcessTrusted(), let bundle = NSRunningApplication(processIdentifier: pid)?.bundleIdentifier?.lowercased(),
              bundle == "org.chromium.chromium" || bundle == "com.google.chrome" ||
              bundle.hasPrefix("com.google.chrome.") else { return false }
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.25)
        AXUIElementSetAttributeValue(app, "AXEnhancedUserInterface" as CFString, kCFBooleanTrue)
        return true
    }

    static func focus(in pid: pid_t) -> Focus? {
        guard AXIsProcessTrusted() else { return nil }
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.25)
        guard let field = copyAXElement(attribute: kAXFocusedUIElementAttribute, from: app)
            ?? copyAXElement(attribute: kAXFocusedUIElementAttribute, from: AXUIElementCreateSystemWide())
        else { return nil }
        var owner: pid_t = 0
        guard AXUIElementGetPid(field, &owner) == .success, owner == pid else { return nil }
        AXUIElementSetMessagingTimeout(field, 0.25)
        if stringAttribute(kAXSubroleAttribute, from: field) == kAXSecureTextFieldSubrole {
            return Focus(element: field, range: nil, text: nil, secure: true, editable: false)
        }
        var writable = DarwinBoolean(false)
        AXUIElementIsAttributeSettable(field, kAXValueAttribute as CFString, &writable)
        let role = stringAttribute(kAXRoleAttribute, from: field)
        let editable = writable.boolValue || role == kAXTextAreaRole || role == kAXTextFieldRole
        var raw: CFTypeRef?
        var selectedRange: CFRange?
        if AXUIElementCopyAttributeValue(field, kAXSelectedTextRangeAttribute as CFString, &raw) == .success,
           let raw, CFGetTypeID(raw) == AXValueGetTypeID() {
            var range = CFRange()
            if AXValueGetValue(raw as! AXValue, .cfRange, &range) { selectedRange = range }
        }
        var text = stringAttribute(kAXSelectedTextAttribute, from: field, trim: false)
        // Browser textareas can expose a UTF-16 range and AXValue but no AXSelectedText.
        if text?.isEmpty != false, let range = selectedRange, range.length > 0,
           let value = stringAttribute(kAXValueAttribute, from: field, trim: false) {
            text = substring(value, range: range)
        }
        return Focus(element: field, range: selectedRange, text: text, secure: false, editable: editable)
    }

    private func activeApplicationContext() -> (appName: String?, windowTitle: String?, text: String?) {
        guard let app = NSWorkspace.shared.frontmostApplication else {
            return (nil, nil, nil)
        }

        guard AXIsProcessTrusted() else { return (app.localizedName, nil, nil) }
        let appElement = AXUIElementCreateApplication(app.processIdentifier)
        let focusedElement = Self.copyAXElement(attribute: kAXFocusedUIElementAttribute, from: appElement)
        let focusedWindow = Self.copyAXElement(attribute: kAXFocusedWindowAttribute, from: appElement)

        let windowTitle = Self.stringAttribute(kAXTitleAttribute, from: focusedWindow)
        let text = [focusedElement, focusedWindow]
            .compactMap(extractText)
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        return (
            app.localizedName,
            windowTitle,
            text.isEmpty ? nil : String(text.prefix(maxTextLength))
        )
    }

    private func extractText(from element: AXUIElement?) -> String? {
        guard let element else {
            return nil
        }

        let attributes = [
            kAXSelectedTextAttribute,
            kAXValueAttribute,
            kAXTitleAttribute,
            kAXDescriptionAttribute,
            kAXHelpAttribute
        ]

        let text = attributes
            .compactMap { Self.stringAttribute($0, from: element) }
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        return text.isEmpty ? nil : text
    }

    private static func copyAXElement(attribute: String, from element: AXUIElement) -> AXUIElement? {
        var value: CFTypeRef?
        let status = AXUIElementCopyAttributeValue(element, attribute as CFString, &value)
        guard status == .success else {
            return nil
        }

        guard let value, CFGetTypeID(value) == AXUIElementGetTypeID() else {
            return nil
        }

        return unsafeBitCast(value, to: AXUIElement.self)
    }

    private static func stringAttribute(_ attribute: String, from element: AXUIElement?, trim: Bool = true) -> String? {
        guard let element else {
            return nil
        }

        var value: CFTypeRef?
        let status = AXUIElementCopyAttributeValue(element, attribute as CFString, &value)
        guard status == .success else {
            return nil
        }

        if let string = value as? String {
            return trim ? string.trimmingCharacters(in: .whitespacesAndNewlines) : string
        }

        if let attributedString = value as? NSAttributedString {
            return trim ? attributedString.string.trimmingCharacters(in: .whitespacesAndNewlines) : attributedString.string
        }

        return nil
    }

    private func captureScreenshotDataURL(at point: CGPoint) async -> String? {
        guard CGPreflightScreenCaptureAccess() || CGRequestScreenCaptureAccess() else {
            return nil
        }

        do {
            let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            guard let display = content.displays.first(where: { display in
                display.frame.contains(point)
            }) ?? content.displays.first else {
                return nil
            }

            let excludedWindows = content.windows.filter { window in
                window.owningApplication?.bundleIdentifier == Bundle.main.bundleIdentifier
            }

            let configuration = SCStreamConfiguration()
            configuration.width = min(display.width, maxScreenshotWidth)
            configuration.height = max(1, Int(Double(configuration.width) * Double(display.height) / Double(display.width)))
            configuration.showsCursor = true

            let filter = SCContentFilter(display: display, excludingWindows: excludedWindows)
            let image = try await SCScreenshotManager.captureImage(
                contentFilter: filter,
                configuration: configuration
            )

            return jpegDataURL(from: image)
        } catch {
            return nil
        }
    }

    private func jpegDataURL(from image: CGImage) -> String? {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            data,
            UTType.jpeg.identifier as CFString,
            1,
            nil
        ) else {
            return nil
        }

        CGImageDestinationAddImage(
            destination,
            image,
            [kCGImageDestinationLossyCompressionQuality: 0.58] as CFDictionary
        )

        guard CGImageDestinationFinalize(destination) else {
            return nil
        }

        return "data:image/jpeg;base64,\(data.base64EncodedString())"
    }
}
