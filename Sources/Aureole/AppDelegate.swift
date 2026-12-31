import AppKit
import AureoleCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var model: AppModel!
    private var statusBar: StatusBarController!
    private var hotKey: GlobalHotKey?

    func applicationDidFinishLaunching(_ notification: Notification) {
        #if DEBUG
        if ProcessInfo.processInfo.environment["AUREOLE_SELF_TEST"] != nil {
            SelfTest.run()
            return
        }
        if let path = ProcessInfo.processInfo.environment["AUREOLE_RENDER_PANEL"] {
            PanelRenderer.renderAll(to: URL(fileURLWithPath: path))
            NSApp.terminate(nil)
            return
        }
        #endif

        model = AppModel()
        statusBar = StatusBarController(model: model)
        model.onWillShowPasswordPrompt = { [weak self] in
            self?.statusBar.closePanel()
        }

        hotKey = GlobalHotKey { [weak model] in
            Task { @MainActor in
                model?.togglePower()
            }
        }
        model.setShortcutAvailable(hotKey != nil)

        let environment = ProcessInfo.processInfo.environment
        let firstLaunch = !UserDefaults.standard.bool(forKey: AppModel.DefaultsKey.openedPanelOnce)
        if environment["AUREOLE_OPEN_PANEL"] != nil || firstLaunch {
            if firstLaunch {
                UserDefaults.standard.set(true, forKey: AppModel.DefaultsKey.openedPanelOnce)
            }
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(450))
                self?.statusBar.openPanel()
            }
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(80))
            self?.statusBar.openPanel()
        }
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        model?.prepareToQuit()
    }
}
