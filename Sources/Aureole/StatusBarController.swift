import AppKit
import AureoleCore
import Combine
import SwiftUI

/// Owns the status item and the SwiftUI popover that hangs from it.
@MainActor
final class StatusBarController: NSObject, NSPopoverDelegate {
    private let model: AppModel
    private let statusItem: NSStatusItem
    private let popover = NSPopover()
    private var cancellables: Set<AnyCancellable> = []

    init(model: AppModel) {
        self.model = model
        self.statusItem = NSStatusBar.system.statusItem(withLength: 27)
        super.init()

        let hosting = NSHostingController(rootView: PopoverView(model: model))
        hosting.sizingOptions = [.preferredContentSize]
        popover.contentViewController = hosting
        popover.contentSize = NSSize(width: Theme.panelWidth, height: Theme.panelHeight)
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self

        if let button = statusItem.button {
            button.target = self
            button.action = #selector(statusItemClicked(_:))
            button.sendAction(on: [.leftMouseDown, .rightMouseDown])
            button.imagePosition = .imageOnly
            button.toolTip = "Aureole · 标志光控制"
            button.setAccessibilityLabel("Aureole 标志光")
        }
        updateIcon()

        Publishers.CombineLatest(model.$isOn, model.$effect)
            .receive(on: RunLoop.main)
            .sink { [weak self] _, _ in
                DispatchQueue.main.async {
                    MainActor.assumeIsolated { self?.updateIcon() }
                }
            }
            .store(in: &cancellables)
    }

    var isPanelShown: Bool { popover.isShown }

    func openPanel() {
        guard let button = statusItem.button, !popover.isShown else { return }
        model.panelDidOpen()
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    }

    func closePanel() {
        guard popover.isShown else { return }
        popover.performClose(nil)
    }

    func togglePanel() {
        if popover.isShown {
            closePanel()
        } else {
            openPanel()
        }
    }

    @objc private func statusItemClicked(_ sender: NSStatusBarButton) {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseDown {
            showContextMenu()
        } else if event?.modifierFlags.contains(.option) == true {
            model.togglePower()
        } else {
            togglePanel()
        }
    }

    private func showContextMenu() {
        guard let button = statusItem.button else { return }
        let menu = NSMenu()
        let openItem = NSMenuItem(title: "打开 Aureole", action: #selector(openFromMenu), keyEquivalent: "")
        openItem.target = self
        menu.addItem(openItem)

        let toggleItem = NSMenuItem(
            title: model.isOn ? "关闭标志光" : "打开标志光",
            action: #selector(toggleFromMenu),
            keyEquivalent: ""
        )
        toggleItem.target = self
        menu.addItem(toggleItem)
        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "退出并恢复自动调节", action: #selector(quitFromMenu), keyEquivalent: "")
        quitItem.target = self
        menu.addItem(quitItem)

        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height + 3), in: button)
    }

    @objc private func openFromMenu() { openPanel() }
    @objc private func toggleFromMenu() { model.togglePower() }
    @objc private func quitFromMenu() { NSApp.terminate(nil) }

    func popoverDidClose(_ notification: Notification) {
        model.panelDidClose()
    }

    private func updateIcon() {
        guard let button = statusItem.button else { return }
        let configuration = NSImage.SymbolConfiguration(pointSize: 15.5, weight: .medium)
        let image = NSImage(systemSymbolName: "apple.logo", accessibilityDescription: "Aureole")
            ?? NSImage(systemSymbolName: "lightbulb", accessibilityDescription: "Aureole")
        let configured = image?.withSymbolConfiguration(configuration)
        configured?.isTemplate = true
        button.image = configured
        button.imagePosition = .imageOnly
        button.appearsDisabled = !model.isOn
        button.contentTintColor = model.isOn ? NSColor.controlAccentColor : nil
        button.toolTip = model.isOn
            ? "Aureole · 标志光已点亮（\(model.effect.localizedTitle)）"
            : "Aureole · 标志光已关闭"
        button.setAccessibilityLabel(model.isOn ? "Aureole，标志光已点亮" : "Aureole，标志光已关闭")
    }
}
