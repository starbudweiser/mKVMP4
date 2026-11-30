// Réglages de l'appli (UserDefaults).
import AppKit
import SwiftUI

enum Appearance: String, CaseIterable { case sand, dark, auto }

@MainActor
final class Prefs: ObservableObject {
    static let shared = Prefs()
    private let d = UserDefaults.standard

    @Published var options: Options { didSet { d.set(try? JSONEncoder().encode(options), forKey: "options") } }
    @Published var destination: String { didSet { d.set(destination, forKey: "destination") } }   // vide : à côté de la source
    @Published var parallel: Int { didSet { d.set(parallel, forKey: "parallel") } }
    @Published var trashSource: Bool { didSet { d.set(trashSource, forKey: "trashSource") } }
    @Published var language: String { didSet { d.set(language, forKey: "language"); L.choice = language } }
    @Published var appearance: Appearance { didSet { d.set(appearance.rawValue, forKey: "appearance"); apply() } }
    @Published var notify: Bool { didSet { d.set(notify, forKey: "notify") } }
    @Published var keepAwake: Bool { didSet { d.set(keepAwake, forKey: "keepAwake") } }
    @Published var exists: ExistsPolicy { didSet { d.set(exists.rawValue, forKey: "exists") } }
    @Published var keepDates: Bool { didSet { d.set(keepDates, forKey: "keepDates") } }
    @Published var autoStart: Bool { didSet { d.set(autoStart, forKey: "autoStart") } }
    @Published var autoInstall: Bool { didSet { d.set(autoInstall, forKey: "updater.autoInstall") } }

    private init() {
        func flag(_ key: String, _ fallback: Bool) -> Bool { UserDefaults.standard.object(forKey: key) as? Bool ?? fallback }
        options = UserDefaults.standard.data(forKey: "options").flatMap { try? JSONDecoder().decode(Options.self, from: $0) } ?? Options()
        destination = d.string(forKey: "destination") ?? ""
        parallel = min(max(d.object(forKey: "parallel") as? Int ?? 2, 1), 8)
        trashSource = flag("trashSource", false)
        language = d.string(forKey: "language") ?? "auto"
        appearance = Appearance(rawValue: d.string(forKey: "appearance") ?? "") ?? .sand
        notify = flag("notify", true)
        keepAwake = flag("keepAwake", true)
        exists = ExistsPolicy(rawValue: d.string(forKey: "exists") ?? "") ?? .number
        keepDates = flag("keepDates", true)
        autoStart = flag("autoStart", false)
        autoInstall = flag("updater.autoInstall", true)
        L.choice = language
    }

    func apply() {
        switch appearance {
        case .sand: NSApp.appearance = NSAppearance(named: .aqua)
        case .dark: NSApp.appearance = NSAppearance(named: .darkAqua)
        case .auto: NSApp.appearance = nil
        }
    }

    func chooseDestination() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url { destination = url.path }
    }
}
