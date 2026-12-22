import AppKit
import OSLog
import SwiftUI

public extension View {
    /// An AppKit drop target over this view's frame that works in the notch window.
    ///
    /// SwiftUI's own drop targets there only respond where nothing is drawn above them, and AppKit views placed in
    /// the layout end up beneath SwiftUI's drawing layers. So each window gets one `WindowDropRouter` above the
    /// whole content, outside the SwiftUI hosting view, and it hands each drag to the target under the pointer.
    /// Locations are in this view's coordinates with a top-left origin, matching SwiftUI's.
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

    func makeNSView(context: Context) -> DropAnchorView { DropAnchorView() }

    func updateNSView(_ anchor: DropAnchorView, context: Context) {
        anchor.types = types
        anchor.operation = operation
        anchor.onUpdate = onUpdate
        anchor.onDrop = onDrop
    }

    static func dismantleNSView(_ anchor: DropAnchorView, coordinator: ()) {
        anchor.unregister()
    }
}

/// Marks a drop target's place in the layout. It never receives drags itself: the window's router asks it, at
/// drag time, whether the pointer is inside its current bounds, so layout changes can't leave it stale.
final class DropAnchorView: NSView {
    var types: [NSPasteboard.PasteboardType] = [] {
        didSet { if types != oldValue { router?.refreshTypes() } }
    }
    var operation: (CGPoint) -> NSDragOperation = { _ in [] }
    var onUpdate: (CGPoint?) -> Void = { _ in }
    var onDrop: (CGPoint, NSPasteboard) -> Bool = { _, _ in false }

    private weak var router: WindowDropRouter?

    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        unregister()
        guard let window else { return }
        router = WindowDropRouter.router(for: window)
        router?.add(self)
    }

    func unregister() {
        router?.remove(self)
        router = nil
    }

    /// Converts a window point into this view's top-left coordinates.
    func localPoint(_ windowPoint: NSPoint) -> CGPoint { convert(windowPoint, from: nil) }

    /// Whether a drag at this window point is meant for this target.
    func accepts(windowPoint: NSPoint, pasteboardTypes: [NSPasteboard.PasteboardType]) -> Bool {
        window != nil && !isHiddenOrHasHiddenAncestor
            && bounds.contains(localPoint(windowPoint))
            && !Set(types).isDisjoint(with: pasteboardTypes)
    }
}

/// One per window, covering the whole window above the content view. Dispatches drags to the anchors.
final class WindowDropRouter: NSView {
    private static let logger = Logger(subsystem: "com.lasse.notchfox", category: "WindowDropRouter")
    private static let routers = NSMapTable<NSWindow, WindowDropRouter>.weakToStrongObjects()

    private var anchors: [Weak] = []
    private weak var current: DropAnchorView?

    static func router(for window: NSWindow) -> WindowDropRouter {
        let router = routers.object(forKey: window) ?? {
            let created = WindowDropRouter()
            routers.setObject(created, forKey: window)
            return created
        }()
        router.install(in: window)
        return router
    }

    /// Sits in the content view's superview (the window frame), above the SwiftUI hosting view: SwiftUI doesn't
    /// support foreign subviews inside its hosting view. Re-run on every registration so it stays on top.
    private func install(in window: NSWindow) {
        guard let content = window.contentView else { return }
        let host = content.superview ?? content
        frame = host.bounds
        autoresizingMask = [.width, .height]
        if host === content {
            content.addSubview(self, positioned: .above, relativeTo: nil)
        } else {
            host.addSubview(self, positioned: .above, relativeTo: content)
        }
    }

    func add(_ anchor: DropAnchorView) {
        anchors.removeAll { $0.view == nil || $0.view === anchor }
        anchors.append(Weak(view: anchor))
        refreshTypes()
        Self.logger.debug("Drop target added (\(self.anchors.count) in window)")
    }

    func remove(_ anchor: DropAnchorView) {
        anchors.removeAll { $0.view == nil || $0.view === anchor }
        if current === anchor { current = nil }
        refreshTypes()
    }

    func refreshTypes() {
        unregisterDraggedTypes()
        let types = Set(anchors.compactMap(\.view).flatMap(\.types))
        if !types.isEmpty { registerForDraggedTypes(Array(types)) }
    }

    /// The most recently added target under the point wins, matching SwiftUI's drawing order for overlaps.
    func target(at windowPoint: NSPoint, pasteboardTypes: [NSPasteboard.PasteboardType]) -> DropAnchorView? {
        anchors.reversed().compactMap(\.view).first {
            $0.accepts(windowPoint: windowPoint, pasteboardTypes: pasteboardTypes)
        }
    }

    // Clicks pass through to the content beneath; only drags stop here.
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation {
        let operation = update(sender)
        if current == nil { Self.logger.info("Drag entered the window outside every drop target") }
        return operation
    }

    override func draggingUpdated(_ sender: any NSDraggingInfo) -> NSDragOperation { update(sender) }

    override func draggingExited(_ sender: (any NSDraggingInfo)?) {
        current?.onUpdate(nil)
        current = nil
    }

    override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool {
        let point = sender.draggingLocation
        current?.onUpdate(nil)
        current = nil
        guard let anchor = target(at: point, pasteboardTypes: sender.draggingPasteboard.types ?? []) else {
            Self.logger.notice("Drop at \(point.debugDescription) matched no drop target")
            return false
        }
        let accepted = anchor.onDrop(anchor.localPoint(point), sender.draggingPasteboard)
        Self.logger.info("Drop handled: \(accepted)")
        return accepted
    }

    private func update(_ sender: any NSDraggingInfo) -> NSDragOperation {
        let point = sender.draggingLocation
        let anchor = target(at: point, pasteboardTypes: sender.draggingPasteboard.types ?? [])
        if anchor !== current {
            current?.onUpdate(nil)
            current = anchor
        }
        guard let anchor else { return [] }
        let local = anchor.localPoint(point)
        anchor.onUpdate(local)
        return anchor.operation(local)
    }

    private struct Weak {
        weak var view: DropAnchorView?
    }
}

public extension NSPasteboard {
    /// The dragged content as item providers, for drop handlers written against `NSItemProvider`: files and links
    /// first, then promised files, plain text, and raw image data, in the order ShelfDropService prefers.
    func dropItemProviders() -> [NSItemProvider] {
        if let urls = readObjects(forClasses: [NSURL.self]) as? [URL], !urls.isEmpty {
            return urls.map { NSItemProvider(object: $0 as NSURL) }
        }
        let promised = PromisedFiles.providers(from: self)
        if !promised.isEmpty { return promised }
        if let text = string(forType: .string) {
            return [NSItemProvider(object: text as NSString)]
        }
        for type in [NSPasteboard.PasteboardType.png, .tiff] {
            if let data = data(forType: type) {
                return [NSItemProvider(item: data as NSData, typeIdentifier: type.rawValue)]
            }
        }
        return []
    }
}
