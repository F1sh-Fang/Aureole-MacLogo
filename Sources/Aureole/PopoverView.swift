import AppKit
import AureoleCore
import SwiftUI

struct PopoverView: View {
    @ObservedObject var model: AppModel
    var previewBackground = false

    var body: some View {
        Group {
            if model.isSupported {
                supportedPanel
            } else {
                unsupportedPanel
            }
        }
        .frame(width: Theme.panelWidth, height: Theme.panelHeight)
        .background {
            if previewBackground {
                Color(nsColor: .windowBackgroundColor)
            } else {
                VibrancyBackground().ignoresSafeArea()
            }
        }
        .alert("控制失败", isPresented: errorPresented) {
            Button("好", role: .cancel) { model.errorMessage = nil }
        } message: {
            Text(model.errorMessage ?? "")
        }
    }

    private var errorPresented: Binding<Bool> {
        Binding(
            get: { model.errorMessage != nil },
            set: { if !$0 { model.errorMessage = nil } }
        )
    }

    private var supportedPanel: some View {
        VStack(spacing: 13) {
            HeaderView(model: model)
            GlowHero(model: model)
            PowerRow(model: model)
            ControlsCard(model: model)
            FooterView(model: model)
        }
        .padding(.horizontal, 18)
        .padding(.top, 15)
        .padding(.bottom, 13)
    }

    private var unsupportedPanel: some View {
        VStack(spacing: 16) {
            HeaderView(model: model)
            Spacer(minLength: 0)
            Image(systemName: "apple.logo")
                .font(.system(size: 44, weight: .regular))
                .foregroundStyle(.secondary)
                .padding(28)
                .background(Circle().fill(Color.primary.opacity(0.055)))
            Text("这台 Mac 没有可调节的标志光")
                .font(.system(size: 16, weight: .semibold))
            Text("Aureole 只适用于配备 PROLED XDR 显示屏、背面带有发光 Apple 标志的 MacBook Pro。")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 12)
            Spacer(minLength: 0)
            Button("退出") { NSApp.terminate(nil) }
                .softButton()
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 15)
    }
}

// MARK: - Header

private struct HeaderView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        HStack(spacing: 9) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Theme.accent, Theme.accentDeep],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Image(systemName: "apple.logo")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(Color(red: 0.03, green: 0.12, blue: 0.11))
            }
            .frame(width: 25, height: 25)
            .shadow(color: Theme.accent.opacity(0.28), radius: 6)

            VStack(alignment: .leading, spacing: 0) {
                Text("AUREOLE")
                    .font(.system(size: 12.5, weight: .bold, design: .rounded))
                    .tracking(2.2)
                Text("MacBook Pro 标志光")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                model.showAbout()
            } label: {
                Image(systemName: "info.circle")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("关于 Aureole")
            .accessibilityLabel("关于 Aureole")
        }
        .frame(height: 30)
    }
}

// MARK: - Live lid preview

private struct GlowHero: View {
    @ObservedObject var model: AppModel

    private var statusText: String {
        if model.isBusy { return "正在切换…" }
        if !model.isOn { return "已关闭" }
        if model.effect == .sound { return "音乐脉动中" }
        if model.effect == .none { return "正在发光" }
        return "\(model.effect.localizedTitle)中"
    }

    private var detailText: String {
        if !model.isOn { return "标志光已关闭，点亮后由你调节" }
        if model.effect == .none { return "恒定亮度 · 独立于屏幕亮度" }
        if model.effect == .sound { return "跟随正在播放的音乐 · 静音时变暗" }
        return "\(model.effect.localizedTitle) · 使用标志光硬件渐变"
    }

    private var nitsText: String? {
        guard model.isOn, let nits = model.liveNits, nits > 0.5 else { return nil }
        return "≈ \(Int(nits.rounded())) nits"
    }

    var body: some View {
        let glow = model.isOn ? model.liveGlow : 0

        ZStack {
            RoundedRectangle(cornerRadius: 25, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Theme.heroTop, Theme.heroBottom],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // A soft pool of cool light behind the lid. It follows the actual fade level.
            RadialGradient(
                colors: [
                    Theme.glowCore.opacity(0.19 * glow),
                    Theme.accent.opacity(0.075 * glow),
                    .clear,
                ],
                center: .center,
                startRadius: 8,
                endRadius: 190
            )
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                HStack(alignment: .center) {
                    StatusBadge(isOn: model.isOn, isBusy: model.isBusy, text: statusText)
                    Spacer()
                    Text("PROLED XDR")
                        .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                        .tracking(1.25)
                        .foregroundStyle(.white.opacity(0.37))
                }

                Spacer(minLength: 2)
                LidIllustration(glow: glow)
                Spacer(minLength: 2)

                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(detailText)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.57))
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                    Spacer(minLength: 4)
                    if let nitsText {
                        Text(nitsText)
                            .font(.system(size: 10.5, weight: .medium, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white.opacity(0.76))
                            .contentTransition(.numericText())
                    }
                }
            }
            .padding(15)
        }
        .frame(height: 223)
        .clipShape(RoundedRectangle(cornerRadius: 25, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 25, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(0.17), .white.opacity(0.035), .white.opacity(0.10)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.8
                )
        )
        .shadow(color: .black.opacity(0.19), radius: 12, y: 5)
        .animation(.easeInOut(duration: 0.2), value: model.isOn)
        .animation(.easeInOut(duration: 0.2), value: model.effect)
    }
}

