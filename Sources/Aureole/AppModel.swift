import AppKit
import AureoleCore
import Combine
import Foundation
import os

/// The app's single source of truth. The hardware layer is `LogoController` from AureoleCore,
/// which talks to `corebrightnessd`; this model adds persistence, lifecycle handling and the
/// small amount of presentation state the SwiftUI panel needs.
@MainActor
final class AppModel: ObservableObject {
    enum DefaultsKey {
        static let brightness = "Brightness"
        static let effect = "Effect"
        static let openedPanelOnce = "OpenedPanelOnce"
    }

    let controller: LogoController

    @Published private(set) var isSupported: Bool
    @Published private(set) var isOn: Bool
    @Published private(set) var isBusy = false
    @Published private(set) var brightness: Double
    @Published private(set) var effect: LogoEffect
    @Published private(set) var liveGlow: Double = 0
    @Published private(set) var liveNits: Double?
    @Published var errorMessage: String?
    @Published private(set) var shortcutAvailable = false

    /// Called when the system is about to show its administrator dialog, so the popover can
    /// get out of its way.
    var onWillShowPasswordPrompt: (() -> Void)?

    private let defaults: UserDefaults
    private let brightnessService: CoreBrightnessService?
    private let statusReader = LogoStatusReader()
    private let log = Logger(subsystem: "app.aureole.logo", category: "model")

    private var liveTimer: Timer?
    private var housekeepingTimer: Timer?
    private var wakeTask: Task<Void, Never>?
    private var observers: [NSObjectProtocol] = []
    private var liveTicks = 0

    private static let selectableEffects: [LogoEffect] = [.none, .breathe, .pulse, .heartbeat]

    init(controller: LogoController = .live(soundSource: nil),
         defaults: UserDefaults = .standard,
         activateHardware: Bool = true) {
        self.controller = controller
        self.defaults = defaults
        self.brightnessService = CoreBrightnessService()

        let initialStatus = controller.status()
        self.isSupported = initialStatus.isSupported
        self.isOn = initialStatus.setting != .off

        let storedBrightness = defaults.object(forKey: DefaultsKey.brightness) as? NSNumber
        let initialBrightness = storedBrightness.map { Self.clampBrightness($0.doubleValue) }
            ?? Self.brightnessMatchingCurrentLook(using: brightnessService)
        self.brightness = initialBrightness

        let storedEffect = defaults.string(forKey: DefaultsKey.effect).flatMap(LogoEffect.init(rawValue:))
        self.effect = storedEffect.flatMap { Self.selectableEffects.contains($0) ? $0 : nil } ?? .none

        if activateHardware, initialStatus.isSupported {
            controller.start(brightness: initialBrightness, effect: effect)
        }

        controller.willPromptForPassword = { [weak self] in
            self?.onWillShowPasswordPrompt?()
        }

        if activateHardware {
            defaults.set(initialBrightness, forKey: DefaultsKey.brightness)
            defaults.set(effect.rawValue, forKey: DefaultsKey.effect)
            observeSystemEvents()
            startHousekeeping()
            refreshLive()
        }
        log.info("Started: supported=\(self.isSupported, privacy: .public) brightness=\(self.brightness, privacy: .public) effect=\(self.effect.rawValue, privacy: .public)")
    }

    // MARK: - Lifecycle

