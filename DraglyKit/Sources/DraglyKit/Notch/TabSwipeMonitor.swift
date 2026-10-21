import AppKit
import SwiftUI

/// Watches two-finger horizontal trackpad swipes in its window and reports them as tab switches.
/// Over a horizontally scrollable view (the shelf, the calendar wheel) the view scrolls first; the tabs switch
/// only once it can't scroll further that way, as when swiping between pages in Safari.
public struct TabSwipeMonitor: NSViewRepresentable {
    private let isEnabled: Bool
    private let canGo: (TabSwipeTracker.Direction) -> Bool
    private let onOffset: (CGFloat) -> Void
    private let onSwitch: (TabSwipeTracker.Direction) -> Void

    public init(
        isEnabled: Bool,
        canGo: @escaping (TabSwipeTracker.Direction) -> Bool,
        onOffset: @escaping (CGFloat) -> Void,
        onSwitch: @escaping (TabSwipeTracker.Direction) -> Void
    ) {
        self.isEnabled = isEnabled
        self.canGo = canGo
        self.onOffset = onOffset
        self.onSwitch = onSwitch
    }

    public func makeNSView(context: Context) -> NSView {
        let view = NSView()
        context.coordinator.install(on: view)
        return view
    }

    public func updateNSView(_ nsView: NSView, context: Context) {
        context.coordinator.parent = self
    }

    public static func dismantleNSView(_ nsView: NSView, coordinator: Coordinator) {
        coordinator.remove()
    }

    public func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    @MainActor public final class Coordinator {
        fileprivate var parent: TabSwipeMonitor
        private var tracker = TabSwipeTracker()
        private var isTracking = false
        private var scroller: NSScrollView?
        private var checkedScroller = false
        private var monitor: Any?

        fileprivate init(parent: TabSwipeMonitor) {
            self.parent = parent
        }

        fileprivate func install(on view: NSView) {
            monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self, weak view] event in
                if let self, let window = view?.window, event.window === window {
                    self.handle(event, in: window)
                }
                return event
            }
        }

        fileprivate func remove() {
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
        }

        private func handle(_ event: NSEvent, in window: NSWindow) {
            // Only finger-driven trackpad phases; momentum after lifting the fingers is ignored.
            guard event.momentumPhase.isEmpty else { return }
            switch event.phase {
            case .began:
                isTracking = parent.isEnabled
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
                if let direction = tracker.update(fingerDeltaX: fingerDeltaX, deltaY: event.scrollingDeltaY, canGo: parent.canGo) {
                    parent.onSwitch(direction)
                }
                parent.onOffset(tracker.offset)
            case .ended, .cancelled:
                if isTracking { parent.onOffset(0) }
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
}
