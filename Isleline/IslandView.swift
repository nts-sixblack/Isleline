import SwiftUI

struct IslandAppearance: Equatable {
    static let regularExpandedWidth: CGFloat = 444
    static let initialContentHeight: CGFloat = 290
    static let compactFlare: CGFloat = 9
    static let expandedFlare: CGFloat = 13

    var cameraWidth: CGFloat = 0
    var cameraHeight: CGFloat = 0
    var cameraOffset: CGFloat = 0
    var expanded = false
    var expansion: CGFloat = 0
    var expandedWidth = regularExpandedWidth
    var expandedHeight = initialContentHeight
    var compactHeight: CGFloat { max(cameraHeight, 29) }
    var isNotched: Bool { cameraWidth > 0 }
}

struct CompactIslandLayout: Equatable {
    let cameraWidth: CGFloat
    let hasIcon: Bool
    let hasDetail: Bool
    let hasWideDetail: Bool

    private var indicatorWidth: CGFloat { cameraWidth > 0 ? 49 : 39 }
    private var emptySideWidth: CGFloat { cameraWidth > 0 ? IslandAppearance.compactFlare : 0 }
    var leadingWidth: CGFloat { hasIcon ? indicatorWidth : emptySideWidth }
    var trailingWidth: CGFloat {
        if hasWideDetail { return cameraWidth > 0 ? 124 : 0 }
        return hasDetail ? indicatorWidth : emptySideWidth
    }
    var centerWidth: CGFloat { cameraWidth > 0 ? cameraWidth : (hasWideDetail ? 124 : 80) }
    var width: CGFloat { leadingWidth + centerWidth + trailingWidth }
    var cameraOffset: CGFloat { (leadingWidth - trailingWidth) / 2 }
}

struct CompactIslandContent {
    enum Icon {
        case logo
        case symbol(String)
    }

    let icon: Icon?
    let detail: String?
    let tint: Color
    var title: String? = nil
    var wideTitle = false
    var playback: ExternalPlayback?

    @MainActor
    init(model: AppModel) {
        if let notice = model.notice {
            icon = .symbol(notice.symbol)
            detail = notice.detail
            tint = Ink.mint
            title = notice.title
            wideTitle = detail == nil
        } else if model.preferences.showNowPlaying, model.player.playing {
            icon = .symbol("waveform")
            detail = nil
            tint = Ink.lilac
            title = model.player.title
            wideTitle = true
        } else if model.preferences.showNowPlaying,
                  let external = model.externalMedia.current,
                  external.track.playing || model.audio.playbackTitle == nil {
            icon = .symbol("waveform")
            detail = nil
            tint = Ink.lilac
            title = external.track.title
            wideTitle = true
            playback = external
        } else if model.preferences.showNowPlaying, let source = model.audio.playbackTitle {
            icon = .symbol("waveform")
            detail = nil
            tint = Ink.lilac
            title = source
            wideTitle = true
        } else if model.run.isRunning {
            icon = .symbol("timer")
            detail = clockText(model.remaining)
            tint = Ink.amber
        } else if model.preferences.showPowerAlerts, let battery = model.battery, battery.isLow {
            icon = .symbol(battery.symbol)
            detail = battery.percentage
            tint = Ink.amber
            title = String(localized: "Low battery")
        } else {
            icon = model.preferences.showCompactLogo ? .logo : nil
            detail = model.preferences.showCompactBattery ? model.battery?.percentage : nil
            tint = Ink.mint
        }
    }

    func layout(cameraWidth: CGFloat) -> CompactIslandLayout {
        CompactIslandLayout(cameraWidth: cameraWidth, hasIcon: icon != nil, hasDetail: detail != nil,
                            hasWideDetail: wideTitle)
    }
}

struct IslandOutline: Shape {
    var isNotched: Bool
    var expansion: CGFloat

    func path(in rect: CGRect) -> Path {
        let bottomRadius = min(13 + 10 * expansion, rect.height / 2, rect.width / 2)
        guard isNotched else {
            let topRadius = 15 + 6 * expansion
            return UnevenRoundedRectangle(
                topLeadingRadius: topRadius, bottomLeadingRadius: bottomRadius,
                bottomTrailingRadius: bottomRadius, topTrailingRadius: topRadius
            ).path(in: rect)
        }

        let compactFlare = IslandAppearance.compactFlare
        let flare = min(compactFlare + (IslandAppearance.expandedFlare - compactFlare) * expansion,
                        rect.height / 3, rect.width / 4)
        let left = rect.minX + flare
        let right = rect.maxX - flare
        let top = rect.minY
        let bottom = rect.maxY
        let radius = min(bottomRadius, (right - left) / 2, rect.height - flare)

        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: top))
        path.addQuadCurve(to: CGPoint(x: left, y: top + flare), control: CGPoint(x: left, y: top))
        path.addLine(to: CGPoint(x: left, y: bottom - radius))
        path.addQuadCurve(to: CGPoint(x: left + radius, y: bottom), control: CGPoint(x: left, y: bottom))
        path.addLine(to: CGPoint(x: right - radius, y: bottom))
        path.addQuadCurve(to: CGPoint(x: right, y: bottom - radius), control: CGPoint(x: right, y: bottom))
        path.addLine(to: CGPoint(x: right, y: top + flare))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: top), control: CGPoint(x: right, y: top))
        path.closeSubpath()
        return path
    }
}

