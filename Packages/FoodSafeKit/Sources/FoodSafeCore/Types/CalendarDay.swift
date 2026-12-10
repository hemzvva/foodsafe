/// A day of the proleptic Gregorian calendar with no time zone (`CORE-API.md` §2.2).
/// The day number is the count of days since 1970-01-01, computed with integer arithmetic only.
public struct CalendarDay: Sendable, Hashable, Comparable {
    public let year: Int
    public let month: Int
    public let day: Int

    /// The first day the type holds.
    public static let first = CalendarDay(dayNumber: -719162)
    /// The last day the type holds.
    public static let last = CalendarDay(dayNumber: 2932896)

    /// nil for a date that does not exist.
    public init?(year: Int, month: Int, day: Int) {
        guard year >= 1, year <= 9999, month >= 1, month <= 12 else { return nil }
        guard day >= 1, day <= CalendarDay.lengthOfMonth(year: year, month: month) else { return nil }
        self.year = year
        self.month = month
        self.day = day
    }

    /// Exactly `YYYY-MM-DD`, ASCII digits only.
    public init?(iso: String) {
        let scalars = Array(iso.unicodeScalars)
        guard scalars.count == 10 else { return nil }
        guard scalars[4] == "-", scalars[7] == "-" else { return nil }
        var digits = [Int]()
        for index in scalars.indices where index != 4 && index != 7 {
            let value = scalars[index].value
            guard value >= 48, value <= 57 else { return nil }
            digits.append(Int(value - 48))
        }
        let year = digits[0] * 1000 + digits[1] * 100 + digits[2] * 10 + digits[3]
        let month = digits[4] * 10 + digits[5]
        let day = digits[6] * 10 + digits[7]
        guard year >= 1, year <= 9999 else { return nil }
        self.init(year: year, month: month, day: day)
    }

    /// Days since 1970-01-01, clamped to the first and last day of the type.
    public init(dayNumber: Int) {
        let clamped = min(max(dayNumber, -719162), 2932896)
        let civil = CalendarDay.civilFrom(dayNumber: clamped)
        guard let checked = CalendarDay(year: civil.year, month: civil.month, day: civil.day) else {
            // The clamp above makes this unreachable; the first day is the safe branch (C-8).
            self = CalendarDay.first
            return
        }
        self = checked
    }

    /// Days since 1970-01-01.
    public var dayNumber: Int {
        CalendarDay.dayNumber(year: year, month: month, day: day)
    }

    /// The day as `YYYY-MM-DD`, zero padded.
    public var iso: String {
        var text = ""
        for (value, width) in [(year, 4), (month, 2), (day, 2)] {
            let digits = String(value)
            if digits.count < width {
                text += String(repeating: "0", count: width - digits.count)
            }
            if !text.isEmpty && width == 2 {
                text += "-"
            }
            text += digits
        }
        return text
    }

    /// `days` clamped to ±4 000 000, then read as a day number.
    public func adding(days: Int) -> CalendarDay {
        let clamped = min(max(days, -4_000_000), 4_000_000)
        return CalendarDay(dayNumber: dayNumber &+ clamped)
    }

    /// The number of days from `other` to this day.
    public func days(since other: CalendarDay) -> Int {
        dayNumber - other.dayNumber
    }

    public static func < (lhs: CalendarDay, rhs: CalendarDay) -> Bool {
        lhs.dayNumber < rhs.dayNumber
    }

    // MARK: - Arithmetic

    static func isLeap(_ year: Int) -> Bool {
        (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
    }

    static func lengthOfMonth(year: Int, month: Int) -> Int {
        switch month {
        case 1, 3, 5, 7, 8, 10, 12: return 31
        case 4, 6, 9, 11: return 30
        case 2: return isLeap(year) ? 29 : 28
        default: return 0
        }
    }

    /// Howard Hinnant's days-from-civil: the day number of a Gregorian date with 1970-01-01 as 0.
    static func dayNumber(year: Int, month: Int, day: Int) -> Int {
        var y = year
        if month <= 2 { y -= 1 }
        let era = (y >= 0 ? y : y - 399) / 400
        let yearOfEra = y - era * 400
        let monthIndex = month > 2 ? month - 3 : month + 9
        let dayOfYear = (153 * monthIndex + 2) / 5 + day - 1
        let dayOfEra = yearOfEra * 365 + yearOfEra / 4 - yearOfEra / 100 + dayOfYear
        return era * 146097 + dayOfEra - 719468
    }

    /// Howard Hinnant's civil-from-days: the date of a day number.
    static func civilFrom(dayNumber: Int) -> (year: Int, month: Int, day: Int) {
        let shifted = dayNumber + 719468
        let era = (shifted >= 0 ? shifted : shifted - 146096) / 146097
        let dayOfEra = shifted - era * 146097
        let yearOfEra = (dayOfEra - dayOfEra / 1460 + dayOfEra / 36524 - dayOfEra / 146096) / 365
        var y = yearOfEra + era * 400
        let dayOfYear = dayOfEra - (365 * yearOfEra + yearOfEra / 4 - yearOfEra / 100)
        let monthIndex = (5 * dayOfYear + 2) / 153
        let day = dayOfYear - (153 * monthIndex + 2) / 5 + 1
        let month = monthIndex < 10 ? monthIndex + 3 : monthIndex - 9
        if month <= 2 { y += 1 }
        return (y, month, day)
    }
}
