import AppKit
import Combine
import QuartzCore
import SwiftUI

@MainActor
private final class IslandState: ObservableObject {
    @Published var appearance = IslandAppearance()
}

private struct IslandHost: View {
    @ObservedObject var state: IslandState
    let model: AppModel
    let actions: IslandActions
    var toggle: () -> Void
    var hover: (Bool) -> Void
    var contentHeightChanged: (CGFloat) -> Void
    var compactLayoutChanged: () -> Void

    var body: some View {
        IslandView(model: model, preferences: model.preferences, player: model.player, audio: model.audio,
                   externalMedia: model.externalMedia,
                   appearance: state.appearance,
                   actions: actions, toggle: toggle, hover: hover, contentHeightChanged: contentHeightChanged,
                   compactLayoutChanged: compactLayoutChanged)
    }
}

private final class IslandPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class IslandController: NSObject {
    private struct Layout: Equatable {
        var frame: NSRect
        var appearance: IslandAppearance

        func interpolated(to target: Layout, progress: CGFloat) -> Layout {
            func interpolate(_ start: CGFloat, _ end: CGFloat) -> CGFloat {
                start + (end - start) * progress
            }

            let width = interpolate(frame.width, target.frame.width)
            let height = interpolate(frame.height, target.frame.height)
            var appearance = target.appearance
            appearance.expansion = interpolate(self.appearance.expansion, appearance.expansion)
            appearance.cameraOffset = interpolate(self.appearance.cameraOffset, appearance.cameraOffset)
            return Layout(
                frame: NSRect(x: interpolate(frame.minX, target.frame.minX),
                              y: interpolate(frame.maxY, target.frame.maxY) - height,
                              width: width, height: height),
                appearance: appearance
            )
        }
    }

    private struct Resize {
        var start: Layout
        var startTime: CFTimeInterval
        var duration: CFTimeInterval
    }

    private let model: AppModel
    private let state = IslandState()
    private let panel = IslandPanel(
        contentRect: NSRect(x: 0, y: 0, width: 180, height: 30),
        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false
    )
    private var preferencesSubscription: AnyCancellable?
    private var closeTask: Task<Void, Never>?
    private var idleTask: Task<Void, Never>?
    private var displayLink: CADisplayLink?
    private var resize: Resize?
    private var localEvents: Any?
    private var globalEvents: Any?
    private var expanded = false
    private var pinned = false
    private var temporarilyRevealed = false
    private var ignoreHoverUntilExit = false
    private weak var activeScreen: NSScreen?
    private var targetLayout: Layout?
    private var contentHeight = IslandAppearance.initialContentHeight

