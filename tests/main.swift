// Tests du moteur : règles de conversion, puis conversions réelles de petits fichiers fabriqués ici.
import Foundation

var failures = 0
var passed = 0
func check(_ ok: Bool, _ label: String) {
    if ok { passed += 1 } else { failures += 1; print("ÉCHEC : \(label)") }
}

// MARK: Règles

func info(_ tracks: [Track], chapters: Int = 0) -> MediaInfo { MediaInfo(tracks: tracks, chapters: chapters, duration: 60, size: 1000) }
func video(_ codec: String) -> Track { Track(index: 0, kind: .video, codec: codec) }
func audio(_ i: Int, _ codec: String, _ ch: Int = 2) -> Track { var t = Track(index: i, kind: .audio, codec: codec); t.channels = ch; return t }
func sub(_ i: Int, _ codec: String) -> Track { Track(index: i, kind: .subtitle, codec: codec) }

var o = Options()
for codec in ["aac", "ac3", "eac3", "mp3"] {
    check(Planner.plan(info([video("h264"), audio(1, codec)]), o).tracks[1].action == .copy, "rapide : \(codec) copié")
}
for codec in ["dts", "truehd", "pcm_s24le", "flac", "vorbis", "opus"] {
    check(Planner.plan(info([video("h264"), audio(1, codec)]), o).tracks[1].action == .toAAC, "rapide : \(codec) converti")
}
var c = Options(); c.mode = .compatible
for codec in ["ac3", "eac3", "mp3", "dts"] {
    check(Planner.plan(info([video("h264"), audio(1, codec)]), c).tracks[1].action == .toAAC, "compatible : \(codec) converti")
}
check(Planner.plan(info([video("h264"), audio(1, "aac")]), c).tracks[1].action == .copy, "compatible : aac copié")
check(Planner.plan(info([video("h264"), audio(1, "ac3", 6)]), c).tracks[1].addsStereo, "compatible : stéréo ajoutée au 5.1")
check(!Planner.plan(info([video("h264"), audio(1, "ac3", 6)]), o).tracks[1].addsStereo, "rapide : rien d'ajouté")

let hevc = Planner.arguments(Planner.plan(info([video("hevc")]), o), o, input: "a.mkv", output: "a.mp4")
check(hevc.contains("hvc1"), "HEVC étiqueté hvc1")
check(!hevc.contains("+faststart"), "rapide sans faststart")
check(Planner.arguments(Planner.plan(info([video("h264")]), c), c, input: "a", output: "b").contains("+faststart"), "compatible avec faststart")

check(Planner.plan(info([video("vc1")]), o).reservations == [.videoCodec("vc1")], "réserve VC-1")
let pgs = Planner.plan(info([video("h264"), sub(1, "hdmv_pgs_subtitle"), sub(2, "hdmv_pgs_subtitle")]), o)
check(pgs.reservations == [.imageSubtitles("hdmv_pgs_subtitle")], "une seule réserve PGS")
check(pgs.tracks[1].action == .drop && pgs.losesTracks, "PGS ignoré, MKV à garder")
check(Planner.plan(info([video("h264"), sub(1, "ass")]), o).tracks[1].action == .embed, "ASS intégré")
var s = Options(); s.subtitles = .files
check(Planner.plan(info([video("h264"), sub(1, "subrip")]), s).tracks[1].action == .file, "SRT en fichier")
s.subtitles = .none
check(Planner.plan(info([video("h264"), sub(1, "subrip")]), s).losesTracks, "sous-titres ignorés : MKV à garder")
var first = Options(); first.audio = .first
var main = audio(2, "aac"); main.isDefault = true
let one = Planner.plan(info([video("h264"), audio(1, "aac"), main]), first)
check(one.tracks[1].action == .drop && one.tracks[2].action == .copy, "première piste = piste par défaut")
var noChapters = Options(); noChapters.keepChapters = false
check(Planner.plan(info([video("h264")], chapters: 3), noChapters).losesTracks, "chapitres retirés : MKV à garder")
check(!Planner.plan(info([video("h264")]), noChapters).losesTracks, "sans chapitre, rien de perdu")
check(Converter.safeTag("../../etc") == ".etc" && Converter.safeTag("fre") == ".fre" && Converter.safeTag("/..") == "", "langue assainie")
check(MediaInfo.seconds("01:02:03.500000000") == 3723.5, "durée Matroska")

