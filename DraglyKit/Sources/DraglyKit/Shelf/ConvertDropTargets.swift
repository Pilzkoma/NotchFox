import AppKit
import SwiftUI

/// The notch's "Convert" card, styled like the AirDrop card. While files hover over it, it widens to show
/// a tile per format the files can become; dropping on a tile converts immediately. The card's circle shows
/// the conversion's progress afterwards.
///
/// One drop target covers the whole card and tracks the drag location; the tile under the pointer is found
/// from the tiles' frames. It is an AppKit view attached on top of the notch window's content: SwiftUI drop
/// targets and in-place AppKit views both end up beneath SwiftUI's drawing layers there and never see the drag.
public struct ConvertDropTargets: View {
    private let formats: [OutputFormat]
    @Binding private var isTargeted: Bool
    private let onDrop: (OutputFormat, [URL]) -> Void

    @State private var dragLocation: CGPoint?
    @State private var isExpanded = false
    @State private var collapseTask: Task<Void, Never>?
    @State private var cardHeight: CGFloat = 0
    @State private var tileFrames: [OutputFormat: CGRect] = [:]
    private let coordinator = ConversionCoordinator.shared

    private nonisolated static let space = "ConvertCard"
    private static let tileSize = CGSize(width: 50, height: 42)
    private static let spacing: CGFloat = 6
    private static let padding: CGFloat = 12

    /// - Parameter formats: the formats every file being dragged can become; empty when none or not dragging.
    public init(
        formats: [OutputFormat],
        isTargeted: Binding<Bool>,
        onDrop: @escaping (OutputFormat, [URL]) -> Void
    ) {
        self.formats = formats
        self._isTargeted = isTargeted
        self.onDrop = onDrop
    }

    public var body: some View {
        ZStack {
            CardBackground(isHighlighted: showsTiles)
            if showsTiles {
                tileGrid
                    .transition(.scale(scale: 0.85).combined(with: .opacity))
            } else {
                CardLabel(phase: coordinator.activity?.phase, cannotConvert: isExpanded && formats.isEmpty)
                    .transition(.opacity)
            }
        }
        .frame(width: cardWidth)
        .frame(maxHeight: .infinity)
        .coordinateSpace(name: Self.space)
        .background {
            FileDropCatcher(
                operation: { hoveredFormat(at: $0) == nil ? [] : .copy },
                onUpdate: { dragLocation = $0 },
                onDrop: drop)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { cardHeight = $0 }
        .animation(.spring(response: 0.38, dampingFraction: 0.78), value: showsTiles)
        .onChange(of: dragLocation != nil) { _, hovering in updateHover(hovering) }
        // The notch is always black, whatever the system appearance.
        .environment(\.colorScheme, .dark)
        .accessibilityLabel("Convert")
        .accessibilityHint("Drag files here to convert them")
    }

    private var showsTiles: Bool { isExpanded && !formats.isEmpty }

    private var columnCount: Int { min(4, max(formats.count, 1)) }

    /// Square like the AirDrop card when collapsed; wide enough for the tiles when expanded.
    private var cardWidth: CGFloat? {
        guard cardHeight > 0 else { return nil }
        guard showsTiles else { return cardHeight }
        let columns = CGFloat(columnCount)
        let tilesWidth = columns * Self.tileSize.width + (columns - 1) * Self.spacing + 2 * Self.padding
        return max(cardHeight, tilesWidth)
    }

    private var tileGrid: some View {
        let columns = Array(repeating: GridItem(.fixed(Self.tileSize.width), spacing: Self.spacing), count: columnCount)
        let hovered = dragLocation.flatMap(hoveredFormat(at:))
        return LazyVGrid(columns: columns, spacing: Self.spacing) {
            ForEach(formats) { format in
                FormatTile(format: format, isTargeted: hovered == format)
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: {
                        tileFrames[format] = $0
                    }
                    .accessibilityLabel("Convert to \(format.displayName)")
            }
        }
        .padding(Self.padding)
    }

    private func hoveredFormat(at point: CGPoint) -> OutputFormat? {
        guard showsTiles else { return nil }
        return formats.first { tileFrames[$0]?.contains(point) ?? false }
    }

    /// Expands at once on hover; collapses after a short delay so brief exits don't flicker.
    private func updateHover(_ hovering: Bool) {
        isTargeted = hovering
        collapseTask?.cancel()
        if hovering {
            isExpanded = true
            return
        }
        collapseTask = Task {
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            isExpanded = false
        }
    }

    private func drop(at point: CGPoint, urls: [URL]) -> Bool {
        guard let format = hoveredFormat(at: point), !urls.isEmpty else { return false }
        collapseTask?.cancel()
        isExpanded = false
        onDrop(format, urls)
        return true
    }
}

/// Places a file drop target over this view's frame as the topmost subview of the window's content view.
/// Reports drag locations in this view's coordinates, top-left origin, matching SwiftUI's.
private struct FileDropCatcher: NSViewRepresentable {
    let operation: (CGPoint) -> NSDragOperation
    let onUpdate: (CGPoint?) -> Void
    let onDrop: (CGPoint, [URL]) -> Bool

    func makeNSView(context: Context) -> AnchorView { AnchorView() }

