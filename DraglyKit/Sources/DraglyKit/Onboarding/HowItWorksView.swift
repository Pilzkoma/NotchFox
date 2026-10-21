import AppKit
import SwiftUI

/// The fox peeking out of the notch, as on the app icon.
public struct NotchBoxMascot: View {
    public init() {}

    public var body: some View {
        // A loose PNG in the package bundle, so it is loaded as a file rather than by asset name.
        Image(nsImage: Bundle.module.image(forResource: "Mascot") ?? NSImage())
            .resizable()
            .aspectRatio(contentMode: .fit)
            .accessibilityHidden(true)
    }
}

/// Onboarding page introducing the three notch areas: AirDrop, Convert and the shelf.
public struct HowItWorksView: View {
    private let onContinue: () -> Void
    @State private var appeared = false

    public init(onContinue: @escaping () -> Void) {
        self.onContinue = onContinue
    }

    public var body: some View {
        VStack(spacing: 24) {
            NotchBoxMascot()
                .frame(width: 84, height: 84)
                .padding(.top, 36)

            Text("Your notch, now a toolbox")
                .font(.title)
                .fontWeight(.semibold)

            VStack(alignment: .leading, spacing: 18) {
                ForEach(Array(Self.areas.enumerated()), id: \.offset) { index, area in
                    AreaRow(area: area)
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 12)
                        .animation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.1 * Double(index)), value: appeared)
                }
            }
            .padding(.horizontal, 32)

            Label("Drag a file to the top of the screen to open the notch.", systemImage: "hand.point.up.left")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 32)

            Spacer(minLength: 0)

            Button("Continue", action: onContinue)
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .keyboardShortcut(.defaultAction)
                .padding(.bottom, 28)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear { appeared = true }
    }

    fileprivate struct Area {
        let symbol: String
        let title: String
        let text: String
    }

    private static let areas = [
        Area(symbol: "square.and.arrow.up", title: "Share",
             text: "Drop files on AirDrop to send them to nearby devices."),
        Area(symbol: "arrow.triangle.2.circlepath", title: "Convert",
             text: "Drag files onto Convert and let go on a format. The result lands next to the original."),
        Area(symbol: "tray.and.arrow.down.fill", title: "Shelf",
             text: "Park files while you work and drag them out again whenever you need them."),
    ]
}

private struct AreaRow: View {
    let area: HowItWorksView.Area
    @State private var isHovered = false

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: area.symbol)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.tint)
                .frame(width: 42, height: 42)
                .background(.tint.opacity(isHovered ? 0.22 : 0.14), in: Circle())
                .scaleEffect(isHovered ? 1.08 : 1)
            VStack(alignment: .leading, spacing: 3) {
                Text(area.title)
                    .font(.headline)
                Text(area.text)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.65), value: isHovered)
        .onHover { isHovered = $0 }
        .accessibilityElement(children: .combine)
    }
}
