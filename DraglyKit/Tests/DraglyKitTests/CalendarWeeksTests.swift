import Foundation
import Testing
@testable import DraglyKit

struct CalendarWeeksTests {
    private func calendar(firstWeekday: Int) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Berlin")!
        calendar.firstWeekday = firstWeekday
        return calendar
    }

    private func day(_ y: Int, _ m: Int, _ d: Int, in calendar: Calendar) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d))!
    }

    @Test func startsOnTheFirstWeekdayOfTheGivenWeek() {
        let cal = calendar(firstWeekday: 2)  // Monday
        let days = CalendarWeeks.days(from: day(2026, 10, 21, in: cal), weeks: 5, calendar: cal)
        #expect(days.count == 35)
        #expect(days.first == day(2026, 10, 19, in: cal))
        #expect(days.last == day(2026, 11, 22, in: cal))
    }

    @Test func honorsSundayAsFirstWeekday() {
        let cal = calendar(firstWeekday: 1)
        let days = CalendarWeeks.days(from: day(2026, 10, 21, in: cal), weeks: 5, calendar: cal)
        #expect(days.first == day(2026, 10, 18, in: cal))
    }

    @Test func staysOnMidnightAcrossDaylightSavingChange() {
        let cal = calendar(firstWeekday: 2)
        let days = CalendarWeeks.days(from: day(2026, 10, 21, in: cal), weeks: 5, calendar: cal)
        #expect(days.allSatisfy { cal.component(.hour, from: $0) == 0 })
    }

    @Test func ordersWeekdaySymbolsFromTheFirstWeekday() {
        let cal = calendar(firstWeekday: 2)
        let symbols = CalendarWeeks.weekdaySymbols(calendar: cal)
        #expect(symbols.count == 7)
        #expect(symbols.first == cal.veryShortStandaloneWeekdaySymbols[1])
        #expect(symbols.last == cal.veryShortStandaloneWeekdaySymbols[0])
    }
}
