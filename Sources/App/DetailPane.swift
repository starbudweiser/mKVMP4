// Détail d'un fichier : réserves, sort de chaque piste, fichier créé (maquette 4).
import SwiftUI

struct DetailPane: View {
    @ObservedObject var model: QueueModel
    @ObservedObject var prefs: Prefs
    let item: QueueItem

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(alignment: .top) {
                            Text(item.name).font(UI.font(15, .bold)).foregroundStyle(C.textStrong).textSelection(.enabled)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 4)
                            Button { model.selection = nil } label: { Image(systemName: "xmark").font(UI.font(11, .semibold)).frame(width: 18, height: 18).contentShape(Rectangle()) }
                                .buttonStyle(.plain).foregroundStyle(C.textMuted).help(L.t("detail.close")).keyboardShortcut(.cancelAction)
                        }
                        mono(item.url.deletingLastPathComponent().path + "/")
                    }
                    if let f = item.failure { callout(Describe.failure(f).long, danger: true) }
                    let plan = model.plan(item)
                    ForEach(Array((plan?.reservations ?? []).enumerated()), id: \.offset) { _, r in callout(Describe.reservation(r).long) }
                    if item.mkvKept { callout(L.t("why.mkvKept")) }
                    if let plan, let info = item.info { tracks(plan, info) }
                    if let output = item.output {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(L.t("detail.output")).font(UI.font(11, .bold)).foregroundStyle(C.textStrong)
                            mono(URL(fileURLWithPath: output).lastPathComponent)
                            if item.state != .skipped { mono(L.t("detail.verified", Format.size(item.outputSize))) }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
            }
            HStack(spacing: 6) {
                Button { model.retry(item.id) } label: { IconLabel(icon: "arrow.triangle.2.circlepath", text: L.t("detail.retry")) }
                    .buttonStyle(FlatButton(padding: 6))
                    .disabled(!(item.state.finished || item.state == .failed))
                Button { model.reveal(item) } label: { IconLabel(icon: "folder", text: L.t("detail.reveal")) }
                    .buttonStyle(FlatButton(kind: .primary, padding: 6))
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 6)
            .padding(.bottom, 16)
        }
        .background(C.surface)
    }

    private func mono(_ text: String) -> some View {
        Text(text).font(.system(size: 11, design: .monospaced)).foregroundStyle(C.textMuted).textSelection(.enabled)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func callout(_ text: String, danger: Bool = false) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.triangle").foregroundStyle(danger ? C.danger : C.warning).frame(width: 16)
            Text(text).font(UI.font(13)).foregroundStyle(C.text).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .background(danger ? C.dangerBg : C.warningBg, in: RoundedRectangle(cornerRadius: 4))
    }

    private struct Line: Identifiable {
        let id: Int
        let title: String
        let detail: String
        let action: String
        let color: Color
    }

    private func tracks(_ plan: Plan, _ info: MediaInfo) -> some View {
        var lines: [Line] = []
        var audio = 0
        for p in plan.tracks {
            let t = p.track
            let dropped = p.action == .drop
            switch t.kind {
            case .video:
                var detail = "\(Format.codec(t.codec)) · \(t.width) × \(t.height)"
                if t.fps > 0 { detail += " · " + L.t("detail.fps", t.fps.formatted(.number.precision(.fractionLength(0...3)))) }
                lines.append(Line(id: t.index, title: L.t("detail.video"), detail: detail,
                                  action: L.t("action.\(p.action.rawValue)"), color: dropped ? C.warning : C.success))
            case .audio:
                audio += 1
                var detail = "\(Format.codec(t.codec)) \(Format.channels(t.channels))"
                if t.bitRate > 0 { detail += " · \(t.bitRate / 1000) kb/s" }
                var action = L.t("action.\(p.action.rawValue)")
                if p.addsStereo { action += " " + L.t("action.stereo") }
                lines.append(Line(id: t.index, title: L.t("detail.audio", audio, L.languageName(t.language)), detail: detail, action: action,
                                  color: dropped ? C.warning : p.action == .toAAC || p.addsStereo ? C.accentText : C.success))
            case .subtitle:
                lines.append(Line(id: t.index, title: L.t("detail.subtitle", L.languageName(t.language)), detail: Format.codec(t.codec),
                                  action: L.t(dropped ? "action.dropSubs" : "action.\(p.action.rawValue)"), color: dropped ? C.warning : C.success))
            case .other: break
            }
        }
        if info.chapters > 0 {
            lines.append(Line(id: -1, title: L.t("detail.chapters"), detail: L.t("detail.chapterCount", info.chapters),
                              action: L.t(plan.keepChapters ? "action.kept" : "action.removed"), color: plan.keepChapters ? C.success : C.warning))
        }
        return VStack(spacing: 0) {
            ForEach(lines) { line in
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(line.title).font(UI.font(13)).foregroundStyle(C.text)
                        Text(line.detail).font(UI.font(11.5)).foregroundStyle(C.textMuted)
                    }
                    Spacer(minLength: 0)
                    Text(line.action).font(UI.font(12, .semibold)).foregroundStyle(line.color)
                }
                .padding(.vertical, 7)
                .overlay(alignment: .bottom) { Rectangle().fill(C.border).frame(height: 1) }
            }
        }
    }
}
