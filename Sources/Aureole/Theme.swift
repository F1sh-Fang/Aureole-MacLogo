import AppKit
import SwiftUI

enum Theme {
    /// A cool mint that sits nicely beside the white light of the logo.
    static let accent = Color(red: 0.42, green: 0.91, blue: 0.78)
    static let accentDeep = Color(red: 0.12, green: 0.63, blue: 0.53)
    static let glowCore = Color(red: 0.88, green: 0.98, blue: 1.0)

    static let heroTop = Color(red: 0.105, green: 0.135, blue: 0.175)
    static let heroBottom = Color(red: 0.035, green: 0.048, blue: 0.070)
    static let lidTop = Color(red: 0.255, green: 0.280, blue: 0.315)
    static let lidBottom = Color(red: 0.115, green: 0.130, blue: 0.155)

    static let panelWidth: CGFloat = 398
    static let panelHeight: CGFloat = 624
}

/// A native vibrancy backdrop, so the panel feels at home on both light and dark desktops.
struct VibrancyBackground: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .popover
    var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        view.isEmphasized = false
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}

extension View {
    /// A gentle press effect for the control panel's buttons.
    func softButton(paddingH: CGFloat = 10, paddingV: CGFloat = 5, radius: CGFloat = 9) -> some View {
        buttonStyle(SoftButtonStyle(paddingH: paddingH, paddingV: paddingV, radius: radius))
    }
}

struct SoftButtonStyle: ButtonStyle {
    var paddingH: CGFloat
    var paddingV: CGFloat
    var radius: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, paddingH)
            .padding(.vertical, paddingV)
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(Color.primary.opacity(configuration.isPressed ? 0.13 : 0.065))
            )
            .contentShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// The power switch. A custom style keeps the brand's mint colour in an inactive popover and
/// gives the knob a slightly softer spring than the stock macOS switch.
struct GlowSwitchStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            ZStack(alignment: .leading) {
                Capsule(style: .continuous)
                    .fill(configuration.isOn ? Theme.accentDeep : Color.primary.opacity(0.15))
                Circle()
                    .fill(Color.white)
                    .frame(width: 21, height: 21)
                    .shadow(color: .black.opacity(0.23), radius: 2.5, y: 1)
                    .padding(3)
                    .offset(x: configuration.isOn ? 19 : 0)
            }
            .frame(width: 46, height: 27)
            .animation(.spring(response: 0.28, dampingFraction: 0.82), value: configuration.isOn)
            .contentShape(Capsule(style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
