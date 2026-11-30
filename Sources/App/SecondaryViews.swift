// Réglages, FAQ (maquettes 5 et 6).
import SwiftUI

/// Barre de titre Socle de 30 px des fenêtres secondaires.
struct TitleBar: View {
    let title: String
    var body: some View {
        Text(title).font(UI.font(12, .semibold)).foregroundStyle(C.textStrong)
            .frame(maxWidth: .infinity, minHeight: 29, maxHeight: 29)
            .background(C.surfaceRaised)
            .overlay(alignment: .bottom) { Rectangle().fill(C.border).frame(height: 1).offset(y: 1) }
            .padding(.bottom, 1)
    }
}

struct SettingsView: View {
    @ObservedObject var prefs: Prefs
    @ObservedObject var updater = UpdateEngine.shared

    var body: some View {
        VStack(spacing: 0) {
            TitleBar(title: L.t("set.title"))
            HStack(alignment: .top, spacing: 16) {
                VStack(spacing: 16) { general; updates }
                VStack(spacing: 16) { files; compatible }
            }
            .padding(24)
        }
        .frame(width: 760)
        .fixedSize(horizontal: false, vertical: true)
        .background(C.bg)
        .ignoresSafeArea(.container, edges: .top)
        .id(prefs.language)
    }

    private func card<Content: View>(_ title: String, help: String? = nil, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(L.t(title)).font(UI.font(13, .bold)).foregroundStyle(C.textStrong).padding(.bottom, help == nil ? 10 : 4)
            if let help { Text(L.t(help)).font(UI.font(11.5)).foregroundStyle(C.accentText).padding(.bottom, 10) }
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 24).padding(.vertical, 16)
        .background(C.surface, in: RoundedRectangle(cornerRadius: 4))
        .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(C.border, lineWidth: 1))
    }

    private func label(_ key: String) -> some View {
        Text(L.t(key)).font(UI.font(11.5)).foregroundStyle(C.textMuted).padding(.top, 4).padding(.bottom, 3)
    }

    private var general: some View {
        card("set.general") {
            label("set.language")
            FieldMenu(choices: [("auto", "\(L.t("set.language.auto"))")] + [("fr", "Français"), ("en", "English"), ("es", "Español"), ("it", "Italiano")],
                      selection: prefs.language) { prefs.language = $0 }
                .padding(.bottom, 8)
            label("set.appearance")
            HStack(spacing: 0) {
                ForEach(Appearance.allCases, id: \.self) { a in
                    let on = prefs.appearance == a
                    Button { prefs.appearance = a } label: {
                        Text(L.t("set.\(a.rawValue)")).font(UI.font(13, on ? .semibold : .regular)).foregroundStyle(on ? C.text : C.textMuted)
                            .frame(maxWidth: .infinity, minHeight: 28)
                            .background(on ? C.surface : .clear, in: RoundedRectangle(cornerRadius: 3))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(2).background(C.bgSunken, in: RoundedRectangle(cornerRadius: 4)).padding(.bottom, 10)
            CheckRow(label: L.t("set.notify"), on: $prefs.notify)
            CheckRow(label: L.t("set.awake"), on: $prefs.keepAwake)
        }
    }

    private var updates: some View {
        card("set.updates", help: "set.updates.help") {
            CheckRow(label: L.t("set.updates.auto"), on: $prefs.autoInstall)
            HStack(spacing: 12) {
                Text(updateText).font(UI.font(13)).foregroundStyle(C.textMuted).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Button(L.t("set.updates.now")) { updater.checkNow() }.buttonStyle(FlatButton()).disabled(updater.isBusy)
            }
            .padding(.vertical, 6)
        }
    }

    private var updateText: String {
        let version = updater.currentVersion
        switch updater.state {
        case .upToDate: return L.t("set.version.current", version)
        case .checking: return L.t("set.version.checking")
        case .available(let plan): return L.t("set.version.new", plan.target.version)
        case .downloading, .verifying, .installing: return L.t("set.version.busy")
        case .failed(let key): return updater.message(for: key)
        case .idle: return L.t("set.version", version, Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "")
        }
    }

    private var files: some View {
        card("set.files") {
            label("set.exists")
            FieldMenu(choices: ExistsPolicy.allCases.map { ($0, L.t("set.exists.\($0.rawValue)")) }, selection: prefs.exists) { prefs.exists = $0 }
                .padding(.bottom, 8)
            label("set.folder")
            DestinationMenu(prefs: prefs).padding(.bottom, 8)
            CheckRow(label: L.t("set.dates"), on: $prefs.keepDates)
            CheckRow(label: L.t("set.autostart"), on: $prefs.autoStart)
        }
    }

    private var compatible: some View {
        card("set.compat", help: "set.compat.help") {
            label("set.bitrate")
            FieldMenu(choices: [128, 192, 256, 320].map { ($0, "\($0) kb/s") }, selection: prefs.options.aacBitrate) { prefs.options.aacBitrate = $0 }
                .padding(.bottom, 8)
            CheckRow(label: L.t("set.stereo"), on: $prefs.options.addStereo)
            CheckRow(label: L.t("set.faststart"), on: $prefs.options.faststart)
        }
    }
}

struct FAQView: View {
    @ObservedObject var prefs: Prefs
    @State var question = 2

    var body: some View {
        VStack(spacing: 0) {
            TitleBar(title: L.t("faq.title"))
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(1...6, id: \.self) { n in
                        Button { question = n } label: {
                            Text(L.t("faq.q\(n)")).font(UI.font(13, question == n ? .semibold : .regular)).foregroundStyle(C.text)
                                .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 12).padding(.vertical, 9)
                                .background(question == n ? C.surfaceSelected : .clear, in: RoundedRectangle(cornerRadius: 4))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                }
                .padding(.horizontal, 8).padding(.vertical, 12)
                .frame(width: 299)
                .background(C.surfaceRaised)
                Rectangle().fill(C.border).frame(width: 1)
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        Text(L.t("faq.q\(question)")).font(UI.font(20, .bold)).foregroundStyle(C.textStrong)
                        ForEach(L.t("faq.a\(question)").components(separatedBy: "\n\n"), id: \.self) { paragraph in
                            Text(paragraph).font(UI.font(15)).lineSpacing(5).foregroundStyle(C.text)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 32).padding(.vertical, 28)
                }
                .background(C.bg)
            }
            .frame(height: 470)
        }
        .frame(width: 820)
        .background(C.bg)
        .ignoresSafeArea(.container, edges: .top)
        .id(prefs.language)
    }
}
