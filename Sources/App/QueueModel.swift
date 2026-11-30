// File d'attente : ajout, analyse, conversions en parallèle, sauvegarde.
import AppKit
import SwiftUI
@preconcurrency import UserNotifications

enum ItemState: String, Codable {
    case probing, ready, running, done, warning, failed, skipped
    var finished: Bool { self == .done || self == .warning || self == .skipped }
}

struct QueueItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var path: String
    var size: Int64
    var info: MediaInfo?
    var state = ItemState.probing
    var seconds = 0.0
    var output: String?
    var outputSize: Int64 = 0
    /// Plan réellement appliqué (fichiers convertis).
    var used: Plan?
    var failure: FailReason?
    var mkvKept = false

    var url: URL { URL(fileURLWithPath: path) }
    var name: String { url.lastPathComponent }
    /// « Films / À convertir » : les deux derniers dossiers.
    var folderLabel: String { url.deletingLastPathComponent().pathComponents.suffix(2).filter { $0 != "/" }.joined(separator: " / ") }
}

enum QueueFilter: CaseIterable { case all, pending, done, check }

/// Avancement d'une conversion, hors de la liste : un pas de progression ne redessine que sa ligne.
@MainActor
final class LiveProgress: ObservableObject {
    @Published var fraction = 0.0
    @Published var speed = 0.0
}

@MainActor
final class QueueModel: ObservableObject {
    static let shared = QueueModel()
    let prefs = Prefs.shared

    @Published var items: [QueueItem] = []
    @Published var filter = QueueFilter.all
    @Published var selection: UUID?
    @Published private(set) var running = false
    @Published private(set) var paused = false
    /// Espace libre sur le disque de destination du premier fichier en attente.
    @Published var freeSpace: Int64?

    private var controls: [UUID: Control] = [:]
    private(set) var live: [UUID: LiveProgress] = [:]
    private let converter = Converter(tools: .bundled)
    private var probeQueue: [UUID] = []
    private var probes = 0
    private var batch: Set<UUID> = []
    private var activeSince: Date?
    private var activeBefore = 0.0
    private var activity: NSObjectProtocol?
    private var saveWork: DispatchWorkItem?
    /// Écran d'essai (--demo) : rien n'est lu ni écrit.
    var demo = false

    private static var storeURL: URL {
        let name = Bundle.main.infoDictionary?["CFBundleName"] as? String ?? "mKVMP4"
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent(name)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("queue.json")
    }

    func load() {
        guard !demo, let data = try? Data(contentsOf: Self.storeURL), var saved = try? JSONDecoder().decode([QueueItem].self, from: data) else { return }
        for i in saved.indices where saved[i].state == .running { saved[i].state = .ready }
        items = saved
        for item in items where item.state == .probing { probeQueue.append(item.id) }
        pumpProbes()
        updateFreeSpace()
    }

    func save() {
        guard !demo else { return }
        let snapshot = items, url = Self.storeURL
        Self.writer.async { Self.write(snapshot, to: url) }
    }

    /// À la fermeture : écriture immédiate.
    func saveNow() {
        guard !demo else { return }
        let snapshot = items, url = Self.storeURL
        Self.writer.sync { Self.write(snapshot, to: url) }
    }

    private nonisolated static let writer = DispatchQueue(label: "mkvmp4.store", qos: .utility)

    private nonisolated static func write(_ items: [QueueItem], to url: URL) {
        guard let data = try? JSONEncoder().encode(items), (try? data.write(to: url, options: .atomic)) != nil else { return }
        try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }

