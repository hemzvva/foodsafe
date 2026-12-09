import Foundation

/// A day of the proleptic Gregorian calendar, with no time zone (CORE-API §2.2).
public struct CalendarDay: Sendable, Hashable, Comparable {
    public let year: Int
    public let month: Int
    public let day: Int

    /// A day that exists in the proleptic Gregorian calendar, or `nil`.
    public init?(year: Int, month: Int, day: Int) {
        guard (1...9999).contains(year), (1...12).contains(month), day >= 1 else {
            return nil
        }
        guard day <= CalendarDay.daysInMonth(year: year, month: month) else {
            return nil
        }
        self.init(validYear: year, month: month, day: day)
    }

    /// Exactly `YYYY-MM-DD`, ASCII digits only (CORE-API §2.2).
    public init?(iso: String) {
        let bytes = Array(iso.utf8)
        guard bytes.count == 10, bytes[4] == 45, bytes[7] == 45 else {
            return nil
        }

        func number(_ range: Range<Int>) -> Int? {
            var value = 0
            for index in range {
                let byte = bytes[index]
                guard byte >= 48, byte <= 57 else {
                    return nil
                }
                value = value * 10 + Int(byte - 48)
            }
            return value
        }

        guard
            let year = number(0..<4),
            let month = number(5..<7),
            let day = number(8..<10),
            let validated = CalendarDay(year: year, month: month, day: day)
        else {
            return nil
        }
        self = validated
    }

    /// Days since 1970-01-01, clamped to `first` and `last` (CORE-API §2.2).
    public init(dayNumber: Int) {
        let clamped = min(max(dayNumber, CalendarDay.first.dayNumber), CalendarDay.last.dayNumber)
        let civil = CalendarDay.civil(from: clamped)
        self.init(validYear: civil.year, month: civil.month, day: civil.day)
    }

    public var dayNumber: Int {
        CalendarDay.daysFromCivil(year: year, month: month, day: day)
    }

    /// Zero padded, `YYYY-MM-DD`.
    public var iso: String {
        "\(CalendarDay.padded(year, width: 4))-\(CalendarDay.padded(month, width: 2))-\(CalendarDay.padded(day, width: 2))"
    }

    public func adding(days: Int) -> CalendarDay {
        let clamped = min(max(days, -4_000_000), 4_000_000)
        return CalendarDay(dayNumber: dayNumber + clamped)
    }

    public func days(since other: CalendarDay) -> Int {
        dayNumber - other.dayNumber
    }

    /// 0001-01-01.
    public static let first = CalendarDay(validYear: 1, month: 1, day: 1)

    /// 9999-12-31.
    public static let last = CalendarDay(validYear: 9999, month: 12, day: 31)

    public static func < (lhs: CalendarDay, rhs: CalendarDay) -> Bool {
        lhs.dayNumber < rhs.dayNumber
    }

    private init(validYear year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    private static func daysInMonth(year: Int, month: Int) -> Int {
        switch month {
        case 1, 3, 5, 7, 8, 10, 12:
            return 31
        case 4, 6, 9, 11:
            return 30
        default:
            let leap = year % 4 == 0 && (year % 100 != 0 || year % 400 == 0)
            return leap ? 29 : 28
        }
    }

    /// Days from 1970-01-01, by integer arithmetic only (Howard Hinnant's civil calendar).
    private static func daysFromCivil(year: Int, month: Int, day: Int) -> Int {
        let adjustedYear = month <= 2 ? year - 1 : year
        let era = adjustedYear / 400
        let yearOfEra = adjustedYear - era * 400
        let dayOfYear = (153 * (month + (month > 2 ? -3 : 9)) + 2) / 5 + day - 1
        let dayOfEra = yearOfEra * 365 + yearOfEra / 4 - yearOfEra / 100 + dayOfYear
        return era * 146097 + dayOfEra - 719468
    }

    private static func civil(from dayNumber: Int) -> (year: Int, month: Int, day: Int) {
        let shifted = dayNumber + 719468
        let era = shifted / 146097
        let dayOfEra = shifted - era * 146097
        let yearOfEra = (dayOfEra - dayOfEra / 1460 + dayOfEra / 36524 - dayOfEra / 146096) / 365
        let year = yearOfEra + era * 400
        let dayOfYear = dayOfEra - (365 * yearOfEra + yearOfEra / 4 - yearOfEra / 100)
        let monthPrime = (5 * dayOfYear + 2) / 153
        let day = dayOfYear - (153 * monthPrime + 2) / 5 + 1
        let month = monthPrime + (monthPrime < 10 ? 3 : -9)
        return (month <= 2 ? year + 1 : year, month, day)
    }

    private static func padded(_ value: Int, width: Int) -> String {
        var text = String(value)
        while text.count < width {
            text = "0" + text
        }
        return text
    }
}
