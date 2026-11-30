// Fenêtre principale : en-tête, réglages à gauche, file d'attente, détail, pied (maquettes 1 à 4).
import SwiftUI
import UniformTypeIdentifiers

struct MainView: View {
    @ObservedObject var model: QueueModel
    @ObservedObject var prefs: Prefs
    @State private var targeted = false

    var body: some View {
        VStack(spacing: 0) {
            header
            HStack(spacing: 0) {
                Sidebar(model: model, prefs: prefs).frame(width: 300)
                Rectangle().fill(C.border).frame(width: 1)
                VStack(spacing: 0) {
                    HStack(spacing: 0) {
                        QueuePane(model: model, prefs: prefs, targeted: targeted)
                        if let item = model.selected {
                            Rectangle().fill(C.border).frame(width: 1)
                            DetailPane(model: model, prefs: prefs, item: item).frame(width: 319)
                        }
                    }
                    Footer(model: model)
                }
            }
        }
        .background(C.bg)
        .ignoresSafeArea(.container, edges: .top)
        .frame(minWidth: 1100, minHeight: 680)
        .id(prefs.language)
        .onDrop(of: [.fileURL], isTargeted: $targeted) { providers in
            let box = DropBox()
            let group = DispatchGroup()
            for p in providers {
                group.enter()
                _ = p.loadObject(ofClass: URL.self) { url, _ in
                    if let url { box.append(url) }
                    group.leave()
                }
            }
            group.notify(queue: .main) { MainActor.assumeIsolated { QueueModel.shared.add(box.urls) } }
            return true
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Text(Socle.branded("mKVMP4")).font(UI.font(15, .bold)).tracking(0.375).foregroundStyle(C.textStrong)
            Spacer()
            Button { Windows.faq() } label: { IconLabel(icon: "questionmark.circle", text: L.t("head.faq")) }
                .buttonStyle(FlatButton())
            Button { Windows.settings() } label: { IconLabel(icon: "slider.horizontal.3", text: L.t("head.settings")) }
                .buttonStyle(FlatButton())
        }
        .padding(.leading, 104)
        .padding(.trailing, 18)
        .frame(height: 51)
        .background(C.surfaceRaised)
        .overlay(alignment: .bottom) { Rectangle().fill(C.border).frame(height: 1).offset(y: 1) }
        .padding(.bottom, 1)
    }
}

private final class DropBox: @unchecked Sendable {
    private let lock = NSLock()
    private var list: [URL] = []
    func append(_ url: URL) { lock.withLock { list.append(url) } }
    var urls: [URL] { lock.withLock { list.sorted { $0.path.localizedStandardCompare($1.path) == .orderedAscending } } }
}

struct Sidebar: View {
    @ObservedObject var model: QueueModel
    @ObservedObject var prefs: Prefs

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                Button { model.pick(folders: false) } label: { IconLabel(icon: "plus", text: L.t("side.add")) }
                    .buttonStyle(FlatButton(kind: .action, height: 56, fill: true))

                VStack(alignment: .leading, spacing: 4) {
                    title("side.mode").padding(.bottom, 2)
                    option(.fast, "mode.fast", "mode.fast.help")
                    option(.compatible, "mode.compatible", "mode.compatible.help")
                }

                VStack(alignment: .leading, spacing: 0) {
                    title("side.tracks").padding(.bottom, 6)
                    label("side.audio")
                    FieldMenu(choices: AudioChoice.allCases.map { ($0, L.t("audio.\($0.rawValue)")) }, selection: prefs.options.audio) { prefs.options.audio = $0 }
                        .padding(.bottom, 8)
                    label("side.subtitles")
                    FieldMenu(choices: SubtitleChoice.allCases.map { ($0, L.t("subs.\($0.rawValue)")) }, selection: prefs.options.subtitles) { prefs.options.subtitles = $0 }
                        .padding(.bottom, 8)
                    CheckRow(label: L.t("side.chapters"), on: $prefs.options.keepChapters)
                }

                VStack(alignment: .leading, spacing: 0) {
                    title("side.destination").padding(.bottom, 6)
                    DestinationMenu(prefs: prefs).padding(.bottom, 8)
                    label("side.parallel")
                    FieldMenu(choices: (1...8).map { ($0, "\($0)") }, selection: prefs.parallel, accent: true) { prefs.parallel = $0 }
                        .padding(.bottom, 8)
                    CheckRow(label: L.t("side.trash"), on: $prefs.trashSource)
                }
            }
            .padding(12)
        }
        .background(alignment: .bottomLeading) {
            Motif(arrows: C.textStrong, play: C.textStrong).frame(width: 390, height: 390).opacity(0.05).offset(y: 95)
        }
        .clipped()
        .background(C.surfaceRaised)
        .onChange(of: prefs.destination) { _, _ in model.updateFreeSpace() }
    }

    private func title(_ key: String) -> some View {
        Text(L.t(key)).font(UI.font(11, .bold)).tracking(0.275).foregroundStyle(C.textStrong)
    }

    private func label(_ key: String) -> some View {
        Text(L.t(key)).font(UI.font(11.5)).foregroundStyle(C.textMuted).padding(.bottom, 3)
    }

    private func option(_ mode: Mode, _ name: String, _ help: String) -> some View {
        let on = prefs.options.mode == mode
        return Button { prefs.options.mode = mode } label: {
            HStack(alignment: .top, spacing: 8) {
                ZStack {
                    if on {
                        Circle().fill(.white)
                        Circle().strokeBorder(C.accent, lineWidth: 5)
                    } else { Circle().strokeBorder(C.borderControl, lineWidth: 1.5) }
                }
                .frame(width: 16, height: 16)
                VStack(alignment: .leading, spacing: 0) {
                    Text(L.t(name)).font(UI.font(13, .bold)).foregroundStyle(C.text)
                    Text(L.t(help)).font(UI.font(11.5)).foregroundStyle(C.textMuted).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(8)
            .background(on ? C.surfaceSelected : UI.option, in: RoundedRectangle(cornerRadius: 4))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// « À côté de la source » ou un dossier choisi.
struct DestinationMenu: View {
    @ObservedObject var prefs: Prefs
    var body: some View {
        var choices = [("", L.t("dest.source"))]
        if !prefs.destination.isEmpty { choices.append((prefs.destination, URL(fileURLWithPath: prefs.destination).lastPathComponent)) }
        return FieldMenu(choices: choices, selection: prefs.destination, extra: (L.t("dest.choose"), { prefs.chooseDestination() })) { prefs.destination = $0 }
            .help(prefs.destination.isEmpty ? L.t("dest.source") : prefs.destination)
    }
}
