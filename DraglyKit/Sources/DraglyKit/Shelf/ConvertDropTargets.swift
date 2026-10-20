import SwiftUI
import UniformTypeIdentifiers

/// "Convert to" tiles shown in the notch while files are dragged: dropping on a tile converts immediately.
public struct ConvertDropTargets: View {
    private let formats: [OutputFormat]
    @Binding private var isTargeted: Bool
    private let onDrop: (OutputFormat, [NSItemProvider]) -> Void

    @State private var targetedFormats: Set<OutputFormat> = []
    private let coordinator = ConversionCoordinator.shared
    private let columns = Array(repeating: GridItem(.fixed(58), spacing: 6), count: 4)

    public init(
        formats: [OutputFormat],
        isTargeted: Binding<Bool>,
        onDrop: @escaping (OutputFormat, [NSItemProvider]) -> Void
    ) {
        self.formats = formats
        self._isTargeted = isTargeted
        self.onDrop = onDrop
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Convert to")
                .font(.system(.caption, design: .rounded).weight(.semibold))
                .foregroundStyle(.secondary)
            LazyVGrid(columns: columns, alignment: .leading, spacing: 6) {
                ForEach(formats) { format in
                    tile(for: format)
                }
            }
        }
        .onChange(of: targetedFormats) { _, targeted in
            isTargeted = !targeted.isEmpty
        }
    }

    private func tile(for format: OutputFormat) -> some View {
        let targeted = targetedFormats.contains(format)
        return FormatTile(format: format, isTargeted: targeted, phase: phase(for: format))
            .onDrop(of: [.fileURL], isTargeted: Binding(
                get: { targeted },
                set: { isOver in
                    if isOver { targetedFormats.insert(format) } else { targetedFormats.remove(format) }
                }
            )) { providers in
                onDrop(format, providers)
                return true
            }
            .accessibilityLabel("Convert to \(format.displayName)")
            .accessibilityHint("Drop files here to convert them")
    }

    private func phase(for format: OutputFormat) -> ConversionCoordinator.Activity.Phase? {
        guard let activity = coordinator.activity, activity.format == format else { return nil }
        return activity.phase
    }
}

private struct FormatTile: View {
    let format: OutputFormat
    let isTargeted: Bool
    let phase: ConversionCoordinator.Activity.Phase?

    private let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)

    var body: some View {
        VStack(spacing: 3) {
            icon
                .font(.system(size: 15, weight: .semibold))
                .frame(height: 18)
            Text(format.displayName)
                .font(.system(size: 10, weight: .bold, design: .rounded))
        }
        .frame(width: 58, height: 44)
        .foregroundStyle(isTargeted ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
        .background(isTargeted ? AnyShapeStyle(.tint.opacity(0.18)) : AnyShapeStyle(.primary.opacity(0.06)), in: shape)
        .overlay {
            shape.strokeBorder(
                isTargeted ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary.opacity(0.1)),
                style: StrokeStyle(lineWidth: 1.5, dash: isTargeted ? [] : [4, 3]))
        }
        .scaleEffect(isTargeted ? 1.1 : 1)
        .animation(.spring(response: 0.3, dampingFraction: 0.62), value: isTargeted)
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
