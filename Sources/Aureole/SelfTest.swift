#if DEBUG
import AppKit
import AureoleCore
import Foundation

#if DEBUG
/// A permission-free stand-in used by the smoke test to drive the Music integration.
@MainActor
private final class FakeSoundSource: SoundLevelSource {
    var loudness: Double = 0
    private(set) var isStarted = false

    func start() throws { isStarted = true }

    func stop() {
        isStarted = false
        loudness = 0
    }
}
#endif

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

        // The audio tap itself needs the user's permission, so the smoke test only exercises
        // the pure loudness meter and follower here. The source's availability is checked below.
        var meter = LoudnessMeter()
        meter.add(rms: 0.2, seconds: 0.05)
        let loud = meter.loudness
        meter.add(rms: 0, seconds: 1)
        check(loud > 0.9, "music meter responds to a loud sample")
        check(meter.loudness < 0.01, "music meter falls to silence")
        var follower = SoundFollower()
        let musicPeak = follower.level(forLoudness: 0.8, peak: 0.5)
        check(abs(musicPeak - 0.32) < 0.0001, "music follower scales loudness to the chosen peak")
        check(follower.decide(now: 0, target: musicPeak)
                == .move(up: true, target: musicPeak, time: follower.riseTime),
              "music follower rises on a loud sound")

        let model = AppModel(defaults: defaults)
        let statusBar = StatusBarController(model: model)
        defer { withExtendedLifetime(statusBar) {} }
        check(model.isSupported, "Mac has a controllable glowing logo")
        check(model.controller.canFollowSound, "system-audio source is available on this macOS")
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

        // Integration test for the Music effect without asking macOS for the real audio
        // permission: a fake source feeds loudness, and the real logo must follow.
        let fake = FakeSoundSource()
        let musicDefaultsName = "app.aureole.logo.selftest.sound"
        let musicDefaults = UserDefaults(suiteName: musicDefaultsName)!
        musicDefaults.removePersistentDomain(forName: musicDefaultsName)
        let musicModel = AppModel(controller: .live(soundSource: fake), defaults: musicDefaults)
        check(musicModel.controller.canFollowSound, "music controller has an audio source")
        await settle(1.5)
        musicModel.setBrightness(0.5)
        musicModel.chooseEffect(.sound)
        check(musicModel.effect == .sound, "music effect stays selected with a working source")
        check(fake.isStarted, "music effect starts its audio source")
        await settle(2)
        let quiet = readState(service)["factor"] ?? -1
        fake.loudness = 1
        await settle(2)
        let loudFactor = readState(service)["factor"] ?? -1
        fake.loudness = 0
        await settle(2)
        let quietAgain = readState(service)["factor"] ?? -1
        line(String(format: "MUSIC factors quiet=%.3f loud=%.3f quietAgain=%.3f",
                    quiet, loudFactor, quietAgain))
        check(loudFactor - quiet > 0.08, "music follows loudness: the logo rises")
        check(loudFactor > 0.18, "loud sound reaches the chosen peak")
        check(quietAgain < loudFactor - 0.08, "music falls back when the sound is silent")
        musicModel.chooseEffect(.none)
        await settle(1)
        musicModel.prepareToQuit()
        await settle(1.5)
        let afterMusic = readState(service)
        let afterMusicMapping = mapping(service)
        line("AFTER MUSIC TEST RESTORE \(afterMusic)")
        check(!isFlat(afterMusicMapping), "display mapping is restored after the music test")
        check(afterMusicMapping == originalMapping, "exact original mapping is restored after music test")
        line("RESULT failures=\(failures)")

        return failures == 0
    }
}
#endif
