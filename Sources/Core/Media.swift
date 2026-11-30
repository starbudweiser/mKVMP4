// Lecture d'un fichier vidéo avec ffprobe.
import Foundation

enum TrackKind: String, Codable { case video, audio, subtitle, other }

struct Track: Codable, Equatable {
    var index: Int
    var kind: TrackKind
    var codec: String
    var channels: Int = 0
    var sampleRate: Int = 0
    var width: Int = 0
    var height: Int = 0
    var fps: Double = 0
    var bitRate: Int = 0
    var language: String = ""
    var isDefault = false
    var isForced = false
    var duration: Double = 0
}

struct MediaInfo: Codable, Equatable {
    var tracks: [Track]
    var chapters: Int
    var duration: Double
    var size: Int64

    var video: Track? { tracks.first { $0.kind == .video } }
    var audio: [Track] { tracks.filter { $0.kind == .audio } }
    var subtitles: [Track] { tracks.filter { $0.kind == .subtitle } }

    /// Durée de la vidéo : celle de la piste si ffprobe la donne, sinon celle du fichier.
    var videoDuration: Double {
        guard let v = video, v.duration > 0 else { return duration }
        return duration > 0 ? min(v.duration, duration) : v.duration
    }

    static func parse(_ data: Data) -> MediaInfo? {
        guard let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let streams = root["streams"] as? [[String: Any]], !streams.isEmpty else { return nil }
        let format = root["format"] as? [String: Any] ?? [:]
        func int(_ v: Any?) -> Int { (v as? Int) ?? Int(v as? String ?? "") ?? 0 }
        func double(_ v: Any?) -> Double { (v as? Double) ?? Double(v as? String ?? "") ?? 0 }
        var tracks: [Track] = []
        for s in streams {
            let disposition = s["disposition"] as? [String: Any] ?? [:]
            var tags: [String: String] = [:]
            for (k, v) in s["tags"] as? [String: Any] ?? [:] { tags[k.lowercased()] = v as? String }
            var kind = TrackKind(rawValue: s["codec_type"] as? String ?? "") ?? .other
            // Jaquettes et pièces jointes : pas des pistes vidéo.
            if int(disposition["attached_pic"]) == 1 { kind = .other }
            var t = Track(index: int(s["index"]), kind: kind, codec: s["codec_name"] as? String ?? "")
            t.channels = int(s["channels"])
            t.sampleRate = int(s["sample_rate"])
            t.width = int(s["width"])
            t.height = int(s["height"])
            let rate = (s["avg_frame_rate"] as? String ?? "").split(separator: "/").compactMap { Double($0) }
            if rate.count == 2, rate[1] > 0 { t.fps = rate[0] / rate[1] }
            t.bitRate = int(s["bit_rate"]) > 0 ? int(s["bit_rate"]) : int(tags["bps"] ?? tags["bps-eng"])
            t.language = tags["language"] == "und" ? "" : (tags["language"] ?? "")
            t.isDefault = int(disposition["default"]) == 1
            t.isForced = int(disposition["forced"]) == 1
            t.duration = double(s["duration"])
            if t.duration == 0, let text = tags["duration"] ?? tags["duration-eng"] { t.duration = seconds(text) }
            tracks.append(t)
        }
        return MediaInfo(tracks: tracks, chapters: (root["chapters"] as? [Any])?.count ?? 0,
                         duration: double(format["duration"]), size: Int64(double(format["size"])))
    }

    /// « 01:02:03.500000000 » → secondes.
    static func seconds(_ text: String) -> Double {
        let p = text.split(separator: ":").compactMap { Double($0) }
        return p.count == 3 ? p[0] * 3600 + p[1] * 60 + p[2] : 0
    }
}

struct Tools {
    var ffmpeg: URL
    var ffprobe: URL

    /// Rien de l'environnement de l'utilisateur n'est transmis aux programmes lancés.
    static let environment = ["LANG": "en_US.UTF-8", "LC_ALL": "en_US.UTF-8", "PATH": "/usr/bin:/bin", "TMPDIR": NSTemporaryDirectory()]

    /// Programmes embarqués dans l'appli (Contents/Helpers).
    static var bundled: Tools {
        let dir = Bundle.main.bundleURL.appendingPathComponent("Contents/Helpers")
        return Tools(ffmpeg: dir.appendingPathComponent("ffmpeg"), ffprobe: dir.appendingPathComponent("ffprobe"))
    }

    func probe(_ url: URL) -> MediaInfo? {
        let p = Process()
        p.executableURL = ffprobe
        p.environment = Self.environment
        p.arguments = ["-v", "error", "-protocol_whitelist", "file", "-print_format", "json", "-show_format", "-show_streams", "-show_chapters", "file:" + url.path]
        let out = Pipe()
        p.standardOutput = out
        p.standardError = FileHandle.nullDevice
        guard (try? p.run()) != nil else { return nil }
        // Un fichier piégé ne doit pas bloquer la file.
        let timeout = DispatchWorkItem { if p.isRunning { p.terminate() } }
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 120, execute: timeout)
        let data = out.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        timeout.cancel()
        return p.terminationStatus == 0 ? MediaInfo.parse(data) : nil
    }
}