    func updateNSView(_ anchor: AnchorView, context: Context) {
        anchor.catcher.operation = { operation(anchor.localPoint($0)) }
        anchor.catcher.onUpdate = { onUpdate($0.map(anchor.localPoint)) }
        anchor.catcher.onDrop = { onDrop(anchor.localPoint($0), $1) }
        DispatchQueue.main.async { anchor.syncCatcher() }
    }

    static func dismantleNSView(_ anchor: AnchorView, coordinator: ()) {
        anchor.catcher.removeFromSuperview()
    }

    final class AnchorView: NSView {
        let catcher = CatcherView()
        override var isFlipped: Bool { true }
        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let content = window?.contentView else { return catcher.removeFromSuperview() }
            content.addSubview(catcher, positioned: .above, relativeTo: nil)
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

        /// Converts a window point into this view's top-left coordinates.
        func localPoint(_ windowPoint: NSPoint) -> CGPoint { convert(windowPoint, from: nil) }
    }

    final class CatcherView: NSView {
        var operation: (NSPoint) -> NSDragOperation = { _ in [] }
        var onUpdate: (NSPoint?) -> Void = { _ in }
        var onDrop: (NSPoint, [URL]) -> Bool = { _, _ in false }

        override init(frame: NSRect) {
            super.init(frame: frame)
            registerForDraggedTypes([.fileURL])
        }

        required init?(coder: NSCoder) { nil }

        // Clicks pass through to the SwiftUI content beneath; only drags stop here.
        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation { update(sender) }
        override func draggingUpdated(_ sender: any NSDraggingInfo) -> NSDragOperation { update(sender) }
        override func draggingExited(_ sender: (any NSDraggingInfo)?) { onUpdate(nil) }

        override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool {
            onUpdate(nil)
            let urls = sender.draggingPasteboard.readObjects(
                forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
            return onDrop(sender.draggingLocation, urls)
        }

        private func update(_ sender: any NSDraggingInfo) -> NSDragOperation {
            onUpdate(sender.draggingLocation)
            return operation(sender.draggingLocation)
        }
    }
}

/// Matches the AirDrop card: dark gradient, dashed outline that turns accent while targeted.
private struct CardBackground: View {
    let isHighlighted: Bool

    var body: some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(LinearGradient(
                colors: [.black.opacity(0.35), .black.opacity(0.2)],
                startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .stroke(
                        isHighlighted ? AnyShapeStyle(.tint.opacity(0.9)) : AnyShapeStyle(.primary.opacity(0.1)),
                        style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [10]))
            }
            .shadow(color: .black.opacity(0.6), radius: 6, x: 0, y: 2)
    }
}

/// The collapsed card: a circle with an icon and a label, reflecting the latest conversion.
private struct CardLabel: View {
    let phase: ConversionCoordinator.Activity.Phase?
    let cannotConvert: Bool

    var body: some View {
        VStack(spacing: 5) {
            ZStack {
                Circle()
                    .fill(.primary.opacity(0.09))
                    .frame(width: 55, height: 55)
                icon
                    .font(.system(size: 24, weight: .medium))
                    .frame(width: 34, height: 34)
                    .contentTransition(.symbolEffect(.replace))
            }
            Text(title)
                .font(.system(.headline, design: .rounded))
                .foregroundStyle(.primary.opacity(0.8))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(12)
        .animation(.spring(response: 0.35, dampingFraction: 0.7), value: phase)
    }

    @ViewBuilder private var icon: some View {
        switch phase {
        case .running:
            ProgressView().controlSize(.small)
        case .succeeded:
            Image(systemName: "checkmark").foregroundStyle(.green)
        case .failed:
            Image(systemName: "exclamationmark.triangle").foregroundStyle(.orange)
        case nil:
            Image(systemName: cannotConvert ? "nosign" : "arrow.triangle.2.circlepath")
                .foregroundStyle(.gray)
        }
    }

    private var title: String {
        switch phase {
        case .running: "Converting…"
        case .succeeded: "Done"
        case .failed: "Failed"
        case nil: cannotConvert ? "Can't convert" : "Convert"
        }
    }
}

private struct FormatTile: View {
    let format: OutputFormat
    let isTargeted: Bool

    private let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)

    var body: some View {
        VStack(spacing: 3) {
            Image(systemName: format.symbolName)
                .font(.system(size: 14, weight: .semibold))
                .frame(height: 17)
                .symbolEffect(.bounce, value: isTargeted)
            Text(format.displayName)
                .font(.system(size: 10, weight: .bold, design: .rounded))
        }
        .frame(width: 50, height: 42)
        .foregroundStyle(isTargeted ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
        .background(isTargeted ? AnyShapeStyle(.tint.opacity(0.2)) : AnyShapeStyle(.primary.opacity(0.08)), in: shape)
        .overlay {
            shape.strokeBorder(isTargeted ? AnyShapeStyle(.tint) : AnyShapeStyle(.clear), lineWidth: 1.5)
        }
        .scaleEffect(isTargeted ? 1.12 : 1)
        .animation(.spring(response: 0.3, dampingFraction: 0.62), value: isTargeted)
    }
}
