import Testing
@testable import FoodSafeCore

@Suite("T-09 CalendarDay")
struct CalendarDayTests {
    @Test("CalendarDay the day-number anchors of CORE-API §6")
    func dayNumberAnchors() throws {
        let anchors: [(date: String, number: Int)] = [
            ("0001-01-01", -719162),
            ("1900-03-01", -25508),
            ("1969-12-31", -1),
            ("1970-01-01", 0),
            ("2000-02-29", 11016),
            ("2000-03-01", 11017),
            ("2024-02-29", 19782),
            ("2026-04-18", 20561),
            ("2100-03-01", 47541),
            ("9999-12-31", 2932896)
        ]
        for anchor in anchors {
            let day = try #require(CalendarDay(iso: anchor.date), "\(anchor.date)")
            #expect(day.dayNumber == anchor.number, "\(anchor.date)")
            #expect(CalendarDay(dayNumber: anchor.number).iso == anchor.date, "\(anchor.date)")
        }
    }

    @Test("CalendarDay refuses a date that does not exist or is not exactly YYYY-MM-DD")
    func refusedDates() {
        let dates = [
            "2026-02-29", "2100-02-29", "2026-13-01", "2026-00-10", "2026-4-18",
            "2026/04/18", "20260418", " 2026-04-18", "0000-01-01", "2026-04-18 ",
            "2026-04-1a", "2026_04_18", "٢٠٢٦-٠٤-١٨"
        ]
        for date in dates {
            #expect(CalendarDay(iso: date) == nil, "\(date)")
        }
    }

    @Test("CalendarDay adding crosses month, leap day and century edges")
    func adding() throws {
        let endOfYear = try #require(CalendarDay(iso: "2026-12-31"))
        #expect(endOfYear.adding(days: 1).iso == "2027-01-01")

        let leapEve = try #require(CalendarDay(iso: "2024-02-28"))
        #expect(leapEve.adding(days: 1).iso == "2024-02-29")

        let centuryEve = try #require(CalendarDay(iso: "2100-02-28"))
        #expect(centuryEve.adding(days: 1).iso == "2100-03-01")

        #expect(CalendarDay.first.adding(days: Int.max).iso == "9999-12-31")
        #expect(CalendarDay.last.adding(days: Int.min).iso == "0001-01-01")
    }

    @Test("CalendarDay days since counts calendar days")
    func daysSince() throws {
        let today = try #require(CalendarDay(iso: "2026-04-18"))
        let tomorrow = try #require(CalendarDay(iso: "2026-04-19"))
        let nextYear = try #require(CalendarDay(iso: "2027-04-18"))
        #expect(tomorrow.days(since: today) == 1)
        #expect(today.days(since: tomorrow) == -1)
        #expect(nextYear.days(since: today) == 365)
    }
}
