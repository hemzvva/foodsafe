/// One local notification of the daily reminder (B-17).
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

/// B-17: the daily reminder for the next days.
public enum DailyReminder {
    /// B-17: one request for each day that has something close to its date, for the next 14 days.
    public static func requests(
        rows: [Row],
        today: CalendarDay,
        nowMinute: Int,
        reminderMinute: Int = Policy.defaultReminderMinute
    ) -> [DigestRequest] {
        var requests: [DigestRequest] = []
        for offset in 0..<Policy.digestDays {
            let day = today.adding(days: offset)
            if offset == 0 && nowMinute >= reminderMinute {
                continue
            }
            var candidates: [(days: Int, name: String)] = []
            for row in rows {
                let days = Expiry.daysLeft(expiry: row.expiry, today: day)
                if days >= 0 && days <= Policy.alertMaxDays {
                    candidates.append((days, row.name))
                }
            }
            if candidates.isEmpty {
                continue
            }
            candidates.sort { first, second in
                if first.days != second.days {
                    return first.days < second.days
                }
                let firstName = SortKey(lowercasing: first.name)
                let secondName = SortKey(lowercasing: second.name)
                if firstName != secondName {
                    return firstName < secondName
                }
                return SortKey(verbatim: first.name) < SortKey(verbatim: second.name)
            }
            var names: [String] = []
            var seen = Set<String>()
            for candidate in candidates where seen.insert(candidate.name.lowercased()).inserted {
                names.append(candidate.name)
            }
            requests.append(
                DigestRequest(
                    identifier: "digest-\(day.iso)",
                    title: "Use these first",
                    body: body(for: names)
                )
            )
        }
        return requests
    }

    private static func body(for names: [String]) -> String {
        switch names.count {
        case 1:
            return "Close to its date: \(names[0])."
        case 2:
            return "Close to their date: \(names[0]) and \(names[1])."
        case 3:
            return "Close to their date: \(names[0]), \(names[1]) and \(names[2])."
        default:
            return "Close to their date: \(names[0]), \(names[1]), \(names[2]) and \(names.count - 3) more."
        }
    }
}
