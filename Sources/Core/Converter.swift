// Une conversion complète : ffmpeg dans un fichier partiel, contrôle, renommage.
import Foundation

enum ExistsPolicy: String, Codable, CaseIterable { case number, skip }

enum FailReason: Codable, Equatable {
    case unreadable, incomplete, noSpace, noVideo, destination
    case videoRefused(String)
    case other(String)
}

struct Success: Equatable {
    var output: URL
    var size: Int64
    var seconds: Double
    var subtitleFiles: [URL]
}

enum Outcome: Equatable {
    case success(Success)
    case skipped(URL)
    case failure(FailReason)
    case cancelled
}

/// Commande d'une conversion en cours : pause, reprise, arrêt.
final class Control: @unchecked Sendable {
    private let lock = NSLock()
    private var process: Process?
    private var paused = false
    private var stopped = false
    private var pausedSince: Date?
    private var pausedBefore = 0.0

    var isCancelled: Bool { lock.withLock { stopped } }
    /// Temps passé en pause, à retirer pour mesurer la vitesse.
    var pausedSeconds: Double { lock.withLock { pausedBefore + (pausedSince.map { Date().timeIntervalSince($0) } ?? 0) } }

    func attach(_ p: Process) {
        lock.withLock {
            process = p
            if stopped { kill(p.processIdentifier, SIGKILL) } else if paused { kill(p.processIdentifier, SIGSTOP) }
        }
    }

    func detach() { lock.withLock { process = nil } }

    func pause() {
        lock.withLock {
            paused = true
            if pausedSince == nil { pausedSince = Date() }
            if let p = process, p.isRunning { kill(p.processIdentifier, SIGSTOP) }
        }
    }
    func resume() {
        lock.withLock {
            paused = false
            if let since = pausedSince { pausedBefore += Date().timeIntervalSince(since); pausedSince = nil }
            if let p = process, p.isRunning { kill(p.processIdentifier, SIGCONT) }
        }
    }
    /// Arrêt immédiat : sur SIGTERM, ffmpeg 8.0 traite tout le reste du fichier avant de sortir.
    /// Le fichier partiel est supprimé de toute façon.
    func cancel() {
        lock.withLock {
            stopped = true
            if let p = process, p.isRunning { kill(p.processIdentifier, SIGKILL) }
        }
    }
}

/// Noms de sortie déjà pris par une conversion en cours (deux MKV de même nom vers un même dossier).
final class NameReserver: @unchecked Sendable {
    private let lock = NSLock()
    private var taken: Set<String> = []

    /// Premier nom libre « Film.mp4 », « Film (2).mp4 »… ; nil si la règle est d'ignorer un fichier existant.
    func reserve(folder: URL, base: String, policy: ExistsPolicy) -> URL? {
        lock.withLock {
            var n = 1
            while true {
                let url = folder.appendingPathComponent(n == 1 ? "\(base).mp4" : "\(base) (\(n)).mp4")
                let exists = FileManager.default.fileExists(atPath: url.path)
                if !exists && !taken.contains(url.path.lowercased()) { taken.insert(url.path.lowercased()); return url }
                if policy == .skip { return nil }
                n += 1
            }
        }
    }

    func release(_ url: URL) { _ = lock.withLock { taken.remove(url.path.lowercased()) } }
}

struct Converter {
    var tools: Tools
    var names = NameReserver()