private struct StatusBadge: View {
    let isOn: Bool
    let isBusy: Bool
    let text: String

    var body: some View {
        HStack(spacing: 6) {
            ZStack {
                if isOn {
                    Circle()
                        .fill(Theme.accent.opacity(0.38))
                        .frame(width: 13, height: 13)
                        .blur(radius: 3)
                }
                Circle()
                    .fill(isOn ? Theme.accent : Color.white.opacity(0.32))
                    .frame(width: 6.5, height: 6.5)
            }
            .frame(width: 13, height: 13)

            Text(text)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(.white.opacity(0.82))
                .contentTransition(.opacity)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5.5)
        .background(Capsule(style: .continuous).fill(.white.opacity(0.065)))
        .overlay(Capsule(style: .continuous).strokeBorder(.white.opacity(0.085), lineWidth: 0.6))
    }
}

/// A quiet view of the Mac's lid. No photograph: the logo itself is the star.
private struct LidIllustration: View {
    let glow: Double

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 23, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Theme.lidTop, Theme.lidBottom],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 224, height: 115)
                .overlay(
                    RoundedRectangle(cornerRadius: 23, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [.white.opacity(0.36), .white.opacity(0.06), .white.opacity(0.13)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 0.9
                        )
                )
                .overlay(
                    // A faint diagonal sheen across the anodised finish.
                    RoundedRectangle(cornerRadius: 23, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [.white.opacity(0.065), .clear, .black.opacity(0.14)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
                .shadow(color: .black.opacity(0.44), radius: 15, y: 9)

            Image(systemName: "apple.logo")
                .font(.system(size: 65, weight: .regular))
                .foregroundStyle(Theme.glowCore)
                .blur(radius: 19)
                .opacity(0.62 * glow)

            Image(systemName: "apple.logo")
                .font(.system(size: 65, weight: .regular))
                .foregroundStyle(Color.white.opacity(0.10 + 0.90 * glow))
                .shadow(color: Theme.glowCore.opacity(0.95 * glow), radius: 6)
                .shadow(color: Theme.accent.opacity(0.38 * glow), radius: 21)
        }
        .frame(width: 224, height: 115)
    }
}

// MARK: - Power

private struct PowerRow: View {
    @ObservedObject var model: AppModel

    private var tint: Color {
        model.isOn ? Theme.accent : Color.secondary
    }

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(tint.opacity(model.isOn ? 0.15 : 0.075))
                Image(systemName: model.isOn ? "lightbulb.fill" : "lightbulb")
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(tint)
            }
            .frame(width: 34, height: 34)
            .animation(.easeInOut(duration: 0.2), value: model.isOn)

            VStack(alignment: .leading, spacing: 1) {
                Text("标志光")
                    .font(.system(size: 14, weight: .semibold))
                Text(powerSubtitle)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 6)

            if model.shortcutAvailable {
                Text("⌃⌘B")
                    .font(.system(size: 9.5, weight: .medium, design: .rounded))
                    .foregroundStyle(.tertiary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(RoundedRectangle(cornerRadius: 5).fill(Color.primary.opacity(0.05)))
                    .help("按 Control + Command + B 快速开关标志光")
                    .accessibilityLabel("快捷键 Control Command B")
            }

            Toggle("", isOn: Binding(
                get: { model.isOn },
                set: { model.setPower($0) }
            ))
            .labelsHidden()
            .toggleStyle(GlowSwitchStyle())
            .disabled(model.isBusy)
            .accessibilityLabel("标志光开关")
            .accessibilityValue(model.isOn ? "已开启" : "已关闭")
            .help(model.isOn ? "关闭标志光" : "打开标志光")
        }
    }

    private var powerSubtitle: String {
        if model.isBusy { return "正在应用…" }
        if !model.isOn { return "已关闭，设置会被记住" }
        let percent = Int((model.brightness * 100).rounded())
        if model.effect == .none { return "恒亮 · \(percent)%" }
        return "\(model.effect.localizedTitle) · 峰值 \(percent)%"
    }
}

