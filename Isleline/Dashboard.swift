import SwiftUI
import ServiceManagement

enum DashboardPage: Hashable, CaseIterable {
    case today, audio, focus, shelf, settings, about

    init(_ page: IslandPage) {
        switch page {
        case .today: self = .today
        case .audio: self = .audio
        case .focus: self = .focus
        case .shelf: self = .shelf
        }
    }

    var islandPage: IslandPage? {
        switch self {
        case .today: .today
        case .audio: .audio
        case .focus: .focus
        case .shelf: .shelf
        case .settings, .about: nil
        }
    }

    var title: String {
        if let islandPage { return islandPage.title }
        return self == .settings ? String(localized: "Settings") : String(localized: "About")
    }

    var symbol: String {
        islandPage?.symbol ?? (self == .settings ? "gearshape" : "info.circle")
    }

    var detail: String {
        switch self {
        case .today: String(localized: "Power, time, and sound at a glance.")
        case .audio: String(localized: "Play audio files and adjust the sound output.")
        case .focus: String(localized: "Set a timer, take a break, and keep a quick note.")
        case .shelf: String(localized: "Keep files within reach as you switch between apps.")
        case .settings: String(localized: "Choose where Isleline appears and how it opens.")
        case .about: String(localized: "App information, privacy, and help.")
        }
    }
}

@MainActor
final class DashboardState: ObservableObject {
    @Published var page: DashboardPage = .today
}

struct Dashboard: View {
    @ObservedObject var state: DashboardState
    @ObservedObject var model: AppModel
    let actions: IslandActions
    var openIsland: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Rectangle().fill(Ink.edge).frame(width: 1)
            VStack(alignment: .leading, spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(state.page.title)
                                .font(.system(size: 34, weight: .semibold))
                                .tracking(-1.2)
                                .accessibilityAddTraits(.isHeader)
                            Text(state.page.detail)
                                .font(.system(size: 13))
                                .foregroundStyle(Ink.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        if let page = state.page.islandPage {
                            ContentPage(model: model, page: page, actions: actions) { state.page = DashboardPage($0) }
                            if page == .today {
                                Label("Click the island at the top of your screen to open Isleline.",
                                      systemImage: "cursorarrow")
                                    .font(.system(size: 11))
                                    .foregroundStyle(Ink.secondary)
                                    .padding(.top, 2)
                            }
                        } else if state.page == .settings {
                            SettingsPage(model: model, preferences: model.preferences)
                        } else {
                            AboutPage()
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .padding(.horizontal, 24)
                    .padding(.top, 27)
                    .padding(.bottom, 20)
                }
                .id(state.page)
            }
            .background {
                RadialGradient(colors: [Ink.panelTop, Ink.background], center: .topTrailing,
                               startRadius: 0, endRadius: 430)
            }
        }
        .foregroundStyle(Ink.primary)
        .background(Ink.background)
        .preferredColorScheme(.dark)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 9) {
                IsleMark(size: 34)
                Text("Isleline").font(.system(size: 19, weight: .semibold)).tracking(-0.5)
            }
            .padding(.bottom, 13)

            ForEach(DashboardPage.allCases, id: \.self) { page in
                if page == .settings {
                    Rectangle().fill(Ink.edge).frame(height: 1).padding(.vertical, 8)
                }
                let selected = state.page == page
                Button {
                    state.page = page
                    if let islandPage = page.islandPage { model.page = islandPage }
                } label: {
                    Label(page.title, systemImage: page.symbol)
                        .font(.system(size: 13, weight: selected ? .semibold : .medium))
                        .foregroundStyle(selected ? Ink.mint : Ink.secondary)
                        .lineLimit(1)
                        .padding(.horizontal, 9)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .frame(height: 32)
                        .background(selected ? Ink.mint.opacity(0.11) : .clear, in: RoundedRectangle(cornerRadius: 8))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }

            Spacer()

            ActionButton(title: String(localized: "Open island"), symbol: "arrow.up.to.line", action: openIsland)
        }
        .padding(14)
        .padding(.top, 6)
        .frame(width: 159)
        .background(Color.black.opacity(0.12))
    }
}

struct SettingsPage: View {
    @ObservedObject var model: AppModel
    @ObservedObject var preferences: Preferences