struct IslandView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var preferences: Preferences
    @ObservedObject var player: LocalPlayer
    @ObservedObject var audio: SystemAudio
    @ObservedObject var externalMedia: ExternalMedia
    let appearance: IslandAppearance
    let actions: IslandActions
    var toggle: () -> Void
    var hover: (Bool) -> Void
    var contentHeightChanged: (CGFloat) -> Void
    var compactLayoutChanged: () -> Void = {}

    var body: some View {
        let compactContent = CompactIslandContent(model: model)
        let compactLayout = compactContent.layout(cameraWidth: appearance.cameraWidth)
        let progress = appearance.expansion
        let compactOpacity = 1 - fade(from: 0.04, to: 0.45, progress: progress)
        let expandedOpacity = fade(from: 0.26, to: 0.90, progress: progress)
        let expandedInteractive = appearance.expanded && expandedOpacity == 1

        GeometryReader { geometry in
            let contentScale = min(1, geometry.size.width / appearance.expandedWidth)
            ZStack(alignment: .top) {
                expanded
                    .frame(width: appearance.expandedWidth, height: appearance.expandedHeight - appearance.cameraHeight)
                    .scaleEffect(contentScale, anchor: .top)
                    .offset(y: -5 * (1 - expandedOpacity))
                    .padding(.top, appearance.cameraHeight)
                    .opacity(expandedOpacity)
                    .allowsHitTesting(expandedInteractive)
                    .accessibilityHidden(!expandedInteractive)

                compact(compactContent, layout: compactLayout)
                    .frame(width: compactLayout.width, height: appearance.compactHeight)
                    .offset(x: appearance.isNotched ? appearance.cameraOffset - compactLayout.cameraOffset : 0)
                    .opacity(compactOpacity)
                    .allowsHitTesting(!appearance.expanded && compactOpacity > 0)
                    .accessibilityHidden(appearance.expanded || compactOpacity == 0)
            }
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .top)
            .background {
                if appearance.isNotched {
                    VStack(spacing: 0) {
                        Color.black.frame(height: appearance.cameraHeight)
                        LinearGradient(stops: [
                            .init(color: .black, location: 0),
                            .init(color: Ink.panelTop, location: 0.25),
                            .init(color: Ink.background, location: 1)
                        ], startPoint: .top, endPoint: .bottom)
                        .opacity(progress)
                    }
                    .background(.black)
                } else {
                    LinearGradient(colors: [Ink.panelTop, Ink.background], startPoint: .top, endPoint: .bottom)
                        .opacity(progress)
                        .background(Ink.background)
                }
            }
            .overlay {
                if !appearance.isNotched {
                    shape.stroke(Ink.edge, lineWidth: 2).allowsHitTesting(false)
                }
            }
            .clipShape(shape)
            .contentShape(Rectangle())
            .onHover(perform: hover)
            .contextMenu { islandMenu }
        }
        .ignoresSafeArea()
        .preferredColorScheme(.dark)
        .onChange(of: compactLayout) { compactLayoutChanged() }
    }

    private func fade(from start: CGFloat, to end: CGFloat, progress: CGFloat) -> CGFloat {
        let time = min(1, max(0, (progress - start) / (end - start)))
        return time * time * (3 - 2 * time)
    }

    private var shape: IslandOutline {
        IslandOutline(isNotched: appearance.isNotched, expansion: appearance.expansion)
    }

    private func compact(_ content: CompactIslandContent, layout: CompactIslandLayout) -> some View {
        Button(action: toggle) {
            HStack(spacing: 0) {
                Group {
                    if content.playback != nil {
                        Color.clear
                    } else {
                        switch content.icon {
                        case .symbol(let symbol):
                            Image(systemName: symbol)
                                .font(.system(size: 12, weight: .semibold))
                        case .logo:
                            Image("StatusGlyph").resizable().scaledToFit().frame(width: 16, height: 15)
                        case nil:
                            Color.clear
                        }
                    }
                }
                .foregroundStyle(content.tint)
                .frame(width: layout.leadingWidth)
                .accessibilityHidden(true)

                Group {
                    if appearance.isNotched {
                        Color.clear.accessibilityHidden(true)
                    } else {
                        Text(content.title ?? "Isleline")
                            .font(.system(size: 11, weight: .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                }
                .frame(width: layout.centerWidth)

                Group {
                    if appearance.isNotched, content.wideTitle, let title = content.title {
                        Text(title)
                            .font(.system(size: 11, weight: .semibold))
                            .lineLimit(1)
                            .padding(.horizontal, 9)
                            .foregroundStyle(content.tint)
                    } else if let detail = content.detail {
                        Text(detail)
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .foregroundStyle(content.tint)
                    } else {
                        Color.clear
                    }
                }
                .frame(width: layout.trailingWidth)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(Ink.primary)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Open Isleline"))
        .accessibilityValue(Text([content.title, content.detail].compactMap { $0 }.joined(separator: " ")))
        .help(String(localized: "Open Isleline"))
        .overlay(alignment: .leading) {
            if let playback = content.playback {
                ExternalPlaybackButton(playback: playback, externalMedia: externalMedia, compact: true)
                    .frame(width: layout.leadingWidth)
            }
        }
    }

    private var expanded: some View {
        ScrollView {
            VStack(spacing: 11) {
                expandedHeader
                tabs
                if preferences.showNowPlaying, model.page != .audio {
                    nowPlayingShortcut
                }
                ContentPage(model: model, page: model.page, actions: actions)

                if let notice = model.notice {
                    HStack(spacing: 8) {
                        Label(notice.title, systemImage: notice.symbol).lineLimit(1)
                        Spacer(minLength: 3)
                        if let fraction = notice.fraction { Meter(fraction: fraction).frame(width: 44) }
                        if let detail = notice.detail { Text(detail).monospacedDigit() }
                    }
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Ink.mint)
                    .accessibilityElement(children: .combine)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, appearance.isNotched ? 16 + IslandAppearance.expandedFlare : 16)
            .padding(.top, 12)
            .padding(.bottom, 14)
            .onGeometryChange(for: CGFloat.self) { ceil($0.size.height) } action: { height in
                contentHeightChanged(height)
            }
        }
        .defaultScrollAnchor(.top)
        .scrollBounceBehavior(.basedOnSize)
        .id(model.page)
        .foregroundStyle(Ink.primary)
    }

    @ViewBuilder
    private var nowPlayingShortcut: some View {
        if !player.playing, let playback = externalMedia.current {
            ExternalPlaybackRow(playback: playback, externalMedia: externalMedia)
        } else if let title = player.playing ? player.title : audio.playbackTitle {
            Button {
                model.page = .audio
            } label: {
                HStack(spacing: 9) {
                    Image(systemName: "waveform")
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(.system(size: 12, weight: .semibold))
                        if player.playing, !player.artist.isEmpty {
                            Text(player.artist).font(.system(size: 11)).foregroundStyle(Ink.secondary)
                        }
                    }
                    .lineLimit(1)
                    Spacer(minLength: 3)
                    if player.playing {
                        Text(clockText(Int(player.position))).monospacedDigit()
                    }
                    Image(systemName: "chevron.right").font(.system(size: 9, weight: .semibold))
                }
                .font(.system(size: 11))
                .foregroundStyle(Ink.lilac)
                .padding(.horizontal, 11)
                .padding(.vertical, 7)
            }
            .buttonStyle(TileButtonStyle())
            .accessibilityHint(Text("Audio"))
        }
    }

    private var expandedHeader: some View {
        HStack(spacing: 9) {
            IsleMark(size: 29)
            Text("Isleline")
                .font(.system(size: 17, weight: .semibold))
                .tracking(-0.4)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            IconButton(symbol: "gearshape", label: String(localized: "Settings"), action: actions.showSettings)
            Menu {
                islandMenu
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Ink.secondary)
                    .frame(width: 30, height: 30)
                    .background(.white.opacity(0.035), in: RoundedRectangle(cornerRadius: 9))
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help(Text("Island options"))
            .accessibilityLabel(Text("Island options"))
            IconButton(symbol: "chevron.up", label: String(localized: "Collapse Isleline"), action: toggle)
        }
    }

    @ViewBuilder
    private var islandMenu: some View {
        Button("Open Isleline Dashboard", action: actions.showDashboard)
        Button("Settings…", action: actions.showSettings)
        Divider()
        Button("Quit Isleline", action: actions.quit)
    }

    private var tabs: some View {
        HStack(spacing: 3) {
            ForEach(IslandPage.allCases) { page in
                let selected = page == model.page
                Button { model.page = page } label: {
                    Label(page.title, systemImage: page.symbol)
                        .font(.system(size: 11, weight: selected ? .semibold : .medium))
                        .foregroundStyle(selected ? page.tint : Ink.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.74)
                        .padding(.horizontal, 3)
                        .frame(maxWidth: .infinity)
                        .frame(height: 28)
                        .background(selected ? page.tint.opacity(0.11) : .clear,
                                    in: RoundedRectangle(cornerRadius: 8))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(3)
        .background(.black.opacity(0.29), in: RoundedRectangle(cornerRadius: 11))
        .overlay { RoundedRectangle(cornerRadius: 11).strokeBorder(Ink.edge, lineWidth: 1).allowsHitTesting(false) }
    }
}