    private func saveSoon() {
        saveWork?.cancel()
        let work = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { self?.save() } }
        saveWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: work)
    }

    // MARK: Contenu

    func filtered(_ f: QueueFilter) -> [QueueItem] { f == .all ? items : items.filter { matches($0, f) } }

    func matches(_ item: QueueItem, _ f: QueueFilter) -> Bool {
        switch f {
        case .all: true
        case .pending: item.state == .ready || item.state == .running || item.state == .probing
        case .done: item.state.finished
        case .check: item.state == .failed || item.state == .warning || (item.state == .ready && !reservations(item).isEmpty)
        }
    }

    var selected: QueueItem? { items.first { $0.id == selection } }

    func plan(_ item: QueueItem) -> Plan? {
        if let used = item.used { return used }
        return item.info.map { Planner.plan($0, prefs.options) }
    }

    func reservations(_ item: QueueItem) -> [Reservation] { plan(item)?.reservations ?? [] }

    // MARK: Ajout

    func add(_ urls: [URL]) {
        let known = Set(items.map(\.path))
        Task {
            let found = await Task.detached { Self.collect(urls) }.value
            var added = known
            var new: [QueueItem] = []
            for (path, size) in found where !added.contains(path) {
                added.insert(path)
                new.append(QueueItem(path: path, size: size))
            }
            guard !new.isEmpty else { return }
            items += new
            probeQueue += new.map(\.id)
            if running { batch.formUnion(new.map(\.id)) }
            pumpProbes()
            saveSoon()
        }
    }

    nonisolated static func collect(_ urls: [URL]) -> [(String, Int64)] {
        var out: [(String, Int64)] = []
        func add(_ url: URL) {
            guard url.pathExtension.lowercased() == "mkv" else { return }
            let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize).flatMap { $0 } ?? 0
            out.append((url.standardizedFileURL.path, Int64(size)))
        }
        for url in urls {
            var isDir: ObjCBool = false
            guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir) else { continue }
            if !isDir.boolValue { add(url); continue }
            let walker = FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.fileSizeKey], options: [.skipsHiddenFiles, .skipsPackageDescendants])
            var inside: [URL] = []
            while let file = walker?.nextObject() as? URL { inside.append(file) }
            for file in inside.sorted(by: { $0.path.localizedStandardCompare($1.path) == .orderedAscending }) { add(file) }
        }
        return out
    }

    private func pumpProbes() {
        while probes < 4, !probeQueue.isEmpty {
            let id = probeQueue.removeFirst()
            guard let item = items.first(where: { $0.id == id }) else { continue }
            probes += 1
            let url = item.url
            let tools = converter.tools
            Task {
                // ffprobe attend son résultat : hors des fils de Swift concurrency.
                let info = await withCheckedContinuation { done in
                    DispatchQueue.global(qos: .utility).async { done.resume(returning: tools.probe(url)) }
                }
                probes -= 1
                if let i = items.firstIndex(where: { $0.id == id }), items[i].state == .probing {
                    items[i].info = info
                    if info == nil { items[i].state = .failed; items[i].failure = .unreadable } else { items[i].state = .ready }
                }
                pumpProbes()
                if probes == 0 && probeQueue.isEmpty {
                    updateFreeSpace()
                    saveSoon()
                    if prefs.autoStart && !running && items.contains(where: { $0.state == .ready }) { start() }
                }
                pump()
            }
        }
    }

    private func folder(_ item: QueueItem) -> URL {
        prefs.destination.isEmpty ? item.url.deletingLastPathComponent() : URL(fileURLWithPath: prefs.destination)
    }

    func updateFreeSpace() {
        guard let item = items.first(where: { $0.state == .ready }) else { freeSpace = nil; return }
        freeSpace = Converter.freeSpace(folder(item))
    }

    // MARK: Conversion

    var canStart: Bool { !running && items.contains { $0.state == .ready || $0.state == .probing } }

    func start() {
        guard canStart else { return }
        // Place nécessaire, disque par disque.
        var needed: [String: (need: Int64, free: Int64)] = [:]
        for item in items where item.state == .ready {
            let f = folder(item)
            let volume = (try? f.resourceValues(forKeys: [.volumeNameKey]).volumeName) ?? f.path
            if needed[volume] == nil { needed[volume] = (0, Converter.freeSpace(f) ?? .max) }
            needed[volume]!.need += item.size
        }
        if let short = needed.first(where: { $0.value.need > $0.value.free }) {
            let alert = NSAlert()
            alert.messageText = L.t("alert.space.title")
            alert.informativeText = L.t("alert.space.text", Format.size(short.value.need), short.key, Format.size(short.value.free))
            alert.addButton(withTitle: L.t("alert.cancel"))
            alert.addButton(withTitle: L.t("alert.space.go"))
            if alert.runCenteredOnAppWindow() == .alertFirstButtonReturn { return }
        }
        running = true
        paused = false
        batch = Set(items.filter { $0.state == .ready || $0.state == .probing }.map(\.id))
        activeSince = Date()
        activeBefore = 0
        if prefs.keepAwake {
            activity = ProcessInfo.processInfo.beginActivity(options: [.userInitiated, .idleSystemSleepDisabled], reason: "conversion")
        }
        pump()
    }

    private func pump() {
        guard running, !paused else { return }
        while controls.count < prefs.parallel, let i = items.firstIndex(where: { $0.state == .ready && batch.contains($0.id) }) {
            convert(i)
        }
        if controls.isEmpty && !items.contains(where: { batch.contains($0.id) && ($0.state == .ready || $0.state == .probing) }) { finish() }
    }

    private func convert(_ index: Int) {
        guard let info = items[index].info else { return }
        items[index].state = .running
        items[index].used = nil
        items[index].failure = nil
        let id = items[index].id
        let source = items[index].url
        let target = folder(items[index])
        let options = prefs.options, policy = prefs.exists, dates = prefs.keepDates, trash = prefs.trashSource
        let control = Control()
        controls[id] = control
        live[id] = LiveProgress()
        let converter = self.converter
        DispatchQueue.global(qos: .userInitiated).async {
            let outcome = converter.convert(source, info: info, options: options, folder: target, policy: policy, keepDates: dates, control: control) { fraction, speed in
                Task { @MainActor in QueueModel.shared.progress(id, fraction, speed) }
            }
            let plan = Planner.plan(info, options)
            Task { @MainActor in QueueModel.shared.ended(id, control, outcome, plan, trash: trash) }
        }
    }

    private func progress(_ id: UUID, _ fraction: Double, _ speed: Double) {
        guard !paused, let step = live[id] else { return }
        step.fraction = fraction
        step.speed = speed
    }

    private func ended(_ id: UUID, _ control: Control, _ outcome: Outcome, _ plan: Plan, trash: Bool) {
        // Une conversion arrêtée puis relancée n'efface pas la nouvelle.
        guard controls[id] === control else { return }
        controls[id] = nil
        live[id] = nil
        if let i = items.firstIndex(where: { $0.id == id }) {
            switch outcome {
            case .success(let r):
                items[i].used = plan
                items[i].output = r.output.path
                items[i].outputSize = r.size
                items[i].seconds = r.seconds
                items[i].state = plan.reservations.isEmpty ? .done : .warning
                if trash {
                    // Fichier modifié pendant la conversion (copie en cours) : on n'y touche pas.
                    let now = (try? items[i].url.resourceValues(forKeys: [.fileSizeKey]).fileSize).flatMap { $0 }.map(Int64.init)
                    if plan.losesTracks || now != items[i].size { items[i].mkvKept = true }
                    else { try? FileManager.default.trashItem(at: items[i].url, resultingItemURL: nil) }
                }
            case .skipped(let url):
                items[i].output = url.path
                items[i].state = .skipped
            case .failure(let why):
                items[i].failure = why
                items[i].state = .failed
            case .cancelled:
                items[i].state = .ready
            }
        }
        saveSoon()
        updateFreeSpace()
        pump()
    }

    func togglePause() {
        guard running else { return }
        paused.toggle()
        if paused {
            activeBefore += Date().timeIntervalSince(activeSince ?? Date())
            activeSince = nil
            controls.values.forEach { $0.pause() }
        } else {
            activeSince = Date()
            controls.values.forEach { $0.resume() }
            pump()
        }
    }

    func stop() {
        guard running else { return }
        running = false
        paused = false
        batch = []
        for (id, control) in controls {
            control.cancel()
            if let i = items.firstIndex(where: { $0.id == id }) { items[i].state = .ready }
        }
        controls = [:]
        live = [:]
        endActivity()
        saveSoon()
    }

    private func finish() {
        let mine = items.filter { batch.contains($0.id) }
        running = false
        paused = false
        batch = []
        endActivity()
        save()
        guard prefs.notify, !mine.isEmpty, Bundle.main.bundleIdentifier != nil else { return }
        let ok = mine.filter { $0.state.finished }.count
        let text = L.t("foot.finished", ok, mine.count - ok + mine.filter { $0.state == .warning }.count)
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = L.t("notify.title")
            content.body = text
            center.add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
        }
    }

    private func endActivity() {
        if let activity { ProcessInfo.processInfo.endActivity(activity) }
        activity = nil
    }

    /// Avancement de la série en cours : fichiers finis, total, part des octets, secondes restantes, octets par seconde.
    var batchProgress: (done: Int, total: Int, fraction: Double, eta: Double?, rate: Double) {
        let mine = items.filter { batch.contains($0.id) }
        let total = mine.reduce(0.0) { $0 + Double($1.size) }
        var processed = 0.0, done = 0
        for item in mine {
            switch item.state {
            case .ready, .probing: break
            case .running: processed += Double(item.size) * (live[item.id]?.fraction ?? 0)
            default: processed += Double(item.size); done += 1
            }
        }
        let elapsed = activeBefore + (activeSince.map { Date().timeIntervalSince($0) } ?? 0)
        let rate = elapsed > 1 ? processed / elapsed : 0
        return (done, mine.count, total > 0 ? processed / total : 0, rate > 0 ? (total - processed) / rate : nil, rate)
    }

    // MARK: Écrans d'essai (maquettes)

    func loadDemo(_ screen: String) {
        demo = true
        guard screen != "vide" else { return }
        func track(_ i: Int, _ kind: TrackKind, _ codec: String, _ ch: Int = 0, _ lang: String = "") -> Track {
            var t = Track(index: i, kind: kind, codec: codec)
            t.channels = ch; t.language = lang
            if kind == .video { t.width = 1920; t.height = 1080; t.fps = 25 }
            return t
        }
        let rows: [(String, String, String, Int, Double)] = [
            ("Voyage.au.Japon.2160p.mkv", "hevc", "eac3", 3, 18.4), ("Les.Carnets.de.Bord.S01E01.mkv", "h264", "ac3", 2, 2.1),
            ("Les.Carnets.de.Bord.S01E02.mkv", "h264", "ac3", 2, 2.3), ("Les.Carnets.de.Bord.S01E03.mkv", "h264", "ac3", 2, 2.2),
            ("Concert.Montreux.Live.mkv", "h264", "pcm_s24le", 1, 8.7), ("Documentaire.Les.Glaciers.mkv", "vc1", "ac3", 0, 11.2),
            ("Archive.Famille.2009.mkv", "h264", "ac3", 0, 0.7), ("Les.Carnets.de.Bord.S01E04.mkv", "h264", "ac3", 2, 2.2),
            ("Les.Carnets.de.Bord.S01E05.mkv", "h264", "ac3", 2, 2.4)]
        for (n, row) in rows.enumerated() {
            let size = Int64(row.4 * 1_000_000_000)
            var tracks = [track(0, .video, row.1), track(1, .audio, row.2, row.2 == "pcm_s24le" ? 6 : 2, "eng")]
            if n == 4 { tracks += [track(2, .audio, "ac3", 2, "fre"), track(3, .subtitle, "hdmv_pgs_subtitle", 0, "fre")] }
            else { for k in 0..<row.3 { tracks.append(track(2 + k, .subtitle, "subrip", 0, "fre")) } }
            var item = QueueItem(path: "/Volumes/Films/À convertir/" + row.0, size: size)
            item.info = MediaInfo(tracks: tracks, chapters: n == 4 ? 14 : 0, duration: 3000, size: size)
            item.state = .ready
            if screen != "pret" {
                switch n {
                case 0: item.state = .done; item.seconds = 41; item.used = plan(item)
                case 1: item.state = .done; item.seconds = 6; item.used = plan(item)
                case 2, 3:
                    item.state = .running
                    let step = LiveProgress(); step.fraction = n == 2 ? 0.62 : 0.18; step.speed = n == 2 ? 214 : 197
                    live[item.id] = step
                case 4, 5:
                    item.state = .warning
                    if n == 4 { item.output = "/Volumes/Films/À convertir/Concert.Montreux.Live.mp4"; item.outputSize = 7_900_000_000; item.used = plan(item) }
                case 6: item.state = .failed; item.failure = .incomplete
                default: break
                }
            } else if n == 6 { item.state = .failed; item.info = nil; item.failure = .incomplete }
            items.append(item)
        }
        freeSpace = 1_400_000_000_000
        if screen == "file" || screen == "detail" {
            running = true
            batch = Set(items.map(\.id))
            activeBefore = 40
            activeSince = Date()
        }
        if screen == "file" { selection = nil }
        if screen == "detail" { selection = items[4].id }
    }

    // MARK: Actions

    func retry(_ id: UUID) {
        guard let i = items.firstIndex(where: { $0.id == id }), items[i].state != .running else { return }
        items[i].used = nil
        items[i].output = nil
        items[i].failure = nil
        items[i].mkvKept = false
        if items[i].info == nil {
            items[i].state = .probing
            probeQueue.append(id)
        } else { items[i].state = .ready }
        if running { batch.insert(id) }
        pumpProbes()
        pump()
        updateFreeSpace()
        saveSoon()
    }

    func remove(_ id: UUID) {
        controls[id]?.cancel()
        controls[id] = nil
        live[id] = nil
        items.removeAll { $0.id == id }
        if selection == id { selection = nil }
        pump()
        updateFreeSpace()
        saveSoon()
    }

    func removeFinished() {
        items.removeAll { $0.state.finished }
        if selected == nil { selection = nil }
        saveSoon()
    }

    func reveal(_ item: QueueItem) {
        let output = item.output.map { URL(fileURLWithPath: $0) }
        let target = output.flatMap { FileManager.default.fileExists(atPath: $0.path) ? $0 : nil } ?? item.url
        NSWorkspace.shared.activateFileViewerSelecting([target])
    }

    func pick(folders: Bool) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = !folders
        panel.canChooseDirectories = folders
        panel.allowsMultipleSelection = true
        if !folders { panel.allowedContentTypes = [.init(filenameExtension: "mkv") ?? .movie] }
        panel.prompt = L.t("open.files")
        if panel.runModal() == .OK { add(panel.urls) }
    }
}