    var body: some View {
        VStack(spacing: 12) {
            Card {
                VStack(alignment: .leading, spacing: 10) {
                    MetricHeader(symbol: "display", title: String(localized: "Island"))
                    Toggle("Show the island", isOn: $preferences.showIsland)
                    if !preferences.showIsland {
                        Text("Open Isleline again from Finder or Spotlight to restore the island.")
                            .font(.system(size: 11))
                            .foregroundStyle(Ink.secondary)
                    }
                    Toggle("Expand on hover", isOn: $preferences.hover)
                    Toggle("Show in full-screen Spaces", isOn: $preferences.showInFullScreen)
                    Picker("Display", selection: $preferences.display) {
                        ForEach(DisplayChoice.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.menu)
                }
            }
            Card(tint: Ink.lilac) {
                VStack(alignment: .leading, spacing: 10) {
                    MetricHeader(symbol: "waveform", title: String(localized: "Automatic activity"), tint: Ink.lilac)
                    Toggle("Show now playing", isOn: $preferences.showNowPlaying)
                    Toggle("Show volume changes near the island", isOn: $preferences.showHUD)
                    Toggle("Show audio output changes", isOn: $preferences.showOutputChanges)
                    Toggle("Show charging and low battery alerts", isOn: $preferences.showPowerAlerts)
                }
            }
            Card {
                VStack(alignment: .leading, spacing: 10) {
                    MetricHeader(symbol: "capsule", title: String(localized: "Compact island"))
                    Toggle("Show Isleline icon", isOn: $preferences.showCompactLogo)
                    Toggle("Show battery percentage", isOn: $preferences.showCompactBattery)
                }
            }
            ExternalMediaSettings(media: model.externalMedia)
            Card(tint: Ink.lilac) {
                VStack(alignment: .leading, spacing: 10) {
                    MetricHeader(symbol: "bolt", title: String(localized: "Startup"), tint: Ink.lilac)
                    Toggle("Open at login", isOn: Binding(
                        get: {
                            preferences.loginStatus == .enabled || preferences.loginStatus == .requiresApproval
                        },
                        set: {
                            do { try preferences.setLogin($0) }
                            catch { model.error = error.localizedDescription }
                        }
                    ))
                    .disabled(preferences.loginStatus == .notFound)
                    if preferences.loginStatus == .requiresApproval {
                        Text("Approve Isleline in System Settings to finish enabling startup.")
                            .font(.system(size: 11))
                            .foregroundStyle(Ink.secondary)
                        ActionButton(title: String(localized: "Open Login Items"), symbol: "arrow.up.right", tint: Ink.lilac) {
                            SMAppService.openSystemSettingsLoginItems()
                        }
                    } else if preferences.loginStatus == .notFound {
                        Text("Move Isleline to Applications to configure startup.")
                            .font(.system(size: 11))
                            .foregroundStyle(Ink.secondary)
                    }
                }
            }
            Card(tint: Ink.amber) {
                VStack(alignment: .leading, spacing: 10) {
                    MetricHeader(symbol: "timer", title: String(localized: "Focus timer"), tint: Ink.amber)
                    Stepper(value: $preferences.workMinutes, in: 1...90) {
                        Text("Focus duration: \(preferences.workMinutes) min")
                    }
                    Stepper(value: $preferences.restMinutes, in: 1...30) {
                        Text("Break duration: \(preferences.restMinutes) min")
                    }
                    Toggle("Notify when a timer finishes", isOn: Binding(
                        get: { preferences.notifications }, set: model.setNotifications
                    ))
                }
            }
        }
        .font(.system(size: 12))
        .toggleStyle(.switch)
        .controlSize(.small)
        .tint(Ink.mint)
        .onChange(of: preferences.workMinutes) { model.refreshDuration() }
        .onChange(of: preferences.restMinutes) { model.refreshDuration() }
        .onAppear { preferences.refreshLogin() }
    }
}

private struct ExternalMediaSettings: View {
    @ObservedObject var media: ExternalMedia

    var body: some View {
        Card(tint: Ink.lilac) {
            VStack(alignment: .leading, spacing: 10) {
                MetricHeader(symbol: "play.circle", title: String(localized: "Spotify and YouTube"), tint: Ink.lilac)
                ForEach(ExternalMediaSource.allCases) { source in
                    HStack {
                        Text(source.name)
                        Spacer()
                        let connected = media.connected.contains(source)
                        Button(connected ? String(localized: "Disconnect") : String(localized: "Connect")) {
                            media.changeConnection(source)
                        }
                        .accessibilityLabel(Text(connected
                            ? String(localized: "Disconnect \(source.name)")
                            : String(localized: "Connect \(source.name)")))
                        .disabled(media.pendingConnection != nil)
                    }
                }
                Text("YouTube requires Allow JavaScript from Apple Events in Chrome’s View → Developer menu or in Safari → Settings → Developer.")
                    .font(.system(size: 11))
                    .foregroundStyle(Ink.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if let message = media.connectionMessage {
                    Text(message)
                        .font(.system(size: 11))
                        .foregroundStyle(Ink.amber)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

struct AboutPage: View {
    private let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"

    var body: some View {
        VStack(spacing: 12) {
            Card {
                HStack(spacing: 12) {
                    IsleMark(size: 43)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Isleline").font(.system(size: 17, weight: .semibold))
                        Text("Version \(version)").font(.system(size: 11)).foregroundStyle(Ink.secondary)
                    }
                }
            }
            Card {
                VStack(alignment: .leading, spacing: 8) {
                    MetricHeader(symbol: "lock.shield", title: String(localized: "Privacy policy"))
                    Text("Isleline does not collect, transmit, or track personal data. Files you import, notes, timer state, and preferences are stored on this Mac. You can remove imported copies from the Shelf and clear your note from Focus.")
                        .font(.system(size: 12))
                        .foregroundStyle(Ink.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    if let privacy = website("IslelinePrivacyURL") {
                        Link("Privacy policy online", destination: privacy)
                    }
                }
            }
            Card(tint: Ink.lilac) {
                VStack(alignment: .leading, spacing: 8) {
                    MetricHeader(symbol: "questionmark.circle", title: String(localized: "Help"), tint: Ink.lilac)
                    Text("Click the island to expand it. Right-click the island to open the dashboard, settings or quit. For a fixed-volume audio device, adjust the volume on the device itself.")
                        .font(.system(size: 12))
                        .foregroundStyle(Ink.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    if let support = website("IslelineSupportURL") {
                        Link("Support website", destination: support)
                    }
                }
            }
        }
    }

    private func website(_ key: String) -> URL? {
        guard let value = Bundle.main.object(forInfoDictionaryKey: key) as? String,
              let url = URL(string: value), url.scheme == "https", url.host != nil else { return nil }
        return url
    }
}
