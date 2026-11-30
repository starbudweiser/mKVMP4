// Liste de la file, panneau de détail et pied de fenêtre.
import SwiftUI

struct QueuePane: View {
    @ObservedObject var model: QueueModel
    @ObservedObject var prefs: Prefs
    let targeted: Bool

    var body: some View {
        if model.items.isEmpty { empty } else { list }
    }

    private var compact: Bool { model.selection != nil }

    private var empty: some View {
        VStack(spacing: 12) {
            Motif(arrows: .white, play: Color(red: 0.992, green: 0.878, blue: 0.278))
                .padding(0)
                .frame(width: 96, height: 96)
                .background(Color(red: 0.051, green: 0.580, blue: 0.533), in: RoundedRectangle(cornerRadius: 21.7, style: .continuous))
            Text(L.t("drop.title")).font(UI.font(22, .bold)).foregroundStyle(C.textStrong)
            Text(L.t("drop.subtitle")).font(UI.font(15)).foregroundStyle(C.textMuted).multilineTextAlignment(.center).frame(maxWidth: 460)
            Button { model.pick(folders: true) } label: { IconLabel(icon: "folder", text: L.t("drop.choose")) }
                .buttonStyle(FlatButton(height: 36, minWidth: 110))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .dashedZone(targeted)
        .padding(28)
    }

    private var list: some View {
        let rows = model.filtered(model.filter)
        return VStack(spacing: 0) {
            toolbar
            headerRow
            GeometryReader { g in
                ScrollView {
                    VStack(spacing: 0) {
                        LazyVStack(spacing: 0) {
                            ForEach(rows) { item in
                                QueueRow(model: model, item: item, live: model.live[item.id], plan: model.plan(item), compact: compact,
                                         selected: model.selection == item.id)
                            }
                        }
                        // Le reste de la place est la zone de dépôt.
                        HStack(spacing: 8) {
                            Image(systemName: "film")
                            Text(L.t(compact ? "drop.short" : prefs.trashSource ? "drop.stripTrash" : "drop.strip")).multilineTextAlignment(.center)
                        }
                        .font(UI.font(13)).foregroundStyle(C.textMuted)
                        .padding(.horizontal, 12)
                        .frame(maxWidth: .infinity, minHeight: 44, maxHeight: .infinity)
                        .dashedZone(targeted)
                        .padding(.horizontal, 12).padding(.vertical, 10)
                    }
                    .frame(minHeight: g.size.height, alignment: .top)
                }
            }
        }
    }

    private var toolbar: some View {
        let buttons = HStack(spacing: 6) {
            Button { model.pick(folders: true) } label: { IconLabel(icon: "folder", text: L.t("tool.addFolder")) }.buttonStyle(FlatButton())
            Button { model.removeFinished() } label: { IconLabel(icon: "trash", text: L.t("tool.removeDone")) }.buttonStyle(FlatButton())
                .disabled(!model.items.contains { $0.state.finished })
        }
        let tabs = HStack(spacing: 0) {
            ForEach(QueueFilter.allCases, id: \.self) { f in
                let on = model.filter == f
                Button { model.filter = f } label: {
                    Text(L.t(["tab.all", "tab.pending", "tab.done", "tab.check"][QueueFilter.allCases.firstIndex(of: f)!], model.filtered(f).count))
                        .font(UI.font(13, on ? .semibold : .regular))
                        .foregroundStyle(on ? C.text : C.textMuted)
                        .lineLimit(1).fixedSize()
                        .padding(.horizontal, 10).frame(height: 28)
                        .background(on ? C.surface : .clear, in: RoundedRectangle(cornerRadius: 3))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2)
        .background(C.bgSunken, in: RoundedRectangle(cornerRadius: 4))
        // Détail ouvert ou fenêtre étroite : les onglets passent sous les boutons.
        return Group {
            if compact {
                VStack(alignment: .leading, spacing: 6) { buttons; tabs }.frame(maxWidth: .infinity, alignment: .leading)
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 6) { buttons; Spacer(minLength: 6); tabs }
                    VStack(alignment: .leading, spacing: 6) { buttons; tabs }.frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
    }

    private var headerRow: some View {
        RowColumns(compact: compact) {
            Text(L.t("col.file"))
        } tracks: {
            Text(L.t("col.tracks"))
        } note: {
            Text(L.t("col.note"))
        } size: {
            Text(L.t("col.size"))
        } state: {
            Text(L.t("col.state"))
        }
        .font(UI.font(11, .bold)).foregroundStyle(C.textMuted)
        .frame(height: 28)
        .background(C.surfaceRaised)
        .overlay(alignment: .top) { Rectangle().fill(C.border).frame(height: 1) }
        .overlay(alignment: .bottom) { Rectangle().fill(C.border).frame(height: 1) }
    }
}

extension View {
    func dashedZone(_ targeted: Bool) -> some View {
        background(targeted ? C.surfaceHover : .clear, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(targeted ? C.accent : C.borderControl, style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
    }
}

/// Colonnes de la table : nom libre, pistes 150, remarque 120, taille 64, état 180 (détail ouvert : nom, taille, état 170).
struct RowColumns<A: View, B: View, N: View, S: View, E: View>: View {
    let compact: Bool
    @ViewBuilder let file: A
    @ViewBuilder let tracks: B
    @ViewBuilder let note: N
    @ViewBuilder let size: S
    @ViewBuilder let state: E

    var body: some View {
        HStack(spacing: 12) {
            file.frame(maxWidth: .infinity, alignment: .leading)
            if !compact {
                tracks.frame(width: 150, alignment: .leading)
                note.frame(width: 120, alignment: .leading)
            }
            size.frame(width: 64, alignment: .trailing)
            state.frame(width: compact ? 170 : 180, alignment: .leading)
        }
        .lineLimit(1)
        .padding(.horizontal, 14)
    }
}

enum Describe {
    static func failure(_ f: FailReason) -> (short: String, long: String) {
        switch f {
        case .unreadable: (L.t("fail.unreadable"), L.t("why.unreadable"))
        case .incomplete: (L.t("fail.incomplete"), L.t("why.incomplete"))
        case .noSpace: (L.t("fail.noSpace"), L.t("why.noSpace"))
        case .noVideo: (L.t("fail.noVideo"), L.t("why.noVideo"))
        case .destination: (L.t("fail.destination"), L.t("why.destination"))
        case .videoRefused(let c): (L.t("fail.videoRefused", Format.codec(c)), L.t("why.videoRefused", Format.codec(c)))
        case .other(let text): (L.t("fail.other"), text.isEmpty ? L.t("fail.other") : text)
        }
    }

    static func reservation(_ r: Reservation) -> (short: String, long: String) {
        switch r {
        case .videoCodec(let c): (L.t("note.video", Format.codec(c)), L.t("why.videoCodec", Format.codec(c)))
        case .imageSubtitles(let c): (L.t("note.imageSubs", Format.codec(c)), L.t("why.imageSubs", Format.codec(c)))
        case .otherSubtitles(let c): (L.t("note.imageSubs", Format.codec(c)), L.t("why.otherSubs", Format.codec(c)))
        }
    }

    static func tracks(_ plan: Plan) -> String {
        var parts: [String] = []
        if let v = plan.tracks.first(where: { $0.track.kind == .video }) { parts.append(Format.codec(v.track.codec)) }
        let audio = plan.tracks.filter { $0.track.kind == .audio && $0.action != .drop }
        if let a = audio.first(where: { $0.action == .toAAC }) ?? audio.first {
            parts.append(a.action == .toAAC ? "\(Format.codec(a.track.codec)) → AAC" : Format.codec(a.track.codec))
        }
        return parts.joined(separator: " · ")
    }

    static func subtitleCount(_ n: Int) -> String {
        n == 0 ? L.t("note.subtitles.none") : n == 1 ? L.t("note.subtitles.one") : L.t("note.subtitles.many", n)
    }
}

struct QueueRow: View {
    let model: QueueModel
    let item: QueueItem
    let live: LiveProgress?
    let plan: Plan?
    let compact: Bool
    let selected: Bool
    @State private var hover = false

    var body: some View {
        RowColumns(compact: compact) {
            VStack(alignment: .leading, spacing: 0) {
                Text(item.name).font(UI.font(13)).foregroundStyle(C.text).truncationMode(.middle)
                Text(item.folderLabel).font(UI.font(11)).foregroundStyle(C.textSubtle).truncationMode(.head)
            }
            .help(item.path)
        } tracks: {
            Text(plan.map(Describe.tracks) ?? "").font(UI.font(11.5)).foregroundStyle(C.textMuted)
        } note: {
            note.font(UI.font(11.5))
        } size: {
            Text(Format.size(item.size)).font(UI.font(13)).monospacedDigit().foregroundStyle(C.text)
        } state: {
            StateCell(item: item, live: live, reserved: !(plan?.reservations.isEmpty ?? true))
        }
        .frame(height: 47)
        .background(selected ? C.surfaceSelected : hover ? C.surfaceHover : .clear)
        .padding(.bottom, 1)
        .overlay(alignment: .bottom) { Rectangle().fill(C.border).frame(height: 1) }
        .contentShape(Rectangle())
        .onHover { hover = $0 }
        .onTapGesture { model.selection = selected ? nil : item.id }
        .contextMenu {
            Button(L.t("detail.reveal")) { model.reveal(item) }
            Button(L.t("detail.retry")) { model.retry(item.id) }.disabled(item.state == .running || item.state == .probing)
            Divider()
            Button(L.t("menu.remove")) { model.remove(item.id) }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var note: some View {
        if let f = item.failure {
            Text(Describe.failure(f).short).foregroundStyle(C.danger).help(Describe.failure(f).long)
        } else if let r = plan?.reservations.first {
            Text(Describe.reservation(r).short).foregroundStyle(C.warning).help(Describe.reservation(r).long)
        } else if let info = item.info {
            Text(Describe.subtitleCount(info.subtitles.count)).foregroundStyle(C.textMuted)
        }
    }
}

struct StateCell: View {
    let item: QueueItem
    let live: LiveProgress?
    let reserved: Bool
    @ObservedObject private var model = QueueModel.shared

    var body: some View {
        switch item.state {
        case .probing: line("clock", L.t("state.probing"), C.textMuted)
        case .ready:
            if model.running { line("clock", L.t("state.waiting"), C.textMuted) } else { line("clock", L.t("state.ready"), C.textMuted) }
        case .running:
            if let live { RunningCell(live: live, paused: model.paused) }
        case .done: line("checkmark", L.t("state.done", Format.duration(item.seconds)), C.success)
        case .warning: line("exclamationmark.triangle", L.t("state.warning"), C.warning)
        case .skipped: line("checkmark", L.t("state.skipped"), C.textMuted)
        case .failed:
            if item.info == nil { line("clock", L.t("state.check"), C.textMuted) } else { line("xmark", L.t("state.failed"), C.danger) }
        }
    }

    private func line(_ icon: String, _ text: String, _ color: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon).frame(width: 16)
            Text(text)
        }
        .font(UI.font(13)).monospacedDigit().foregroundStyle(color)
    }
}

/// Seule vue redessinée à chaque pas de progression.
struct RunningCell: View {
    @ObservedObject var live: LiveProgress
    let paused: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                Image(systemName: paused ? "pause" : "arrow.triangle.2.circlepath").frame(width: 16)
                Text(paused ? "\(Int(live.fraction * 100)) % · \(L.t("state.paused"))"
                     : "\(Int(live.fraction * 100)) %" + (live.speed >= 1 ? " · \(Int(live.speed))×" : ""))
            }
            .font(UI.font(13)).monospacedDigit().foregroundStyle(C.accentText)
            FlatProgress(value: live.fraction)
        }
    }
}

struct Footer: View {
    @ObservedObject var model: QueueModel

    var body: some View {
        HStack(spacing: 8) {
            if model.running {
                // Une mise à jour par seconde suffit au résumé.
                TimelineView(.periodic(from: .now, by: 1)) { _ in summary }
                Spacer()
                Button(L.t("foot.stop")) { model.stop() }.buttonStyle(FlatButton(height: 36, minWidth: 110))
                Button { model.togglePause() } label: { IconLabel(icon: model.paused ? "play" : "pause", text: L.t(model.paused ? "foot.resume" : "foot.pause")) }
                    .buttonStyle(FlatButton(kind: .primary, height: 36, minWidth: 140))
            } else {
                idle
                Spacer()
                Button { model.start() } label: {
                    if model.items.isEmpty { Text(L.t("foot.convert")) } else { IconLabel(icon: "play", text: L.t("foot.convert")) }
                }
                .buttonStyle(FlatButton(kind: .primary, height: 36, minWidth: 110))
                .disabled(!model.canStart)
            }
        }
        .padding(.leading, 14).padding(.trailing, 12)
        .frame(height: 55)
        .background(C.surfaceRaised)
        .overlay(alignment: .top) { Rectangle().fill(C.border).frame(height: 1).offset(y: -1) }
        .padding(.top, 1)
    }

    private var summary: some View {
        let p = model.batchProgress
        let detail: String = if model.paused { L.t("foot.paused") }
            else if let eta = p.eta { L.t("foot.eta", Format.duration(eta), Format.size(Int64(p.rate))) }
            else { L.t("foot.starting") }
        return VStack(alignment: .leading, spacing: 5) {
            (Text(L.t("foot.progress", p.done, p.total)).bold().foregroundColor(C.text) + Text(" · \(detail)").foregroundColor(C.textMuted))
                .font(UI.font(13)).monospacedDigit().lineLimit(1).fixedSize()
            FlatProgress(value: p.fraction, height: 6, radius: 0).frame(width: 260)
        }
    }

    @ViewBuilder private var idle: some View {
        let waiting = model.items.filter { $0.state == .ready || $0.state == .probing }
        if model.items.isEmpty {
            Text(L.t("foot.empty")).font(UI.font(13)).foregroundStyle(C.textMuted)
        } else if waiting.isEmpty {
            Text(L.t("foot.finished", model.items.filter { $0.state.finished }.count, model.filtered(.check).count))
                .font(UI.font(13)).foregroundStyle(C.textMuted)
        } else {
            let total = Format.size(waiting.reduce(0) { $0 + $1.size })
            let count = waiting.count == 1 ? L.t("foot.files.one") : L.t("foot.files.many", waiting.count)
            let detail = model.freeSpace.map { L.t("foot.free", total, Format.size($0)) } ?? total
            (Text(count).bold().foregroundColor(C.text) + Text(" · \(detail)").foregroundColor(C.textMuted))
                .font(UI.font(13)).monospacedDigit().lineLimit(1)
        }
    }
}
