import AppKit
import SwiftUI

/// Watches two-finger horizontal trackpad swipes in the notch window and reports them as tab switches.
/// Over a horizontally scrollable view (the shelf, the calendar wheel) the view scrolls first; the tabs switch
/// only once it can't scroll further that way, as when swiping between pages in Safari.
///
/// It listens to the window's scroll events instead of placing an AppKit view in the layout: any platform view
/// there makes SwiftUI draw the following content in a layer above it, which hides drop targets from drags.
public extension View {
    func tabSwipe(
        isEnabled: Bool,
        acceptsWindow: @escaping (NSWindow) -> Bool,
        canGo: @escaping (TabSwipeTracker.Direction) -> Bool,
        onOffset: @escaping (CGFloat) -> Void,
        onSwitch: @escaping (TabSwipeTracker.Direction) -> Void
    ) -> some View {
        modifier(TabSwipeModifier(
            isEnabled: isEnabled, acceptsWindow: acceptsWindow, canGo: canGo, onOffset: onOffset, onSwitch: onSwitch))
    }
}

private struct TabSwipeModifier: ViewModifier {
    let isEnabled: Bool
    let acceptsWindow: (NSWindow) -> Bool
    let canGo: (TabSwipeTracker.Direction) -> Bool
    let onOffset: (CGFloat) -> Void
    let onSwitch: (TabSwipeTracker.Direction) -> Void
    @State private var monitor = TabSwipeEventMonitor()

    func body(content: Content) -> some View {
        content
            .onAppear {
                monitor.configure(acceptsWindow: acceptsWindow, canGo: canGo, onOffset: onOffset, onSwitch: onSwitch)
                monitor.isEnabled = isEnabled
                monitor.start()
            }
            .onDisappear { monitor.stop() }
            .onChange(of: isEnabled) { _, enabled in monitor.isEnabled = enabled }
    }
}

@MainActor private final class TabSwipeEventMonitor {
    var isEnabled = false
    private var acceptsWindow: (NSWindow) -> Bool = { _ in false }
    private var canGo: (TabSwipeTracker.Direction) -> Bool = { _ in false }
    private var onOffset: (CGFloat) -> Void = { _ in }
    private var onSwitch: (TabSwipeTracker.Direction) -> Void = { _ in }
    private var tracker = TabSwipeTracker()
    private var isTracking = false
    private var scroller: NSScrollView?
    private var checkedScroller = false
    private var monitor: Any?

    func configure(
        acceptsWindow: @escaping (NSWindow) -> Bool,
        canGo: @escaping (TabSwipeTracker.Direction) -> Bool,
        onOffset: @escaping (CGFloat) -> Void,
        onSwitch: @escaping (TabSwipeTracker.Direction) -> Void
    ) {
        self.acceptsWindow = acceptsWindow
        self.canGo = canGo
        self.onOffset = onOffset
        self.onSwitch = onSwitch
    }

    func start() {
        stop()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
            if let self, let window = event.window, self.acceptsWindow(window) {
                self.handle(event, in: window)
            }
            return event
        }
    }

    func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        isTracking = false
    }

    private func handle(_ event: NSEvent, in window: NSWindow) {
        // Only finger-driven trackpad phases; momentum after lifting the fingers is ignored.
        guard event.momentumPhase.isEmpty else { return }
        switch event.phase {
        case .began:
            isTracking = isEnabled
            scroller = window.contentView.flatMap { Self.horizontalScroller(in: $0, at: event.locationInWindow) }
            checkedScroller = false
            tracker.begin()
        case .changed where isTracking:
            // With natural scrolling the deltas already follow the fingers.
            let fingerDeltaX = event.isDirectionInvertedFromDevice ? event.scrollingDeltaX : -event.scrollingDeltaX
            if !checkedScroller, fingerDeltaX != 0 {
                checkedScroller = true
                if let scroller, Self.canScroll(scroller, fingerDeltaX: fingerDeltaX) {
                    isTracking = false
                    return
                }
            }
            if let direction = tracker.update(fingerDeltaX: fingerDeltaX, deltaY: event.scrollingDeltaY, canGo: canGo) {
                onSwitch(direction)
            }
            onOffset(tracker.offset)
        case .ended, .cancelled:
            if isTracking { onOffset(0) }
            isTracking = false
            tracker.end()
        default:
            break
        }
    }

    private static func horizontalScroller(in view: NSView, at point: NSPoint) -> NSScrollView? {
        guard !view.isHidden, view.convert(view.bounds, to: nil).contains(point) else { return nil }
        if let scrollView = view as? NSScrollView, let document = scrollView.documentView,
           document.frame.width > scrollView.contentView.bounds.width + 1 {
            return scrollView
        }
        for subview in view.subviews.reversed() {
            if let found = horizontalScroller(in: subview, at: point) { return found }
        }
        return nil
    }

    /// Fingers moving left scroll towards the end of the content, fingers moving right towards its start.
    private static func canScroll(_ scrollView: NSScrollView, fingerDeltaX: CGFloat) -> Bool {
        guard let document = scrollView.documentView else { return false }
        let visible = scrollView.contentView.bounds
        return fingerDeltaX < 0 ? visible.maxX < document.frame.maxX - 1 : visible.minX > document.frame.minX + 1
    }
}
