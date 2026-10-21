import Foundation

/// Whole calendar weeks for the notch's month grid.
public enum CalendarWeeks {
    /// The days of `weeks` whole weeks, starting on the first weekday of the week containing `date`.
    public static func days(from date: Date, weeks: Int, calendar: Calendar = .current) -> [Date] {
        guard let week = calendar.dateInterval(of: .weekOfYear, for: date) else { return [] }
        return (0..<weeks * 7).compactMap { calendar.date(byAdding: .day, value: $0, to: week.start) }
    }

    /// The very short weekday symbols ("M", "T", …), ordered from the calendar's first weekday.
    public static func weekdaySymbols(calendar: Calendar = .current) -> [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return Array(symbols[first...] + symbols[..<first])
    }
}