    init(model: AppModel, actions: IslandActions) {
        self.model = model
        super.init()
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.isExcludedFromWindowsMenu = true
        panel.level = .statusBar
        panel.hasShadow = false
        panel.animationBehavior = .none
        panel.setAccessibilityTitle(String(localized: "Isleline island"))
        let host = NSHostingView(rootView: IslandHost(
            state: state, model: model, actions: actions,
            toggle: { [weak self] in self?.islandButtonPressed() },
            hover: { [weak self] over in self?.hover(over) },
            contentHeightChanged: { [weak self] height in
                Task { @MainActor in
                    guard let self, height != self.contentHeight else { return }
                    self.contentHeight = height
                    if self.expanded { self.refreshPosition() }
                }
            },
            compactLayoutChanged: { [weak self] in
                Task { @MainActor in self?.refreshPosition() }
            }
        ))
        host.sizingOptions = []
        host.autoresizingMask = [.width, .height]
        panel.contentView = host

        preferencesSubscription = model.preferences.objectWillChange.sink { [weak self] _ in
            Task { @MainActor in self?.preferencesChanged() }
        }
        localEvents = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .keyDown]) { [weak self] event in
            guard let self else { return event }
            if event.type == .keyDown, event.keyCode == 53, event.window === panel {
                collapse()
                return nil
            }
            if event.type == .leftMouseDown {
                if event.window === panel, expanded {
                    pinned = true
                } else if event.window !== panel, expanded, !panel.frame.contains(NSEvent.mouseLocation) {
                    collapse()
                }
            }
            return event
        }
        globalEvents = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.expanded, !self.panel.frame.contains(NSEvent.mouseLocation) else { return }
                self.collapse()
            }
        }
        preferencesChanged()
    }

    func invalidate() {
        if let localEvents { NSEvent.removeMonitor(localEvents) }
        if let globalEvents { NSEvent.removeMonitor(globalEvents) }
        closeTask?.cancel()
        idleTask?.cancel()
        stopResize()
        preferencesSubscription?.cancel()
        panel.orderOut(nil)
    }

    func toggle() {
        expanded ? collapse() : open()
    }

    func open(_ page: IslandPage? = nil) {
        if let page { model.page = page }
        closeTask?.cancel()
        temporarilyRevealed = !model.preferences.showIsland
        expanded = true
        pinned = true
        refreshPosition(relocate: true)
        panel.makeKeyAndOrderFront(nil)
    }

    func closeForDialog() {
        if expanded { collapse() }
    }

    func refreshPosition(relocate: Bool = false) {
        guard model.preferences.showIsland || temporarilyRevealed, !NSScreen.screens.isEmpty else {
            stopResize()
            targetLayout = nil
            panel.orderOut(nil)
            return
        }
        let candidate = selectedScreen()
        let staysOnScreen = !relocate && (expanded || state.appearance.expansion > 0)
        let screen = staysOnScreen && activeScreen.map({ NSScreen.screens.contains($0) }) == true
            ? activeScreen : candidate
        guard let screen else { return }
        let sameScreen = activeScreen == screen
        activeScreen = screen

        let wide = screen.frame
        let visible = screen.visibleFrame
        let cutout = camera(in: screen)
        let center = cutout.map { $0.midX } ?? wide.midX
        var appearance = IslandAppearance(cameraWidth: cutout?.width ?? 0, cameraHeight: cutout?.height ?? 0)
        let compact = CompactIslandContent(model: model).layout(cameraWidth: appearance.cameraWidth)
        appearance.expandedWidth = min(IslandAppearance.regularExpandedWidth, wide.width - 12)
        appearance.expandedHeight = min(contentHeight + appearance.cameraHeight, max(152, wide.height - 90))
        let top = appearance.isNotched ? wide.maxY : min(visible.maxY, wide.maxY - 24) - 5

        func layout(expanded: Bool) -> Layout {
            var appearance = appearance
            appearance.expanded = expanded
            appearance.expansion = expanded ? 1 : 0
            let width = expanded ? appearance.expandedWidth : min(compact.width, appearance.expandedWidth)
            let height = expanded ? appearance.expandedHeight : appearance.compactHeight
            let preferredCenter = !expanded && appearance.isNotched ? center - compact.cameraOffset : center
            let x = min(max(wide.minX + 6, preferredCenter - width / 2), wide.maxX - width - 6)
            if appearance.isNotched {
                appearance.cameraOffset = center - (x + width / 2)
            }
            return Layout(
                frame: NSRect(x: x, y: top - height, width: width, height: height),
                appearance: appearance
            )
        }

        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        let startsHidden = !panel.isVisible
        if startsHidden, expanded, !reduceMotion {
            applyLayout(layout(expanded: false))
        }
        let animate = !reduceMotion
            && (startsHidden ? expanded : sameScreen && abs(panel.frame.maxY - top) < 1)
        updateLayout(layout(expanded: expanded), on: screen, animate: animate)
        if !panel.isVisible, targetLayout != nil { panel.orderFrontRegardless() }
    }

    private func updateLayout(_ target: Layout, on screen: NSScreen, animate: Bool) {
        guard targetLayout != target || (!animate && resize != nil) else { return }
        targetLayout = target
        let start = Layout(frame: panel.frame, appearance: state.appearance)
        guard animate, start != target else {
            stopResize()
            finishLayout(target)
            return
        }

        let distance = abs(target.appearance.expansion - start.appearance.expansion)
        let duration = target.appearance.expanded ? 0.34 : 0.27
        resize = Resize(start: start, startTime: CACurrentMediaTime(), duration: 0.16 + (duration - 0.16) * distance)
        if displayLink == nil {
            let link = screen.displayLink(target: self, selector: #selector(resizeFrame(_:)))
            link.add(to: .main, forMode: .common)
            displayLink = link
        }
    }

    @objc private func resizeFrame(_ link: CADisplayLink) {
        guard let resize, let targetLayout else {
            stopResize()
            return
        }
        let time = max(0, (link.targetTimestamp - resize.startTime) / resize.duration)
        if time >= 1 {
            stopResize()
            finishLayout(targetLayout)
            return
        }
        let progress = CGFloat(time * time * (3 - 2 * time))
        applyLayout(resize.start.interpolated(to: targetLayout, progress: progress))
    }

    private func stopResize() {
        displayLink?.invalidate()
        displayLink = nil
        resize = nil
    }

    private func applyLayout(_ layout: Layout) {
        if state.appearance != layout.appearance { state.appearance = layout.appearance }
        if panel.frame != layout.frame { panel.setFrame(layout.frame, display: true) }
    }

    private func finishLayout(_ layout: Layout) {
        applyLayout(layout)
        if !layout.appearance.expanded, temporarilyRevealed {
            temporarilyRevealed = false
            if !model.preferences.showIsland {
                panel.orderOut(nil)
                targetLayout = nil
            }
        }
    }

    private func camera(in screen: NSScreen) -> CGRect? {
        guard screen.safeAreaInsets.top > 0,
              let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea,
              right.minX > left.maxX else { return nil }
        return CGRect(x: left.maxX, y: screen.frame.maxY - screen.safeAreaInsets.top,
                      width: right.minX - left.maxX, height: screen.safeAreaInsets.top)
    }

    private func selectedScreen() -> NSScreen? {
        let screens = NSScreen.screens
        switch model.preferences.display {
        case .primary:
            return screens.first
        case .withNotch:
            return screens.first { camera(in: $0) != nil } ?? screens.first
        case .pointer:
            return screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? screens.first
        }
    }

    private func preferencesChanged() {
        let preferences = model.preferences
        var collection: NSWindow.CollectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        if preferences.showInFullScreen { collection.insert(.fullScreenAuxiliary) }
        if panel.collectionBehavior != collection { panel.collectionBehavior = collection }
        if !preferences.showIsland { expanded = temporarilyRevealed && expanded }
        if !preferences.hover, expanded, !pinned { collapse() }
        refreshPosition()
        if preferences.display == .pointer && preferences.showIsland {
            if idleTask == nil {
                idleTask = Task { [weak self] in
                    while !Task.isCancelled {
                        try? await Task.sleep(for: .milliseconds(650))
                        guard let self, !Task.isCancelled else { return }
                        if !expanded, resize == nil { refreshPosition(relocate: true) }
                    }
                }
            }
        } else {
            idleTask?.cancel()
            idleTask = nil
        }
    }

    private func islandButtonPressed() {
        if expanded { collapse() }
        else { open() }
    }

    private func hover(_ over: Bool) {
        if !over { ignoreHoverUntilExit = false }
        guard model.preferences.hover else { return }
        if over {
            closeTask?.cancel()
            guard !expanded, !ignoreHoverUntilExit else { return }
            expanded = true
            pinned = false
            refreshPosition()
        } else if expanded && !pinned {
            closeTask?.cancel()
            closeTask = Task { [weak self] in
                try? await Task.sleep(for: .milliseconds(300))
                guard let self, !Task.isCancelled, !pinned,
                      !panel.frame.contains(NSEvent.mouseLocation) else { return }
                collapse()
            }
        }
    }

    private func collapse() {
        closeTask?.cancel()
        expanded = false
        pinned = false
        // Suppress another hover expansion until the pointer leaves the collapsed control.
        ignoreHoverUntilExit = true
        if panel.isKeyWindow { panel.resignKey() }
        refreshPosition()
        ignoreHoverUntilExit = panel.isVisible && panel.frame.contains(NSEvent.mouseLocation)
    }
}
