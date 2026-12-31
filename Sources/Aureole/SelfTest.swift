#if DEBUG
import AppKit
import AureoleCore
import Foundation

/// Development-only hardware smoke test. It runs the same `AppModel` actions as the panel,
/// samples the fade level while Breathe is playing, then restores the original lighting.
/// Enable with `AUREOLE_SELF_TEST=1` in a debug build.
@MainActor
enum SelfTest {
    static func run() {
        Task { @MainActor in
            let passed = await exercise()
            NSApp.terminate(nil)
            _ = passed
        }
    }

    private static func line(_ text: String) {
        FileHandle.standardOutput.write(Data((text + "\n").utf8))
    }

    private static func readState(_ service: CoreBrightnessService) -> [String: Double] {
        let state = service.value(forKey: "LEPWMState") as? [String: Any] ?? [:]
        func number(_ key: String) -> Double {
            (state[key] as? NSNumber)?.doubleValue ?? -1
        }
        return [
            "mode": (service.value(forKey: "LEBacklightMode") as? NSNumber)?.doubleValue ?? -1,
            "factor": number("Factor"),
            "applied": number("AppliedNits"),
            "final": number("FinalNits"),
            "max": number("MaxNitsRestriction"),
            "lux": number("Lux"),
            "multiplier": number("NitsMultiplier"),
        ]
    }

    private static func mapping(_ service: CoreBrightnessService) -> [[Double]] {
        let pairs = service.value(forKey: "LEPWMBrightnessNitsMapping") as? [[NSNumber]] ?? []
        return pairs.map { $0.map(\.doubleValue) }
    }

    private static func isFlat(_ pairs: [[Double]]) -> Bool {
        guard let first = pairs.first, first.count == 2 else { return false }
        return pairs.allSatisfy { $0.count == 2 && abs($0[1] - first[1]) < 0.001 }
    }

    private static func settle(_ seconds: Double) async {
        try? await Task.sleep(for: .seconds(seconds))
    }

    private static func waitUntilIdle(_ model: AppModel) async {
        for _ in 0..<240 {
            if !model.isBusy { return }
            try? await Task.sleep(for: .milliseconds(100))
        }
    }

    private static func exercise() async -> Bool {
        guard let service = CoreBrightnessService() else {
            line("FAIL: CoreBrightnessService is unavailable")
            return false
        }
        let originalState = readState(service)
        let originalMapping = mapping(service)
        line("BEFORE \(originalState) mapping=\(originalMapping.count) pairs")

        let suiteName = "app.aureole.logo.selftest"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)

        var failures = 0
        func check(_ condition: Bool, _ label: String) {
            line("\(condition ? "PASS" : "FAIL"): \(label)")
            if !condition { failures += 1 }
        }

        let model = AppModel(defaults: defaults)
        let statusBar = StatusBarController(model: model)
        defer { withExtendedLifetime(statusBar) {} }
        check(model.isSupported, "Mac has a controllable glowing logo")
        guard model.isSupported else { return false }

        await settle(2)
        let started = readState(service)
        line("AFTER START \(started)")
        check(isFlat(mapping(service)), "flat display-to-logo mapping was applied")
        check(started["mode"] == 2, "logo is on after startup")
        check(model.liveGlow > 0.01, "live glow is being read")

        model.setBrightness(0.30)
        await settle(2)
        let dimmed = readState(service)
        line("AFTER BRIGHTNESS 30% \(dimmed)")
        check(abs((dimmed["factor"] ?? -1) - 0.1082) < 0.055,
              "brightness 30% lands near the expected fade level")

        model.chooseEffect(.breathe)
        var samples: [Double] = []
        for _ in 0..<55 {
            samples.append(readState(service)["factor"] ?? -1)
            try? await Task.sleep(for: .milliseconds(200))
        }
        let low = samples.min() ?? -1
        let high = samples.max() ?? -1
        line(String(format: "BREATHE samples low=%.3f high=%.3f", low, high))
        check(high - low > 0.05, "Breathe changes the LED fade level")
        check(high > 0.08, "Breathe peaks at about the chosen brightness")

        model.chooseEffect(.none)
        await settle(2)
        let steady = readState(service)
        line("AFTER EFFECT NONE \(steady)")
        check((steady["factor"] ?? -1) > 0.07 && (steady["factor"] ?? -1) < 0.17,
              "constant mode holds the chosen brightness")

        model.setPower(false)
        await waitUntilIdle(model)
        await settle(0.5)
        let off = readState(service)
        line("AFTER OFF \(off)")
        check(off["mode"] == 0, "switch off persists LEBacklightMode=0")
        check(!model.isOn, "model reflects off state")

        model.setPower(true)
        await waitUntilIdle(model)
        await settle(2)
        let on = readState(service)
        line("AFTER ON \(on)")
        check(on["mode"] == 2, "switch on restores LEBacklightMode=2")
        check((on["factor"] ?? -1) > 0.07, "switch on restores the chosen brightness")

        // Leave the setting exactly as we found it (it is on on this Mac), then return the
        // mapping and fade factor to Apple's automatic behaviour.
        if originalState["mode"] == 0, model.isOn {
            model.setPower(false)
            await waitUntilIdle(model)
        }
        model.prepareToQuit()
        await settle(1.5)

        let restored = readState(service)
        let restoredMapping = mapping(service)
        line("AFTER RESTORE \(restored)")
        check(!isFlat(restoredMapping), "original display brightness mapping was restored")
        check(restoredMapping == originalMapping, "the exact original mapping is back")
        line("RESULT failures=\(failures)")

        return failures == 0
    }
}
#endif
