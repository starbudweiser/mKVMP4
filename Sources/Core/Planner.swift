// Décide, piste par piste, de ce qui est copié, converti ou ignoré. Aucun accès au disque.
import Foundation

enum Mode: String, Codable, CaseIterable { case fast, compatible }
enum AudioChoice: String, Codable, CaseIterable { case all, first }
enum SubtitleChoice: String, Codable, CaseIterable { case embed, files, both, none }

struct Options: Codable, Equatable {
    var mode = Mode.fast
    var audio = AudioChoice.all
    var subtitles = SubtitleChoice.embed
    var keepChapters = true
    /// Réglages propres au mode Compatibilité parfaite.
    var aacBitrate = 256
    var addStereo = true
    var faststart = true
}

enum Action: String, Codable { case copy, toAAC, embed, file, embedAndFile, drop }

struct TrackPlan: Codable, Equatable {
    var track: Track
    var action: Action
    /// Une piste stéréo AAC est ajoutée avant la piste 5.1.
    var addsStereo = false
}

enum Reservation: Codable, Equatable {
    case videoCodec(String)
    case imageSubtitles(String)
    case otherSubtitles(String)
}

struct Plan: Codable, Equatable {
    var tracks: [TrackPlan]
    var reservations: [Reservation]
    var keepChapters: Bool
    /// Une piste de la source ne se retrouve pas dans ce qui est écrit : le MKV doit alors rester.
    var losesTracks: Bool { tracks.contains { $0.action == .drop } || !keepChapters }
    var hasVideo: Bool { tracks.contains { $0.track.kind == .video && $0.action != .drop } }
    var converts: Bool { tracks.contains { $0.action == .toAAC || $0.addsStereo } }
    var fileSubtitles: [TrackPlan] { tracks.filter { $0.action == .file || $0.action == .embedAndFile } }
}

enum Planner {
    /// Formats vidéo bien lus dans un MP4 ; les autres sont copiés avec une réserve.
    static let solidVideo: Set<String> = ["h264", "hevc", "mpeg4", "av1"]
    static let textSubtitles: Set<String> = ["subrip", "srt", "ass", "ssa", "webvtt", "mov_text", "text"]
    static let imageSubtitles: Set<String> = ["hdmv_pgs_subtitle", "dvd_subtitle", "dvb_subtitle", "xsub"]

    static func copiesAudio(_ codec: String, mode: Mode) -> Bool {
        switch mode {
        case .fast: ["aac", "ac3", "eac3", "mp3", "alac", "mp2"].contains(codec)
        case .compatible: codec == "aac"
        }
    }

    static func plan(_ info: MediaInfo, _ options: Options) -> Plan {
        var tracks: [TrackPlan] = []
        var reservations: [Reservation] = []
        var videoDone = false
        let firstAudio = (info.audio.first { $0.isDefault } ?? info.audio.first)?.index
        for t in info.tracks {
            switch t.kind {
            case .video:
                if videoDone { tracks.append(TrackPlan(track: t, action: .drop)); continue }
                videoDone = true
                if !solidVideo.contains(t.codec) { reservations.append(.videoCodec(t.codec)) }
                tracks.append(TrackPlan(track: t, action: .copy))
            case .audio:
                if options.audio == .first && t.index != firstAudio { tracks.append(TrackPlan(track: t, action: .drop)); continue }
                let compatible = options.mode == .compatible
                tracks.append(TrackPlan(track: t, action: copiesAudio(t.codec, mode: options.mode) ? .copy : .toAAC,
                                        addsStereo: compatible && options.addStereo && t.channels > 2))
            case .subtitle:
                var action = Action.drop
                if textSubtitles.contains(t.codec) {
                    switch options.subtitles {
                    case .embed: action = .embed
                    case .files: action = .file
                    case .both: action = .embedAndFile
                    case .none: action = .drop
                    }
                } else if options.subtitles != .none {
                    let r: Reservation = imageSubtitles.contains(t.codec) ? .imageSubtitles(t.codec) : .otherSubtitles(t.codec)
                    if !reservations.contains(r) { reservations.append(r) }
                }
                tracks.append(TrackPlan(track: t, action: action))
            case .other:
                continue
            }
        }
        return Plan(tracks: tracks, reservations: reservations, keepChapters: options.keepChapters || info.chapters == 0)
    }

    /// Débit AAC selon le nombre de canaux, à partir du débit choisi pour la stéréo.
    static func bitrate(stereo: Int, channels: Int) -> Int {
        if channels <= 1 { return stereo / 2 }
        if channels == 2 { return stereo }
        return min(stereo * 7 / 4, 512)
    }

    /// Arguments de ffmpeg. `subtitleFiles` : destination de chaque piste écrite en fichier .srt.
    static func arguments(_ plan: Plan, _ options: Options, input: String, output: String,
                          subtitleFiles: [Int: String] = [:], encoder: String = "aac_at") -> [String] {
        var a = ["-hide_banner", "-nostdin", "-y", "-loglevel", "warning", "-progress", "pipe:1", "-nostats",
                 "-protocol_whitelist", "file", "-i", "file:" + input]
        var codecs: [String] = []
        var maps: [String] = []
        var audio = 0, subtitle = 0
        // Piste par défaut : la première audio écrite.
        for p in plan.tracks where p.action != .drop {
            let source = "0:\(p.track.index)"
            switch p.track.kind {
            case .video:
                maps += ["-map", source]
                codecs += ["-c:v", "copy"]
                if p.track.codec == "hevc" { codecs += ["-tag:v", "hvc1"] }
            case .audio:
                func encode(_ n: Int, channels: Int) {
                    codecs += ["-c:a:\(n)", encoder, "-b:a:\(n)", "\(bitrate(stereo: options.mode == .compatible ? options.aacBitrate : 256, channels: channels))k",
                               "-filter:a:\(n)", "aformat=sample_rates=48000|44100|32000|24000|22050|16000:channel_layouts=\(channels <= 1 ? "mono" : channels == 2 ? "stereo" : "5.1")"]
                }
                if p.addsStereo {
                    maps += ["-map", source]
                    encode(audio, channels: 2)
                    audio += 1
                }
                maps += ["-map", source]
                if p.action == .copy { codecs += ["-c:a:\(audio)", "copy"] }
                else { encode(audio, channels: min(max(p.track.channels, 1), 6)) }
                audio += 1
            case .subtitle where p.action == .embed || p.action == .embedAndFile:
                maps += ["-map", source]
                codecs += ["-c:s:\(subtitle)", "mov_text", "-disposition:s:\(subtitle)", p.track.isForced ? "forced" : p.track.isDefault ? "default" : "0"]
                subtitle += 1
            default:
                continue
            }
        }
        a += maps + codecs
        for i in 0..<audio { a += ["-disposition:a:\(i)", i == 0 ? "default" : "0"] }
        a += ["-map_metadata", "0", "-map_chapters", plan.keepChapters && options.keepChapters ? "0" : "-1"]
        a += ["-max_muxing_queue_size", "4096", "-strict", "unofficial"]
        if options.mode == .compatible && options.faststart { a += ["-movflags", "+faststart"] }
        a += ["-f", "mp4", "file:" + output]
        for p in plan.fileSubtitles {
            guard let file = subtitleFiles[p.track.index] else { continue }
            a += ["-map", "0:\(p.track.index)", "-c:s", "srt", "-f", "srt", "file:" + file]
        }
        return a
    }
}
