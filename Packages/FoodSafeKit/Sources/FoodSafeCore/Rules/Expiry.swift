/// B-01 to B-03: days left, the Home policy sets, badges and the expiry text.
public enum Expiry {
    /// B-01: the days from `today` to `expiry`.
    public static func daysLeft(expiry: CalendarDay, today: CalendarDay) -> Int {
        expiry.days(since: today)
    }

    /// B-02: a row of this many days left counts on the Home card `Expiring Soon`.
    public static func isInExpiringCard(daysLeft: Int) -> Bool {
        daysLeft <= Policy.expiringSoonCardMaxDays
    }

    /// B-02: a row of this many days left counts in the alert set and the reminder.
    public static func isInAlert(daysLeft: Int) -> Bool {
        daysLeft <= Policy.alertMaxDays
    }

    /// B-02: the catalog ingredients of the rows that are close to their date and not past it.
    public static func useFirstIngredients(rows: [Row], today: CalendarDay) -> Set<String> {
        var ids = Set<String>()
        for row in rows {
            guard let ingredientId = row.ingredientId else {
                continue
            }
            let days = daysLeft(expiry: row.expiry, today: today)
            if days >= 0 && days <= Policy.alertMaxDays {
                ids.insert(ingredientId)
            }
        }
        return ids
    }

    /// B-03: the badge of a row near its date.
    public static func badge(daysLeft: Int) -> Badge? {
        if daysLeft < 0 {
            return .expired
        }
        if daysLeft <= Policy.soonBadgeMaxDays {
            return .soon
        }
        return nil
    }

    /// B-03: the two-line text of a row near its date.
    public static func expiryText(daysLeft: Int, isEstimate: Bool) -> String {
        let mark = isEstimate ? "~" : ""
        if daysLeft < 0 {
            let days = -daysLeft
            return "Expired \(days) \(plural(days, "day", "days")) ago"
        }
        if daysLeft == 0 {
            return "Exp: today"
        }
        if daysLeft == 1 {
            return "Exp: \(mark)1 day"
        }
        if daysLeft < 60 {
            return "Exp: \(mark)\(daysLeft) days"
        }
        if daysLeft < 365 {
            return "Exp: \(mark)\(daysLeft / 30) months"
        }
        let years = daysLeft / 365
        return "Exp: \(mark)\(years) \(plural(years, "year", "years"))"
    }

    /// B-03: the one-line text of a row near its date.
    public static func expiresInText(daysLeft: Int, isEstimate: Bool) -> String {
        let mark = isEstimate ? "~" : ""
        if daysLeft < 0 {
            let days = -daysLeft
            return "Expired \(days) \(plural(days, "day", "days")) ago"
        }
        if daysLeft == 0 {
            return "Expires today"
        }
        return "Expires in \(mark)\(daysLeft) \(plural(daysLeft, "day", "days"))"
    }

    private static func plural(_ count: Int, _ one: String, _ many: String) -> String {
        count == 1 ? one : many
    }
}
