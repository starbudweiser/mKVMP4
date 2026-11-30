// Contrôles au design Socle standard, aux mesures des maquettes validées.
import SwiftUI

typealias C = Socle.C

enum UI {
    /// Fond d'une option non choisie : `bg-inset` en sable, `surface` en sombre (maquette).
    static let option = Socle.dynamic(dark: (0.1098, 0.1098, 0.1216, 1), light: (0.9373, 0.9059, 0.8275, 1))
    /// Couleur de la lettre « m » du nom.
    static let brand = Socle.dynamic(dark: (0.1765, 0.8314, 0.7490, 1), light: (0.0588, 0.4157, 0.3882, 1))

    static func font(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font { .system(size: size, weight: weight) }
}

struct FlatButton: ButtonStyle {
    enum Kind { case plain, primary, action }
    var kind = Kind.plain
    var height: CGFloat = 32
    var minWidth: CGFloat? = nil
    var fill = false
    var padding: CGFloat = 12
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        Face(style: self, configuration: configuration, enabled: enabled)
    }

    private struct Face: View {
        let style: FlatButton
        let configuration: Configuration
        let enabled: Bool
        @State private var hover = false

        var body: some View {
            configuration.label
                .font(UI.font(style.kind == .action ? 14 : 13, style.kind == .action ? .bold : style.kind == .primary ? .semibold : .regular))
                .foregroundStyle(style.kind == .action ? C.onAction : style.kind == .primary ? C.onAccentFill : C.text)
                .lineLimit(1)
                .padding(.horizontal, style.padding)
                .frame(minWidth: style.minWidth, maxWidth: style.fill ? .infinity : nil, minHeight: style.height)
                .background(background, in: RoundedRectangle(cornerRadius: 4))
                .opacity(enabled ? 1 : Socle.M.opacityDisabled)
                .contentShape(Rectangle())
                .onHover { hover = $0 }
        }

        private var background: Color {
            let pressed = configuration.isPressed, over = hover && enabled
            switch style.kind {
            case .plain: return pressed ? C.controlPressed : over ? C.controlHover : C.control
            case .primary: return pressed ? C.accentFillPressed : over ? C.accentFillHover : C.accentFill
            case .action: return pressed ? C.actionPressed : over ? C.actionHover : C.action
            }
        }
    }
}

/// Icône et libellé groupés, comme dans la maquette.
struct IconLabel: View {
    let icon: String
    let text: String
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon).frame(width: 16, height: 16)
            Text(text)
        }
    }
}

/// Liste déroulante à angles droits (zone de saisie Socle, 36 px).
struct FieldMenu<Value: Hashable>: View {
    let choices: [(Value, String)]
    let selection: Value
    var accent = false
    var extra: (String, () -> Void)? = nil
    let pick: (Value) -> Void

    var body: some View {
        Menu {
            ForEach(choices, id: \.0) { value, label in
                Toggle(label, isOn: Binding(get: { value == selection }, set: { _ in pick(value) }))
            }
            if let extra { Divider(); Button(extra.0, action: extra.1) }
        } label: {
            HStack(spacing: 8) {
                Text(choices.first { $0.0 == selection }?.1 ?? "")
                    .foregroundStyle(accent ? C.accentText : C.text)
                    .lineLimit(1).truncationMode(.middle)
                Spacer(minLength: 4)
                Image(systemName: "chevron.up.chevron.down").font(UI.font(10, .semibold)).foregroundStyle(C.text)
            }
            .font(UI.font(13))
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 36, maxHeight: 36)
            .background(C.bgSunken)
            .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
    }
}

