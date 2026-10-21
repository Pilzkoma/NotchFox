import AppKit
import SwiftUI

public extension View {
    /// An AppKit drop target over this view's frame, placed as the topmost subview of the window's content view.
    ///
    /// SwiftUI's own drop targets in the notch window only respond where nothing is drawn above them, and AppKit
    /// views placed in the layout end up beneath SwiftUI's drawing layers; one on top of everything always
    /// receives the drag. Locations are in this view's coordinates with a top-left origin, matching SwiftUI's.
    func windowDropTarget(
        types: [NSPasteboard.PasteboardType],
        operation: @escaping (CGPoint) -> NSDragOperation,
        onUpdate: @escaping (CGPoint?) -> Void,
        onDrop: @escaping (CGPoint, NSPasteboard) -> Bool
    ) -> some View {
        background {
            WindowDropTarget(types: types, operation: operation, onUpdate: onUpdate, onDrop: onDrop)
        }
    }
}

private struct WindowDropTarget: NSViewRepresentable {
    let types: [NSPasteboard.PasteboardType]
    let operation: (CGPoint) -> NSDragOperation
    let onUpdate: (CGPoint?) -> Void
    let onDrop: (CGPoint, NSPasteboard) -> Bool

    func makeNSView(context: Context) -> AnchorView {
        let anchor = AnchorView()
        anchor.catcher.registerForDraggedTypes(types)
        return anchor
    }

    func updateNSView(_ anchor: AnchorView, context: Context) {
        anchor.catcher.operation = { operation(anchor.localPoint($0)) }
        anchor.catcher.onUpdate = { onUpdate($0.map(anchor.localPoint)) }
        anchor.catcher.onDrop = { onDrop(anchor.localPoint($0), $1) }
        DispatchQueue.main.async { anchor.syncCatcher() }
    }

    static func dismantleNSView(_ anchor: AnchorView, coordinator: ()) {
        anchor.detach()
    }

    /// Marks the target's place in the layout and keeps the catcher on top of the window aligned with it.
    final class AnchorView: NSView {
        let catcher = CatcherView()
        private var frameObservers: [NSObjectProtocol] = []

        override var isFlipped: Bool { true }
        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            detach()
            guard let content = window?.contentView else { return }
            content.addSubview(catcher, positioned: .above, relativeTo: nil)
            observeFrames(upTo: content)
            syncCatcher()
        }

        override func setFrameSize(_ newSize: NSSize) {
            super.setFrameSize(newSize)
            syncCatcher()
        }

        func syncCatcher() {
            guard let content = catcher.superview else { return }
            catcher.frame = convert(bounds, to: content)
        }

        func detach() {
            frameObservers.forEach(NotificationCenter.default.removeObserver)
            frameObservers = []
            catcher.removeFromSuperview()
        }

        /// Converts a window point into this view's top-left coordinates.
        func localPoint(_ windowPoint: NSPoint) -> CGPoint { convert(windowPoint, from: nil) }

        /// SwiftUI moves the hosting views above this one rather than this view itself, so follow all of them.
        private func observeFrames(upTo content: NSView) {
            var view: NSView? = self
            while let current = view, current !== content {
                current.postsFrameChangedNotifications = true
                frameObservers.append(NotificationCenter.default.addObserver(
                    forName: NSView.frameDidChangeNotification, object: current, queue: .main
                ) { [weak self] _ in
                    MainActor.assumeIsolated { self?.syncCatcher() }
                })
                view = current.superview
            }
        }
    }

    final class CatcherView: NSView {
        var operation: (NSPoint) -> NSDragOperation = { _ in [] }
        var onUpdate: (NSPoint?) -> Void = { _ in }
        var onDrop: (NSPoint, NSPasteboard) -> Bool = { _, _ in false }

        // Clicks pass through to the SwiftUI content beneath; only drags stop here.
        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation { update(sender) }
        override func draggingUpdated(_ sender: any NSDraggingInfo) -> NSDragOperation { update(sender) }
        override func draggingExited(_ sender: (any NSDraggingInfo)?) { onUpdate(nil) }

        override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool {
            onUpdate(nil)
            return onDrop(sender.draggingLocation, sender.draggingPasteboard)
        }

        private func update(_ sender: any NSDraggingInfo) -> NSDragOperation {
            onUpdate(sender.draggingLocation)
            return operation(sender.draggingLocation)
        }
    }
}
