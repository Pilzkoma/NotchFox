import SwiftUI
import UniformTypeIdentifiers

/// The notch's always-visible "Convert" area: a fixed grid of format tiles. Tiles that fit the files being
/// dragged light up; the rest stay dimmed and refuse drops. Dropping on a tile converts immediately.
public struct ConvertDropTargets: View {
    /// The formats with a tile; rarer formats stay available from the shelf's context menu.
    public static let tileFormats: [OutputFormat] = [.jpeg, .png, .heic, .pdf, .svg, .mp4, .mov, .m4a]

    private let enabledFormats: Set<OutputFormat>
    @Binding private var isTargeted: Bool
    private let onDrop: (OutputFormat, [NSItemProvider]) -> Void

    @State private var hoveredFormat: OutputFormat?
    private let coordinator = ConversionCoordinator.shared
    private let columns = Array(repeating: GridItem(.fixed(50), spacing: 6), count: 4)

    public init(
        enabledFormats: Set<OutputFormat>,
        isTargeted: Binding<Bool>,
        onDrop: @escaping (OutputFormat, [NSItemProvider]) -> Void
    ) {
        self.enabledFormats = enabledFormats
        self._isTargeted = isTargeted
        self.onDrop = onDrop
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Convert")
                .font(.system(.caption, design: .rounded).weight(.semibold))
                .foregroundStyle(.secondary)
            LazyVGrid(columns: columns, alignment: .leading, spacing: 6) {
                ForEach(Self.tileFormats) { format in
                    tile(for: format)
                }
            }
        }
        .padding(10)
        .frame(maxHeight: .infinity)
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .stroke(
                    isHighlighted ? AnyShapeStyle(.tint.opacity(0.9)) : AnyShapeStyle(.primary.opacity(0.1)),
                    style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [10]))
        }
        .onChange(of: hoveredFormat) { _, hovered in
            isTargeted = hovered != nil
        }
        // The notch is always black, whatever the system appearance.
        .environment(\.colorScheme, .dark)
    }

    private var isHighlighted: Bool {
        hoveredFormat.map(enabledFormats.contains) ?? false
    }

    private func tile(for format: OutputFormat) -> some View {
        let isEnabled = enabledFormats.contains(format)
        return FormatTile(
            format: format,
            isEnabled: isEnabled,
            isTargeted: isEnabled && hoveredFormat == format,
            phase: phase(for: format)
        )
        .onDrop(of: [.fileURL], delegate: TileDropDelegate(
            format: format, isEnabled: isEnabled, hoveredFormat: $hoveredFormat, onDrop: onDrop))
        .accessibilityLabel("Convert to \(format.displayName)")
        .accessibilityHint(isEnabled ? "Drop files here to convert them" : "Not available for these files")
    }

    private func phase(for format: OutputFormat) -> ConversionCoordinator.Activity.Phase? {
        guard let activity = coordinator.activity, activity.format == format else { return nil }
        return activity.phase
    }
}

/// Reports hovering even on disabled tiles, so the notch stays open, but only accepts drops when enabled.
private struct TileDropDelegate: DropDelegate {
    let format: OutputFormat
    let isEnabled: Bool
    @Binding var hoveredFormat: OutputFormat?
    let onDrop: (OutputFormat, [NSItemProvider]) -> Void

    func validateDrop(info: DropInfo) -> Bool { info.hasItemsConforming(to: [.fileURL]) }

    func dropEntered(info: DropInfo) { hoveredFormat = format }

    func dropExited(info: DropInfo) {
        if hoveredFormat == format { hoveredFormat = nil }
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: isEnabled ? .copy : .forbidden)
    }

    func performDrop(info: DropInfo) -> Bool {
        hoveredFormat = nil
        guard isEnabled else { return false }
        onDrop(format, info.itemProviders(for: [.fileURL]))
        return true
    }
}

private struct FormatTile: View {
    let format: OutputFormat
    let isEnabled: Bool
    let isTargeted: Bool
    let phase: ConversionCoordinator.Activity.Phase?

    private let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)

    var body: some View {
        VStack(spacing: 3) {
            icon
                .font(.system(size: 14, weight: .semibold))
                .frame(height: 17)
            Text(format.displayName)
                .font(.system(size: 10, weight: .bold, design: .rounded))
        }
        .frame(width: 50, height: 42)
        .foregroundStyle(isTargeted ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
        .background(isTargeted ? AnyShapeStyle(.tint.opacity(0.2)) : AnyShapeStyle(.primary.opacity(0.08)), in: shape)
        .overlay {
            shape.strokeBorder(isTargeted ? AnyShapeStyle(.tint) : AnyShapeStyle(.clear), lineWidth: 1.5)
        }
        .opacity(isEnabled || phase != nil ? 1 : 0.3)
        .scaleEffect(isTargeted ? 1.12 : 1)
        .animation(.spring(response: 0.3, dampingFraction: 0.62), value: isTargeted)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: isEnabled)
        .animation(.spring(response: 0.35, dampingFraction: 0.7), value: phase)
    }

    @ViewBuilder private var icon: some View {
        switch phase {
        case .running:
            ProgressView().controlSize(.small)
        case .succeeded:
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
                .transition(.scale.combined(with: .opacity))
        case .failed:
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
        case nil:
            Image(systemName: format.symbolName)
                .symbolEffect(.bounce, value: isTargeted)
        }
    }
}