// MARK: - Brightness and effects

private struct ControlsCard: View {
    @ObservedObject var model: AppModel
    @Environment(\.colorScheme) private var colorScheme

    private let presets: [(name: String, value: Double)] = [
        ("微光", 0.15),
        ("柔和", 0.35),
        ("清晰", 0.65),
        ("满亮", 1.00),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            brightnessControl

            Rectangle()
                .fill(Color.primary.opacity(0.075))
                .frame(height: 0.7)

            effectControl
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.primary.opacity(colorScheme == .dark ? 0.048 : 0.035))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.065), lineWidth: 0.7)
        )
        .disabled(!model.isOn || model.isBusy)
        .opacity(model.isOn ? 1 : 0.5)
        .animation(.easeInOut(duration: 0.18), value: model.isOn)
    }

    private var brightnessControl: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("亮度")
                    .font(.system(size: 12.5, weight: .semibold))
                Text("手动")
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
                Spacer()
                Text("\(Int((model.brightness * 100).rounded()))%")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.primary.opacity(0.88))
                    .contentTransition(.numericText())
            }

            Slider(
                value: Binding(
                    get: { model.brightness },
                    set: { model.setBrightness($0) }
                ),
                in: 0.01...1.0
            )
            .tint(Theme.accentDeep)
            .accessibilityLabel("标志光亮度")
            .accessibilityValue("\(Int((model.brightness * 100).rounded()))%")
            .help("调整标志光自己的亮度，不会改变屏幕亮度")

            HStack(spacing: 6) {
                ForEach(presets, id: \.name) { preset in
                    let isSelected = abs(model.brightness - preset.value) < 0.03
                    Button {
                        model.setBrightness(preset.value)
                    } label: {
                        Text(preset.name)
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(isSelected ? Color.primary : Color.secondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5.5)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(
                                        isSelected
                                            ? Theme.accent.opacity(colorScheme == .dark ? 0.19 : 0.25)
                                            : Color.primary.opacity(0.052)
                                    )
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .strokeBorder(
                                        isSelected ? Theme.accent.opacity(0.58) : Color.clear,
                                        lineWidth: 0.7
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                    .help("\(preset.name) · \(Int((preset.value * 100).rounded()))%")
                    .accessibilityLabel("\(preset.name)，\(Int((preset.value * 100).rounded()))%")
                }
            }
            .animation(.easeOut(duration: 0.15), value: model.brightness)
        }
    }

    private var effectControl: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("光效")
                .font(.system(size: 12.5, weight: .semibold))

            HStack(spacing: 6) {
                ForEach([LogoEffect.none, .breathe, .pulse, .heartbeat, .sound], id: \.self) { item in
                    let isSelected = item == model.effect
                    Button {
                        model.chooseEffect(item)
                    } label: {
                        Text(item.localizedTitle)
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(isSelected ? Color.primary : Color.secondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6.5)
                            .background(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .fill(
                                        isSelected
                                            ? Theme.accent.opacity(colorScheme == .dark ? 0.19 : 0.25)
                                            : Color.primary.opacity(0.052)
                                    )
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .strokeBorder(
                                        isSelected ? Theme.accent.opacity(0.58) : Color.clear,
                                        lineWidth: 0.7
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                    .help(effectHelp(item))
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
            .animation(.easeOut(duration: 0.15), value: model.effect)

            Text(model.effect.localizedDescription)
                .font(.system(size: 10.5))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.9)
                .contentTransition(.opacity)
        }
    }

    private func effectHelp(_ effect: LogoEffect) -> String {
        if effect == .sound {
            return "\(effect.localizedDescription) 首次使用会请求“屏幕与系统音频录制”权限，只读取音量强弱，不录音。"
        }
        return effect.localizedDescription
    }
}

// MARK: - Footer

private struct FooterView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        HStack(spacing: 8) {
            Text("退出后交还 macOS 自动调节")
                .font(.system(size: 10.5))
                .foregroundStyle(.tertiary)
                .lineLimit(1)
            Spacer(minLength: 4)
            Button {
                NSApp.terminate(nil)
            } label: {
                Label("退出", systemImage: "power")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(.primary.opacity(0.8))
            }
            .buttonStyle(SoftButtonStyle(paddingH: 9, paddingV: 5, radius: 8))
            .help("退出 Aureole 并恢复 Apple 的自动亮度")
            .accessibilityLabel("退出并恢复自动调节")
        }
        .frame(height: 26)
    }
}