let names = NameReserver()
let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("mkvmp4-tests-\(UUID().uuidString)")
try! FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
let n1 = names.reserve(folder: tmp, base: "Film", policy: .number)!
let n2 = names.reserve(folder: tmp, base: "Film", policy: .number)!
check(n1.lastPathComponent == "Film.mp4" && n2.lastPathComponent == "Film (2).mp4", "noms numérotés")
check(names.reserve(folder: tmp, base: "film", policy: .skip) == nil, "nom pris : ignoré")

// MARK: Traductions

for (key, values) in L.table {
    check(values.count == 4 && values.allSatisfy { !$0.isEmpty }, "traductions de \(key)")
    let marks = values.map { $0.components(separatedBy: "%").count }
    check(Set(marks).count == 1, "mêmes paramètres : \(key)")
}

// MARK: Conversions réelles

let bin = URL(fileURLWithPath: CommandLine.arguments[1])
let tools = Tools(ffmpeg: bin.appendingPathComponent("ffmpeg"), ffprobe: bin.appendingPathComponent("ffprobe"))

func make(_ name: String, _ args: [String]) -> URL {
    let url = tmp.appendingPathComponent(name)
    let p = Process()
    p.executableURL = tools.ffmpeg
    p.arguments = ["-hide_banner", "-loglevel", "error", "-y"] + args + [url.path]
    try! p.run(); p.waitUntilExit()
    check(p.terminationStatus == 0, "fabrication de \(name)")
    return url
}

try! "1\n00:00:00,500 --> 00:00:02,000\nBonjour\n".write(to: tmp.appendingPathComponent("s.srt"), atomically: true, encoding: .utf8)
try! ";FFMETADATA1\n[CHAPTER]\nTIMEBASE=1/1000\nSTART=0\nEND=2000\ntitle=Un\n[CHAPTER]\nTIMEBASE=1/1000\nSTART=2000\nEND=4000\ntitle=Deux\n"
    .write(to: tmp.appendingPathComponent("c.txt"), atomically: true, encoding: .utf8)
let source = make("Essai é (1).mkv", ["-f", "lavfi", "-i", "testsrc2=size=640x360:rate=25:duration=4",
    "-f", "lavfi", "-i", "sine=frequency=440:duration=4", "-f", "lavfi", "-i", "sine=frequency=880:duration=4",
    "-i", tmp.appendingPathComponent("s.srt").path, "-f", "ffmetadata", "-i", tmp.appendingPathComponent("c.txt").path,
    "-map", "0:v", "-map", "1:a", "-map", "2:a", "-map", "3:s", "-map_chapters", "4",
    "-c:v", "hevc_videotoolbox", "-c:a:0", "flac", "-ac:a:0", "6", "-c:a:1", "ac3", "-c:s", "srt",
    "-metadata:s:a:0", "language=eng", "-metadata:s:a:1", "language=fre", "-metadata:s:s:0", "language=fre"])

let converter = Converter(tools: tools)
let sourceInfo = tools.probe(source)!
check(sourceInfo.audio.count == 2 && sourceInfo.subtitles.count == 1 && sourceInfo.chapters == 2, "lecture du MKV")

func run(_ options: Options, _ url: URL, _ i: MediaInfo, policy: ExistsPolicy = .number) -> Outcome {
    converter.convert(url, info: i, options: options, folder: tmp, policy: policy, keepDates: true, control: Control()) { _, _ in }
}

if case .success(let r) = run(Options(), source, sourceInfo), let out = tools.probe(r.output) {
    check(out.video?.codec == "hevc", "vidéo copiée")
    check(out.audio.map(\.codec) == ["aac", "ac3"], "rapide : FLAC → AAC, AC-3 copié (\(out.audio.map(\.codec)))")
    check(out.audio.first?.channels == 6, "5.1 conservé")
    check(out.subtitles.contains { $0.codec == "mov_text" }, "sous-titres mov_text")
    check(out.chapters == 2, "chapitres gardés")
    check(out.audio.map(\.language) == ["eng", "fre"], "langues gardées")
} else { check(false, "conversion rapide") }