struct CheckRow: View {
    let label: String
    @Binding var on: Bool
    var body: some View {
        Button { on.toggle() } label: {
            HStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 3).fill(on ? C.accent : .clear)
                    RoundedRectangle(cornerRadius: 3).strokeBorder(on ? C.accent : C.borderControl, lineWidth: 1.5)
                    if on { Image(systemName: "checkmark").font(UI.font(10, .bold)).foregroundStyle(C.onAccent) }
                }
                .frame(width: 16, height: 16)
                Text(label).font(UI.font(13)).foregroundStyle(C.text).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

struct FlatProgress: View {
    let value: Double
    var height: CGFloat = 4
    var radius: CGFloat = 2
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                C.controlStrong
                C.accent.frame(width: g.size.width * min(max(value, 0), 1))
            }
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: radius))
    }
}

/// Motif de l'icône (flèches de conversion et lecture), dans le repère 100…924 du SVG.
struct Motif: View {
    var arrows: Color
    var play: Color

    var body: some View {
        Canvas { ctx, size in
            let k = size.width / 824
            ctx.scaleBy(x: k, y: k)
            ctx.translateBy(x: -100, y: -100)
            var arcs = Path()
            arcs.addArc(center: CGPoint(x: 513, y: 512), radius: 258, startAngle: .degrees(-160), endAngle: .degrees(-43.6), clockwise: false)
            var low = Path()
            low.addArc(center: CGPoint(x: 511, y: 512), radius: 258, startAngle: .degrees(20), endAngle: .degrees(136.4), clockwise: false)
            let stroke = StrokeStyle(lineWidth: 62, lineCap: .round)
            ctx.stroke(arcs, with: .color(arrows), style: stroke)
            ctx.stroke(low, with: .color(arrows), style: stroke)
            func triangle(_ p: [(CGFloat, CGFloat)], _ color: Color, _ width: CGFloat) {
                var t = Path()
                t.move(to: CGPoint(x: p[0].0, y: p[0].1))
                for q in p.dropFirst() { t.addLine(to: CGPoint(x: q.0, y: q.1)) }
                t.closeSubpath()
                ctx.fill(t, with: .color(color))
                ctx.stroke(t, with: .color(color), style: StrokeStyle(lineWidth: width, lineJoin: .round))
            }
            triangle([(765, 405), (646, 380), (746, 276)], arrows, 30)
            triangle([(259, 619), (378, 644), (278, 748)], arrows, 30)
            triangle([(444, 400), (640, 512), (444, 624)], play, 38)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

enum Format {
    static func size(_ bytes: Int64) -> String {
        // Unités et décimales dans la langue de l'appli.
        bytes.formatted(.byteCount(style: .file).locale(Locale(identifier: L.lang)))
    }

    static func duration(_ seconds: Double) -> String {
        let s = max(1, Int(seconds.rounded()))
        if s < 60 { return "\(s) s" }
        if s < 3600 { return "\(s / 60) min \(String(format: "%02d", s % 60)) s" }
        return "\(s / 3600) h \(String(format: "%02d", (s % 3600) / 60))"
    }

    static func codec(_ c: String) -> String {
        let names = ["h264": "H.264", "hevc": "HEVC", "mpeg4": "MPEG-4", "mpeg2video": "MPEG-2", "mpeg1video": "MPEG-1", "av1": "AV1",
                     "vp8": "VP8", "vp9": "VP9", "vc1": "VC-1", "ac3": "AC-3", "eac3": "E-AC-3", "aac": "AAC", "mp3": "MP3", "mp2": "MP2",
                     "dts": "DTS", "truehd": "TrueHD", "flac": "FLAC", "opus": "Opus", "vorbis": "Vorbis", "alac": "ALAC",
                     "subrip": "SRT", "ass": "ASS", "ssa": "SSA", "webvtt": "WebVTT", "hdmv_pgs_subtitle": "PGS", "dvd_subtitle": "VobSub",
                     "dvb_subtitle": "DVB"]
        if let n = names[c] { return n }
        return c.hasPrefix("pcm_") ? "PCM" : c.uppercased()
    }

    static func channels(_ n: Int) -> String {
        switch n {
        case 1: "1.0"
        case 2: "2.0"
        case 6: "5.1"
        case 8: "7.1"
        default: L.t("detail.channels", n)
        }
    }
}
