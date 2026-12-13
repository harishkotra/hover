//
//  VisualEffectView.swift
//  Hover
//
//  Created by Hover Contributors on 2026-05-26.
//  Bridges NSVisualEffectView into SwiftUI for native vibrant macOS surfaces.
//

import AppKit
import SwiftUI

struct VisualEffectView: NSViewRepresentable {
    var material: NSVisualEffectView.Material
    var blendingMode: NSVisualEffectView.BlendingMode
    var state: NSVisualEffectView.State

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = state
        view.isEmphasized = true
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
        nsView.state = state
    }
}

extension NSImage {
    // Command Line Tools builds ship PNG resources without a compiled catalog.
    @MainActor static let hoverLogo: NSImage = {
        if let url = Bundle.main.url(forResource: "HoverLogo", withExtension: "png"),
           let image = NSImage(contentsOf: url) {
            return image
        }
        return NSImage(named: "HoverLogo") ?? NSApp.applicationIconImage
    }()
}
