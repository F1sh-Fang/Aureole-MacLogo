#if DEBUG
import AppKit
import AureoleCore
import SwiftUI

/// Development-only: paints the popover to PNG without showing a window or touching the logo.
/// Run with `AUREOLE_RENDER_PANEL=/some/folder` in a debug build.
@MainActor
enum PanelRenderer {
    private struct PreviewState {
        let name: String
        let isOn: Bool
        let brightness: Double
        let effect: LogoEffect
        let glow: Double
        let nits: Double?
        let appearance: NSAppearance.Name
    }

    static func renderAll(to directory: URL) {
        let states: [PreviewState] = [
            PreviewState(name: "steady-dark", isOn: true, brightness: 0.46, effect: .none,
                         glow: 0.46, nits: 261, appearance: .darkAqua),
            PreviewState(name: "breathe-dark", isOn: true, brightness: 0.72, effect: .breathe,
                         glow: 0.82, nits: 418, appearance: .darkAqua),
            PreviewState(name: "music-dark", isOn: true, brightness: 0.82, effect: .sound,
                         glow: 0.76, nits: 588, appearance: .darkAqua),
            PreviewState(name: "off-dark", isOn: false, brightness: 0.62, effect: .none,
                         glow: 0, nits: nil, appearance: .darkAqua),
            PreviewState(name: "steady-light", isOn: true, brightness: 0.46, effect: .none,
                         glow: 0.46, nits: 261, appearance: .aqua),
        ]
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        let originalAppearance = NSApp.appearance
        for state in states {
            NSApp.appearance = NSAppearance(named: state.appearance)
            let model = AppModel(activateHardware: false)
            model.applyPreviewState(
                isOn: state.isOn,
                brightness: state.brightness,
                effect: state.effect,
                liveGlow: state.glow,
                liveNits: state.nits
            )
            let url = directory.appendingPathComponent("\(state.name).png")
            render(PopoverView(model: model, previewBackground: true), to: url)
            print("Rendered \(url.path)")
        }
        NSApp.appearance = originalAppearance
    }

    private static func render<V: View>(_ view: V, to url: URL) {
        let size = NSSize(width: Theme.panelWidth, height: Theme.panelHeight)
        let hosting = NSHostingView(rootView: view)
        hosting.frame = NSRect(origin: .zero, size: size)

        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.isOpaque = true
        window.backgroundColor = .windowBackgroundColor
        window.contentView = hosting
        window.setContentSize(size)
        window.layoutIfNeeded()
        hosting.layoutSubtreeIfNeeded()
        window.displayIfNeeded()

        let scale: CGFloat = 2
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(size.width * scale),
            pixelsHigh: Int(size.height * scale),
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else { return }
        rep.size = size
        hosting.cacheDisplay(in: hosting.bounds, to: rep)
        if let png = rep.representation(using: .png, properties: [:]) {
            try? png.write(to: url)
        }
        window.orderOut(nil)
    }
}
#endif
