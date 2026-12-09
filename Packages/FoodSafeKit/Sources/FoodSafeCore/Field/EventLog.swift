/// B-26: the text of one line of the event log, built from its arguments only.
public enum EventLog {
    /// B-26: epoch seconds as `2026-04-18T09:21:07Z` (UTC); outside the years 1970 to 9999 it reads `unknown`.
    public static func utcText(epoch: Int) -> String {
        guard (0...253_402_300_799).contains(epoch) else {
            return "unknown"
        }
        let days = epoch / 86400
        let withinDay = epoch % 86400
        let day = CalendarDay(dayNumber: days)
        let hour = withinDay / 3600
        let minute = (withinDay % 3600) / 60
        let second = withinDay % 60
        return "\(fourDigits(day.year))-\(twoDigits(day.month))-\(twoDigits(day.day))T\(twoDigits(hour)):\(twoDigits(minute)):\(twoDigits(second))Z"
    }

    /// B-26: the detail keeps ASCII letters, digits and `. _ : = -`; every other scalar becomes `-`; at most 64 scalars.
    public static func detailText(_ raw: String) -> String {
        var scalars: [Unicode.Scalar] = []
        scalars.reserveCapacity(min(raw.unicodeScalars.count, Policy.eventDetailMax))
        for scalar in raw.unicodeScalars {
            if scalars.count >= Policy.eventDetailMax {
                break
            }
            scalars.append(isAllowed(scalar) ? scalar : "-")
        }
        return String(String.UnicodeScalarView(scalars))
    }

    /// B-26: one log line, `2026-04-18T09:21:07Z alarm.schedule ok`; the detail is omitted when it is empty.
    public static func line(epoch: Int, code: EventCode, detail: String) -> String {
        let text = detailText(detail)
        return "\(utcText(epoch: epoch)) \(code.rawValue)\(text.isEmpty ? "" : " \(text)")"
    }

    /// B-26: the log keeps its newest lines.
    public static func keep(_ lines: [String], newest: Int = Policy.logMaxLines) -> [String] {
        guard newest > 0 else {
            return []
        }
        return lines.count > newest ? Array(lines.suffix(newest)) : lines
    }

    private static func isAllowed(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 65...90, 97...122, 48...57, 46, 95, 58, 61, 45:
            return true
        default:
            return false
        }
    }

    private static func twoDigits(_ value: Int) -> String {
        value < 10 ? "0\(value)" : "\(value)"
    }

    private static func fourDigits(_ value: Int) -> String {
        var text = "\(value)"
        while text.count < 4 {
            text = "0" + text
        }
        return text
    }
}