var full = c; full.subtitles = .both
if case .success(let r) = run(full, source, sourceInfo), let out = tools.probe(r.output) {
    check(r.output.lastPathComponent == "Essai é (1) (2).mp4", "pas d'écrasement")
    check(out.audio.map(\.codec) == ["aac", "aac", "aac"], "compatible : tout en AAC (\(out.audio.map(\.codec)))")
    check(out.audio.map(\.channels) == [2, 6, 1], "stéréo ajoutée devant le 5.1 (\(out.audio.map(\.channels)))")
    check(r.subtitleFiles.count == 1 && r.subtitleFiles[0].lastPathComponent.hasSuffix(".fre.srt"), "fichier SRT écrit")
} else { check(false, "conversion compatible") }

if case .skipped = run(Options(), source, sourceInfo, policy: .skip) { check(true, "") } else { check(false, "MP4 existant : ignoré") }

// Fichier tronqué : doit échouer, sans laisser de fichier partiel.
let whole = try! Data(contentsOf: source)
let cut = tmp.appendingPathComponent("Coupe.mkv")
try! whole.prefix(whole.count * 55 / 100).write(to: cut)
if let i = tools.probe(cut) {
    if case .failure(let why) = run(Options(), cut, i) { check(why == .incomplete, "raison : incomplet (\(why))") }
    else { check(false, "fichier coupé refusé") }
}
let garbage = tmp.appendingPathComponent("Bruit.mkv")
try! Data(repeating: 7, count: 5000).write(to: garbage)
check(tools.probe(garbage) == nil, "fichier illisible reconnu")

let cancelled = Control(); cancelled.cancel()
check(converter.convert(source, info: sourceInfo, options: Options(), folder: tmp, policy: .number, keepDates: false, control: cancelled) { _, _ in } == .cancelled, "arrêt")
let left = (try! FileManager.default.contentsOfDirectory(atPath: tmp.path)).filter { $0.contains(".part.") }
check(left.isEmpty, "aucun fichier partiel restant (\(left))")
// Pause, reprise et arrêt en cours de conversion, avec un sous-titre isolé en début de fichier.
let long = make("Long.mkv", ["-f", "lavfi", "-i", "testsrc2=size=320x240:rate=5:duration=1800",
    "-f", "lavfi", "-i", "anoisesrc=duration=1800:sample_rate=48000", "-i", tmp.appendingPathComponent("s.srt").path,
    "-map", "0:v", "-map", "1:a", "-map", "2:s", "-c:v", "hevc_videotoolbox", "-ac", "6", "-c:a", "flac", "-c:s", "srt"])
final class Mark: @unchecked Sendable { var seen = 0.0; var stoppedAt: Date? }
let mark = Mark(), live = Control()
let longOutcome = converter.convert(long, info: tools.probe(long)!, options: full, folder: tmp, policy: .number, keepDates: false, control: live) { f, _ in
    guard f > 0.05, mark.stoppedAt == nil else { return }
    mark.seen = f
    live.pause(); Thread.sleep(forTimeInterval: 0.3); live.resume()
    mark.stoppedAt = Date()
    live.cancel()
}
check(mark.seen > 0.05 && mark.seen < 0.9, "progression malgré un sous-titre isolé (\(mark.seen))")
check(longOutcome == .cancelled, "arrêt en cours de conversion")
check(mark.stoppedAt.map { Date().timeIntervalSince($0) < 2 } ?? false, "arrêt immédiat")
let remains = (try! FileManager.default.contentsOfDirectory(atPath: tmp.path)).filter { $0.contains(".part.") || $0.hasPrefix("Long") && !$0.hasSuffix(".mkv") }
check(remains.isEmpty, "rien ne reste après l'arrêt (\(remains))")
try? FileManager.default.removeItem(at: tmp)

print("\(passed) vérifications réussies, \(failures) échec(s)")
exit(failures == 0 ? 0 : 1)
