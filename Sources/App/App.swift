// Lancement, fenêtres et menus.
import AppKit
import Combine
import SwiftUI

@MainActor
enum Windows {
    static var main: NSWindow?
    private static var settingsWindow: NSWindow?
    private static var faqWindow: NSWindow?
    /// Essais en arrière-plan (--silent) : aucune fenêtre ne passe devant.
    static let silent = CommandLine.arguments.contains("--silent")

    static func capture(titled screen: String?, to file: URL) {
        let window = screen == nil ? main : NSApp.windows.last { $0 !== main && $0.isVisible && $0.styleMask.contains(.titled) }
        guard let view = window?.contentView?.superview,
              let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(view.bounds.width) * 2, pixelsHigh: Int(view.bounds.height) * 2,
                                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                           bytesPerRow: 0, bitsPerPixel: 0) else { return }
        image.size = view.bounds.size
        view.cacheDisplay(in: view.bounds, to: image)
        try? image.representation(using: .png, properties: [:])?.write(to: file)
    }

    static func present(_ window: NSWindow) {
        if !window.isVisible { center(window) }
        if silent { window.orderBack(nil) } else { window.makeKeyAndOrderFront(nil); NSApp.activate() }
    }

    private static func center(_ w: NSWindow) {
        if let host = main, host !== w, host.isVisible {
            let f = host.frame
            w.setFrameOrigin(NSPoint(x: f.midX - w.frame.width / 2, y: f.midY - w.frame.height / 2))
            return
        }
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main ?? NSScreen.screens[0]
        let v = screen.visibleFrame
        w.setFrameOrigin(NSPoint(x: v.midX - w.frame.width / 2, y: v.midY - w.frame.height / 2))
    }

    static func showMain() {
        if main == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1160, height: 720),
                             styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
            w.title = "mKVMP4"
            w.titleVisibility = .hidden
            w.titlebarAppearsTransparent = true
            // Barre d'outils vide : boutons de fenêtre sur l'axe de l'en-tête de 52 px.
            let toolbar = NSToolbar(identifier: "main")
            w.toolbar = toolbar
            w.toolbarStyle = .unified
            w.titlebarSeparatorStyle = .none
            w.isReleasedWhenClosed = false
            w.isRestorable = false
            w.backgroundColor = NSColor(Socle.C.bg)
            let host = NSHostingView(rootView: MainView(model: .shared, prefs: .shared))
            host.sizingOptions = []
            // Le contenu occupe toute la fenêtre : sans zone réservée, rien ne passe sous la barre de titre.
            host.safeAreaRegions = []
            w.contentView = host
            w.contentMinSize = NSSize(width: 1100, height: 680)
            let visible = (NSScreen.main ?? NSScreen.screens[0]).visibleFrame
            let size = NSSize(width: min(1160, visible.width), height: min(720, visible.height))
            w.setContentSize(size)
            // La vue hôte peut ramener la fenêtre à sa taille minimale à la première mise en page.
            DispatchQueue.main.async { MainActor.assumeIsolated { w.setContentSize(size); center(w) } }
            main = w
        }
        present(main!)
    }

    private static func secondary<V: View>(_ title: String, _ view: V) -> NSWindow {
        let controller = NSHostingController(rootView: view)
        controller.sizingOptions = [.preferredContentSize]
        controller.safeAreaRegions = []
        let w = NSWindow(contentViewController: controller)
        w.styleMask = [.titled, .closable, .fullSizeContentView]
        w.title = title
        w.titleVisibility = .hidden
        w.titlebarAppearsTransparent = true
        w.isReleasedWhenClosed = false
        w.isRestorable = false
        w.backgroundColor = NSColor(Socle.C.bg)
        w.standardWindowButton(.miniaturizeButton)?.isEnabled = false
        w.standardWindowButton(.zoomButton)?.isEnabled = false
        w.setContentSize(controller.view.fittingSize)
        return w
    }

    static func settings() {
        if settingsWindow == nil { settingsWindow = secondary(L.t("set.title"), SettingsView(prefs: .shared)) }
        settingsWindow!.title = L.t("set.title")
        present(settingsWindow!)
    }

    static func faq() {
        if faqWindow == nil { faqWindow = secondary(L.t("faq.title"), FAQView(prefs: .shared)) }
        faqWindow!.title = L.t("faq.title")
        present(faqWindow!)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuItemValidation {
    private var languageWatch: AnyCancellable?
    private var quitting = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        let prefs = Prefs.shared, model = QueueModel.shared
        Socle.brand("mKVMP4", color: UI.brand)
        prefs.apply()
        let args = CommandLine.arguments
        func value(_ flag: String) -> String? { args.firstIndex(of: flag).flatMap { $0 + 1 < args.count ? args[$0 + 1] : nil } }
        // Essais : langue imposée sans toucher aux réglages enregistrés.
        if args.contains("--demo"), let code = value("--lang") { L.choice = code }
        if let screen = value("--demo") { model.loadDemo(screen) } else { model.load() }
        if let theme = value("--theme") { NSApp.appearance = NSAppearance(named: theme == "sombre" ? .darkAqua : .aqua) }
        buildMenu()
        languageWatch = prefs.$language.dropFirst().sink { _ in DispatchQueue.main.async { MainActor.assumeIsolated { self.buildMenu() } } }
        Windows.showMain()
        switch value("--open") {
        case "reglages": Windows.settings()
        case "faq": Windows.faq()
        case "apropos": About.show()
        default: break
        }
        // Essais : la fenêtre se dessine elle-même dans une image, puis l'appli se ferme.
        if model.demo, let file = value("--capture") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                MainActor.assumeIsolated { Windows.capture(titled: value("--open"), to: URL(fileURLWithPath: file)); exit(0) }
            }
        }
        let engine = UpdateEngine.shared
        engine.configure(repo: "mKVMP4", lang: { L.lang })
        engine.autoInstall = { Prefs.shared.autoInstall }
        engine.canInstall = { !QueueModel.shared.running }
        if !model.demo && Bundle.main.bundleIdentifier?.hasSuffix(".dev") != true { engine.start() }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        QueueModel.shared.add(urls.filter(\.isFileURL))
        if Windows.main != nil { Windows.showMain() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        if Windows.main?.isVisible != true { Windows.showMain() }
        return false
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        let model = QueueModel.shared
        guard model.running, !quitting else { model.saveNow(); return .terminateNow }
        let alert = NSAlert()
        alert.messageText = L.t("alert.quit.title")
        alert.informativeText = L.t("alert.quit.text")
        alert.addButton(withTitle: L.t("alert.cancel"))
        alert.addButton(withTitle: L.t("alert.quit.ok"))
        guard alert.runCenteredOnAppWindow() == .alertSecondButtonReturn else { return .terminateCancel }
        quitting = true
        model.stop()
        model.saveNow()
        // Laisse ffmpeg s'arrêter et les fichiers partiels disparaître.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { NSApp.reply(toApplicationShouldTerminate: true) }
        return .terminateLater
    }

    // MARK: Menus

    private func buildMenu() {
        let bar = NSMenu()
        func menu(_ title: String, _ items: [NSMenuItem]) -> NSMenu {
            let m = NSMenu(title: title)
            items.forEach { m.addItem($0) }
            let holder = NSMenuItem()
            holder.submenu = m
            bar.addItem(holder)
            return m
        }
        func item(_ key: String, _ action: Selector?, _ shortcut: String = "", _ mask: NSEvent.ModifierFlags = .command, own: Bool = false) -> NSMenuItem {
            let i = NSMenuItem(title: L.t(key), action: action, keyEquivalent: shortcut)
            i.keyEquivalentModifierMask = mask
            if own { i.target = self }
            return i
        }
        _ = menu("mKVMP4", [
            item("app.about", #selector(showAbout), own: true),
            item("app.update", #selector(checkUpdates), own: true),
            .separator(),
            item("app.settings", #selector(showSettings), ",", own: true),
            .separator(),
            item("app.hide", #selector(NSApplication.hide(_:)), "h"),
            item("app.hideOthers", #selector(NSApplication.hideOtherApplications(_:)), "h", [.command, .option]),
            item("app.showAll", #selector(NSApplication.unhideAllApplications(_:))),
            .separator(),
            item("app.quit", #selector(NSApplication.terminate(_:)), "q"),
        ])
        _ = menu(L.t("menu.file"), [
            item("menu.addFiles", #selector(addFiles), "o", own: true),
            item("menu.addFolder", #selector(addFolder), "o", [.command, .shift], own: true),
            .separator(),
            item("menu.closeWindow", #selector(NSWindow.performClose(_:)), "w"),
        ])
        _ = menu(L.t("menu.edit"), [
            item("menu.undo", Selector(("undo:")), "z"), .separator(),
            item("menu.cut", #selector(NSText.cut(_:)), "x"),
            item("menu.copy", #selector(NSText.copy(_:)), "c"),
            item("menu.paste", #selector(NSText.paste(_:)), "v"),
            item("menu.selectAll", #selector(NSText.selectAll(_:)), "a"),
        ])
        _ = menu(L.t("menu.queue"), [
            item("menu.convert", #selector(convert), "\r", own: true),
            item("menu.pause", #selector(pause), "p", own: true),
            item("menu.stop", #selector(stopQueue), ".", own: true),
            .separator(),
            item("tool.removeDone", #selector(removeDone), "k", own: true),
            item("menu.remove", #selector(removeSelected), "\u{8}", own: true),
        ])
        let window = menu(L.t("menu.window"), [
            item("menu.minimize", #selector(NSWindow.performMiniaturize(_:)), "m"),
            item("menu.mainWindow", #selector(showMainWindow), "0", own: true),
        ])
        let help = menu(L.t("menu.help"), [item("faq.title", #selector(showFAQ), "?", own: true)])
        NSApp.mainMenu = bar
        NSApp.windowsMenu = window
        NSApp.helpMenu = help
    }

    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        let model = QueueModel.shared
        switch item.action {
        case #selector(convert): return model.canStart
        case #selector(pause), #selector(stopQueue): return model.running
        case #selector(removeDone): return model.items.contains { $0.state.finished }
        case #selector(removeSelected): return model.selection != nil
        default: return true
        }
    }

    @objc private func showAbout() { About.show() }
    @objc private func checkUpdates() { UpdateEngine.shared.checkNow() }
    @objc private func showSettings() { Windows.settings() }
    @objc private func showFAQ() { Windows.faq() }
    @objc private func showMainWindow() { Windows.showMain() }
    @objc private func addFiles() { Windows.showMain(); QueueModel.shared.pick(folders: false) }
    @objc private func addFolder() { Windows.showMain(); QueueModel.shared.pick(folders: true) }
    @objc private func convert() { QueueModel.shared.start() }
    @objc private func pause() { QueueModel.shared.togglePause() }
    @objc private func stopQueue() { QueueModel.shared.stop() }
    @objc private func removeDone() { QueueModel.shared.removeFinished() }
    @objc private func removeSelected() { if let id = QueueModel.shared.selection { QueueModel.shared.remove(id) } }
}

@main
enum Main {
    @MainActor static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        app.run()
    }
}