    static func freeSpace(_ folder: URL) -> Int64? {
        let values = try? folder.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeAvailableCapacityKey])
        if let v = values?.volumeAvailableCapacityForImportantUsage, v > 0 { return v }
        return values?.volumeAvailableCapacity.map(Int64.init)
    }

    /// Bloque le fil appelant jusqu'à la fin : à lancer hors du fil principal.
    func convert(_ source: URL, info: MediaInfo, options: Options, folder: URL, policy: ExistsPolicy, keepDates: Bool,
                 control: Control, progress: @escaping @Sendable (_ fraction: Double, _ speed: Double) -> Void) -> Outcome {
        let started = Date()
        let fm = FileManager.default
        let plan = Planner.plan(info, options)
        guard plan.hasVideo else { return .failure(.noVideo) }
        guard fm.fileExists(atPath: source.path) else { return .failure(.unreadable) }
        do { try fm.createDirectory(at: folder, withIntermediateDirectories: true) } catch { return .failure(.destination) }
        guard fm.isWritableFile(atPath: folder.path) else { return .failure(.destination) }
        let size = (try? source.resourceValues(forKeys: [.fileSizeKey]).fileSize).flatMap { $0 }.map(Int64.init) ?? info.size
        if let free = Self.freeSpace(folder), free < size + 50_000_000 { return .failure(.noSpace) }

        let base = source.deletingPathExtension().lastPathComponent
        guard let target = names.reserve(folder: folder, base: base, policy: policy) else {
            return .skipped(folder.appendingPathComponent("\(base).mp4"))
        }
        defer { names.release(target) }
        let token = UUID().uuidString
        let part = folder.appendingPathComponent(".\(token).part.mp4")
        let stem = target.deletingPathExtension().lastPathComponent
        var subtitleParts: [Int: URL] = [:]
        for p in plan.fileSubtitles { subtitleParts[p.track.index] = folder.appendingPathComponent(".\(token)-\(p.track.index).part.srt") }
        func cleanUp() {
            try? fm.removeItem(at: part)
            for u in subtitleParts.values { try? fm.removeItem(at: u) }
        }

        // Second essai avec l'encodeur AAC de ffmpeg si celui du système refuse la piste.
        var run = RunResult(status: -1, log: "")
        for encoder in plan.converts ? ["aac_at", "aac"] : ["aac_at"] {
            cleanUp()
            let args = Planner.arguments(plan, options, input: source.path, output: part.path,
                                         subtitleFiles: subtitleParts.mapValues(\.path), encoder: encoder)
            run = ffmpeg(args, duration: info.videoDuration, fps: info.video?.fps ?? 0, control: control, progress: progress)
            if control.isCancelled { cleanUp(); return .cancelled }
            if run.status == 0 { break }
        }
        if run.status != 0 { cleanUp(); return .failure(Self.reason(run.log, info: info)) }
        if run.log.contains("File ended prematurely") { cleanUp(); return .failure(.incomplete) }
        guard let result = tools.probe(part), result.video != nil else { cleanUp(); return .failure(.other(Self.lastLine(run.log))) }
        let expected = info.videoDuration
        if expected > 0, expected - result.videoDuration > max(2, expected * 0.005) { cleanUp(); return .failure(.incomplete) }

        var final = target
        if fm.fileExists(atPath: final.path) {
            guard let other = names.reserve(folder: folder, base: base, policy: .number) else { cleanUp(); return .failure(.destination) }
            final = other
        }
        do { try fm.moveItem(at: part, to: final) } catch { cleanUp(); return .failure(.destination) }
        var written: [URL] = []
        var used: Set<String> = []
        for p in plan.fileSubtitles {
            guard let from = subtitleParts[p.track.index], fm.fileExists(atPath: from.path) else { continue }
            let language = Self.safeTag(p.track.language)
            var n = 1
            var to = folder.appendingPathComponent("\(stem)\(language).srt")
            while fm.fileExists(atPath: to.path) || used.contains(to.path) {
                n += 1
                to = folder.appendingPathComponent("\(stem)\(language).\(n).srt")
            }
            used.insert(to.path)
            if (try? fm.moveItem(at: from, to: to)) != nil { written.append(to) }
        }
        cleanUp()
        if keepDates, let a = try? fm.attributesOfItem(atPath: source.path) {
            var dates: [FileAttributeKey: Any] = [:]
            dates[.creationDate] = a[.creationDate]
            dates[.modificationDate] = a[.modificationDate]
            try? fm.setAttributes(dates, ofItemAtPath: final.path)
        }
        let outSize = ((try? fm.attributesOfItem(atPath: final.path))?[.size] as? Int64) ?? 0
        return .success(Success(output: final, size: outSize, seconds: Date().timeIntervalSince(started), subtitleFiles: written))
    }

    /// La langue vient du fichier : seules des lettres, des chiffres et « - » entrent dans un nom de fichier.
    static func safeTag(_ language: String) -> String {
        let tag = String(language.filter { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-") }.prefix(12))
        return tag.isEmpty ? "" : ".\(tag)"
    }

    static func lastLine(_ log: String) -> String {
        String(log.split(separator: "\n").last.map(String.init)?.prefix(200) ?? "")
    }

    static func reason(_ log: String, info: MediaInfo) -> FailReason {
        if log.contains("No space left") { return .noSpace }
        if log.contains("Could not find tag for codec") || log.contains("not currently supported in container"), let v = info.video,
           !Planner.solidVideo.contains(v.codec) { return .videoRefused(v.codec) }
        if log.contains("File ended prematurely") || log.contains("Invalid data found") { return .incomplete }
        if log.contains("Permission denied") || log.contains("Read-only file system") { return .destination }
        return .other(lastLine(log))
    }

    private struct RunResult { var status: Int32; var log: String }

    private func ffmpeg(_ args: [String], duration: Double, fps: Double, control: Control,
                        progress: @escaping @Sendable (Double, Double) -> Void) -> RunResult {
        let p = Process()
        p.executableURL = tools.ffmpeg
        p.arguments = args
        p.environment = Tools.environment
        p.qualityOfService = .userInitiated
        let out = Pipe(), err = Pipe()
        p.standardOutput = out
        p.standardError = err
        p.standardInput = FileHandle.nullDevice
        let began = Date(), pausedAtStart = control.pausedSeconds
        do { try p.run() } catch { return RunResult(status: -1, log: error.localizedDescription) }
        control.attach(p)
        defer { control.detach() }

        // Journal : les messages importants peuvent précéder des milliers d'avertissements, on les garde à part.
        final class Log: @unchecked Sendable { var tail = ""; var flags: Set<String> = [] }
        let log = Log()
        let done = DispatchGroup()
        done.enter()
        DispatchQueue.global(qos: .utility).async {
            while true {
                let data = err.fileHandleForReading.availableData
                if data.isEmpty { break }
                let text = log.tail + String(decoding: data, as: UTF8.self)
                for mark in ["File ended prematurely", "No space left", "Could not find tag for codec"] where text.contains(mark) { log.flags.insert(mark) }
                log.tail = String(text.suffix(4000))
            }
            done.leave()
        }
        var buffer = ""
        // « out_time » suit la piste la plus en retard (un sous-titre isolé le bloque) : on compte les images vidéo.
        let frames = duration * fps
        var fraction = 0.0, speed = 0.0
        while true {
            let data = out.fileHandleForReading.availableData
            if data.isEmpty { break }
            buffer += String(decoding: data, as: UTF8.self)
            var lines = buffer.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
            buffer = lines.removeLast()
            for line in lines {
                let kv = line.split(separator: "=", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
                guard kv.count == 2 else { continue }
                switch kv[0] {
                case "frame":
                    guard frames >= 1, let n = Double(kv[1]) else { break }
                    fraction = min(n / frames, 1)
                    let active = Date().timeIntervalSince(began) - (control.pausedSeconds - pausedAtStart)
                    speed = active > 0.05 ? fraction * duration / active : 0
                case "out_time_us": if frames < 1, duration > 0, let us = Double(kv[1]) { fraction = min(max(us / 1_000_000 / duration, 0), 1) }
                case "speed": if frames < 1 { speed = Double(kv[1].replacingOccurrences(of: "x", with: "")) ?? speed }
                case "progress": progress(fraction, speed)
                default: break
                }
            }
        }
        p.waitUntilExit()
        done.wait()
        let missing = log.flags.filter { !log.tail.contains($0) }
        return RunResult(status: p.terminationStatus, log: (missing + [log.tail]).joined(separator: "\n"))
    }
}