    /// Starts the fast display clock used by the live preview while the panel is visible.
    func panelDidOpen() {
        guard liveTimer == nil else { return }
        refreshStatusFromHardware()
        refreshLive()
        let timer = Timer(timeInterval: 0.05, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.liveTick() }
        }
        timer.tolerance = 0.008
        RunLoop.main.add(timer, forMode: .common)
        liveTimer = timer
    }

    func panelDidClose() {
        liveTimer?.invalidate()
        liveTimer = nil
    }

    func setShortcutAvailable(_ available: Bool) {
        shortcutAvailable = available
    }

    /// Returns the logo to Apple's automatic brightness control before the process exits.
    func prepareToQuit() {
        liveTimer?.invalidate()
        liveTimer = nil
        housekeepingTimer?.invalidate()
        housekeepingTimer = nil
        wakeTask?.cancel()
        wakeTask = nil
        controller.restoreNormalLighting()
        defaults.set(brightness, forKey: DefaultsKey.brightness)
        defaults.set(effect.rawValue, forKey: DefaultsKey.effect)
        log.info("Prepared to quit; restored normal lighting")
    }

    private func startHousekeeping() {
        let timer = Timer(timeInterval: 10, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                // corebrightnessd can lose our flat mapping after it restarts.
                self.controller.keepBrightnessUntied()
                if self.liveTimer == nil { self.refreshStatusFromHardware() }
            }
        }
        timer.tolerance = 2
        RunLoop.main.add(timer, forMode: .common)
        housekeepingTimer = timer
    }

    // MARK: - Actions

    func togglePower() {
        setPower(!isOn)
    }

    func setPower(_ on: Bool) {
        guard isSupported, !isBusy else { return }
        let target: LogoIllumination = on ? .on : .off
        isBusy = true
        isOn = on

        Task { @MainActor in
            do {
                let result = try await controller.set(target)
                self.isOn = result.setting != .off
            } catch {
                // The switch was optimistic; put it back to what the hardware reports.
                self.isOn = self.controller.status().setting != .off
                if case LogoLightError.cancelled = error {
                    // The administrator dialog was dismissed: not an error worth an alert.
                } else {
                    self.errorMessage = self.friendlyMessage(for: error)
                }
                self.log.error("Power change failed: \(String(describing: error), privacy: .public)")
            }
            self.isBusy = false
            self.refreshLive()
        }
    }

    func setBrightness(_ value: Double) {
        guard isSupported else { return }
        let newValue = Self.clampBrightness(value)
        guard newValue != brightness else { return }
        brightness = newValue
        controller.setBrightness(newValue)
        defaults.set(newValue, forKey: DefaultsKey.brightness)
        refreshLive()
    }

    func setBrightnessPercent(_ percent: Double) {
        setBrightness(percent / 100)
    }

    func chooseEffect(_ newEffect: LogoEffect) {
        guard isSupported, Self.selectableEffects.contains(newEffect) else { return }
        guard newEffect != effect else { return }
        effect = newEffect
        controller.setEffect(newEffect)
        defaults.set(newEffect.rawValue, forKey: DefaultsKey.effect)
        refreshLive()
    }

    func showAbout() {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = "Aureole"
        alert.informativeText = """
        让 MacBook Pro（PROLED XDR 显示屏）背面发光的 Apple 标志，随你调节。

        亮度由你决定，可选恒亮、呼吸、脉冲与心跳。效果使用 LED 自身的硬件渐变，不录制声音，也不改动屏幕亮度。

        退出时会把标志光交还给 macOS 的自动调节。本应用不是 Apple 官方产品。

        标志光控制核心基于 LogoLightCore（MIT 许可）。
        """
        alert.icon = NSApp.applicationIconImage
        alert.addButton(withTitle: "好")
        alert.runModal()
    }

    // MARK: - Hardware readings

    private func liveTick() {
        refreshLive()
        liveTicks += 1
        if liveTicks % 20 == 0 { refreshStatusFromHardware() }
    }

    private func refreshStatusFromHardware() {
        guard isSupported, !isBusy else { return }
        let status = controller.status()
        let on = status.setting != .off
        if on != isOn { isOn = on }
    }

    private func refreshLive() {
        if let service = brightnessService,
           let state = service.value(forKey: "LEPWMState") as? [String: Any] {
            let factor = (state["Factor"] as? NSNumber)?.doubleValue ?? 0
            let final = (state["FinalNits"] as? NSNumber)?.doubleValue ?? 0
            let glow = isOn ? min(max(factor, 0), 1).squareRoot() : 0
            if abs(glow - liveGlow) > 0.003 { liveGlow = glow }
            let nits: Double? = isOn && final > 0.05 ? final : nil
            if let nits, let old = liveNits, abs(nits - old) < 0.5 {
                // Avoid needless SwiftUI updates while the light is steady.
            } else {
                liveNits = nits
            }
        } else {
            let glow = controller.liveGlow
            if abs(glow - liveGlow) > 0.003 { liveGlow = glow }
            if liveNits != nil { liveNits = nil }
        }
    }

    // MARK: - System notifications

    private func observeSystemEvents() {
        let workspace = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.screensDidSleepNotification, NSWorkspace.willSleepNotification] {
            observers.append(workspace.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.wakeTask?.cancel()
                    self.wakeTask = nil
                    self.controller.displayDidSleep()
                    self.log.info("Display/Mac sleep: \(name.rawValue, privacy: .public)")
                }
            })
        }
        for name in [NSWorkspace.screensDidWakeNotification, NSWorkspace.didWakeNotification] {
            observers.append(workspace.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.scheduleWake() }
            })
        }
        observers.append(NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                if self.statusReader.isDisplayAwake() == true {
                    self.scheduleWake()
                } else {
                    self.controller.displayDidSleep()
                }
            }
        })
    }

    private func scheduleWake() {
        wakeTask?.cancel()
        wakeTask = Task { [weak self] in
            do { try await Task.sleep(for: .milliseconds(450)) } catch { return }
            guard let self, !Task.isCancelled else { return }
            self.controller.displayDidWake()
            self.refreshStatusFromHardware()
            self.refreshLive()
        }
    }

    // MARK: - Helpers

    private func friendlyMessage(for error: Error) -> String {
        if let error = error as? LogoLightError {
            switch error {
            case .cancelled:
                return "操作已取消。"
            case .unsupportedMac:
                return "这台 Mac 没有可控制的发光 Apple 标志。需要配备 PROLED XDR 显示屏的 MacBook Pro。"
            case .notApplied:
                return "系统没有应用这次更改，请再试一次。"
            default:
                return "系统没有接受这次更改：\(error.localizedDescription)"
            }
        }
        return "控制失败：\(error.localizedDescription)"
    }

    private static func clampBrightness(_ value: Double) -> Double {
        // One-percent steps keep the slider's readout and saved value tidy without giving the
        // native control dozens of tick marks.
        min(max((value * 100).rounded() / 100, 0.01), 1)
    }

    /// On the very first run, choose a slider position that gives about the same amount of
    /// light as macOS is giving the logo right now. This avoids a sudden jump when the app
    /// takes the brightness off the display's brightness mapping.
    private static func brightnessMatchingCurrentLook(using service: CoreBrightnessService?) -> Double {
        guard let state = service?.value(forKey: "LEPWMState") as? [String: Any],
              let final = (state["FinalNits"] as? NSNumber)?.doubleValue,
              let maximum = (state["MaxNitsRestriction"] as? NSNumber)?.doubleValue,
              maximum > 1,
              final > 0
        else { return 1 }
        // After Aureole applies its flat mapping, AppliedNits becomes the ambient maximum and
        // FinalNits = that maximum × the fade level. Match the daemon's current FinalNits so
        // the first-run brightness looks unchanged instead of jumping brighter or dimmer.
        let share = min(max(final / maximum, 0), 1)
        if share >= 0.995 { return 1 }
        // LogoAnimator.level(forBrightness:) = 0.02 + 0.98 * b²
        let brightness = sqrt(max(0, (share - 0.02) / 0.98))
        return clampBrightness(brightness)
    }

    #if DEBUG
    /// Used by the development-only offscreen panel renderer. It changes nothing on disk
    /// and never reaches the hardware.
    func applyPreviewState(isOn: Bool, brightness: Double, effect: LogoEffect,
                           liveGlow: Double, liveNits: Double?, shortcutAvailable: Bool = true) {
        self.isOn = isOn
        self.brightness = brightness
        self.effect = effect
        self.liveGlow = liveGlow
        self.liveNits = liveNits
        self.shortcutAvailable = shortcutAvailable
    }
    #endif
}

extension LogoEffect {
    var localizedTitle: String {
        switch self {
        case .none: "恒亮"
        case .breathe: "呼吸"
        case .pulse: "脉冲"
        case .heartbeat: "心跳"
        case .sound: "声音"
        }
    }

    var localizedDescription: String {
        switch self {
        case .none: "保持在你选择的亮度，不受屏幕亮度影响。"
        case .breathe: "像 Mac 的睡眠灯一样，缓缓明暗起伏。"
        case .pulse: "更轻快的节奏，一遍接一遍。"
        case .heartbeat: "两次短促的心跳，再安静片刻。"
        case .sound: "跟随 Mac 正在播放的声音。"
        }
    }
}
