import Foundation

/// B-17: the requests of the daily reminder.
public enum DailyReminder {
    /// One local notification of the reminder.
    public struct DigestRequest: Sendable, Equatable {
        public let identifier: String
        public let title: String
        public let body: String

        public init(identifier: String, title: String, body: String) {
            self.identifier = identifier
            self.title = title
            self.body = body
        }
    }

    /// B-17: one request for each of the next `Policy.digestDays` days that has rows expiring within the alert days.
    /// Today is skipped when the minute of the day has reached the reminder time.
    public static func requests(
        rows: [Row],
        today: CalendarDay,
        nowMinute: Int,
        reminderMinute: Int = Policy.defaultReminderMinute
    ) -> [DigestRequest] {
        var result = [DigestRequest]()
        var offset = 0
        while offset < Policy.digestDays {
            let day = today.adding(days: offset)
            offset += 1
            if offset == 1 && nowMinute >= reminderMinute { continue }
            var candidates = [(days: Int, name: String)]()
            for row in rows {
                let left = Expiry.daysLeft(expiry: row.expiry, today: day)
                guard left >= 0, left <= Policy.alertMaxDays else { continue }
                candidates.append((left, row.name))
            }
            guard !candidates.isEmpty else { continue }
            candidates.sort { left, right in
                if left.days != right.days { return left.days < right.days }
                let leftName = SortKey(lowercasing: left.name)
                let rightName = SortKey(lowercasing: right.name)
                if leftName != rightName { return leftName < rightName }
                return SortKey(verbatim: left.name) < SortKey(verbatim: right.name)
            }
            var names = [String]()
            var seen = Set<String>()
            for candidate in candidates {
                let key = candidate.name.lowercased()
                if seen.insert(key).inserted { names.append(candidate.name) }
            }
            result.append(
                DigestRequest(identifier: "digest-\(day.iso)", title: "Use these first", body: body(for: names))
            )
        }
        return result
    }

    /// B-17: the body of a request, by the number of names.
    static func body(for names: [String]) -> String {
        switch names.count {
        case 1:
            return "Close to its date: \(names[0])."
        case 2:
            return "Close to their date: \(names[0]) and \(names[1])."
        case 3:
            return "Close to their date: \(names[0]), \(names[1]) and \(names[2])."
        default:
            let more = names.count - 3
            return "Close to their date: \(names[0]), \(names[1]), \(names[2]) and \(more) more."
        }
    }
}
