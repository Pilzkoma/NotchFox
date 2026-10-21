import SwiftUI

/// Five weeks from the current one, shown in the notch calendar when the selected day has no events.
/// Tapping a day selects it.
public struct WeeksGrid: View {
    @Binding private var selectedDate: Date
    private let accent: Color
    private let haptics: Bool
    private let calendar = Calendar.current

    private static let weeks = 5
    private static let columns = Array(repeating: GridItem(.flexible(), spacing: 2), count: 7)

    public init(selectedDate: Binding<Date>, accent: Color, haptics: Bool) {
        self._selectedDate = selectedDate
        self.accent = accent
        self.haptics = haptics
    }

    public var body: some View {
        let days = CalendarWeeks.days(from: .now, weeks: Self.weeks, calendar: calendar)
        LazyVGrid(columns: Self.columns, spacing: 2) {
            ForEach(Array(CalendarWeeks.weekdaySymbols(calendar: calendar).enumerated()), id: \.offset) { _, symbol in
                Text(symbol)
                    .font(.system(size: 9, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
                    .frame(height: 12)
            }
            ForEach(days, id: \.self) { day in
                DayCell(
                    day: day,
                    isToday: calendar.isDateInToday(day),
                    isSelected: calendar.isDate(day, inSameDayAs: selectedDate),
                    isPast: day < calendar.startOfDay(for: .now),
                    accent: accent
                ) { selectedDate = day }
            }
        }
        .frame(maxWidth: .infinity)
        .sensoryFeedback(.alignment, trigger: selectedDate) { _, _ in haptics }
        .environment(\.colorScheme, .dark)
    }
}

private struct DayCell: View {
    let day: Date
    let isToday: Bool
    let isSelected: Bool
    let isPast: Bool
    let accent: Color
    let onTap: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: onTap) {
            Text(day, format: .dateTime.day())
                .font(.system(size: 11, weight: isFirstOfMonth ? .bold : .medium, design: .rounded))
                .monospacedDigit()
                .fixedSize()
                .foregroundStyle(isToday ? AnyShapeStyle(.white) : AnyShapeStyle(.primary.opacity(isPast ? 0.35 : 0.75)))
                .frame(maxWidth: .infinity)
                .frame(height: 19)
                .background { background }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .scaleEffect(isHovered ? 1.12 : 1)
        .animation(.spring(response: 0.25, dampingFraction: 0.6), value: isHovered)
        .animation(.spring(response: 0.3, dampingFraction: 0.75), value: isSelected)
        .onHover { isHovered = $0 }
        .accessibilityLabel(Text(day, format: .dateTime.weekday(.wide).day().month(.wide)))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var isFirstOfMonth: Bool { Calendar.current.component(.day, from: day) == 1 }

    @ViewBuilder private var background: some View {
        if isToday {
            Circle().fill(accent).frame(width: 19, height: 19)
        } else if isSelected {
            RoundedRectangle(cornerRadius: 6, style: .continuous).fill(accent.opacity(0.25))
        } else if isHovered {
            RoundedRectangle(cornerRadius: 6, style: .continuous).fill(.primary.opacity(0.08))
        }
    }
}
