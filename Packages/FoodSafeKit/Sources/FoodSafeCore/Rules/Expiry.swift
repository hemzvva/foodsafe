import Foundation

/// B-01, B-02, B-03: the days left of a row, the three alert sets, the badge and the two expiry texts.
public enum Expiry {
    /// B-01: the number of calendar days from `today` to `expiry`.
    public static func daysLeft(expiry: CalendarDay, today: CalendarDay) -> Int {
        expiry.days(since: today)
    }

    /// B-02: the row counts on the `Expiring Soon` card.
    public static func isInExpiringCard(daysLeft: Int) -> Bool {
        daysLeft <= Policy.expiringSoonCardMaxDays
    }

    /// B-02: the row is in the banner, the reminder and the alert set.
    public static func isInAlert(daysLeft: Int) -> Bool {
        daysLeft <= Policy.alertMaxDays
    }

    /// B-02: the catalog ingredients of which the person owns a row that expires today or within the alert days.
    /// An expired row is never a reason to cook something.
    public static func useFirstIngredients(rows: [Row], today: CalendarDay) -> Set<String> {
        var result = Set<String>()
        for row in rows {
            guard let ingredientId = row.ingredientId else { continue }
            let left = daysLeft(expiry: row.expiry, today: today)
            guard left >= 0, left <= Policy.alertMaxDays else { continue }
            result.insert(ingredientId)
        }
        return result
    }

    /// B-03: `Expired` below 0, `Soon` from 0 to the badge days, none above.
    public static func badge(daysLeft: Int) -> Badge? {
        if daysLeft < 0 { return .expired }
        if daysLeft <= Policy.soonBadgeMaxDays { return .soon }
        return nil
    }

    /// B-03: the one line under an inventory row.
    public static func expiryText(daysLeft: Int, isEstimate: Bool) -> String {
        if daysLeft < 0 {
            let days = -daysLeft
            return "Expired \(days) \(days == 1 ? "day" : "days") ago"
        }
        if daysLeft == 0 { return "Exp: today" }
        let mark = isEstimate ? "~" : ""
        if daysLeft == 1 { return "Exp: \(mark)1 day" }
        if daysLeft < 60 { return "Exp: \(mark)\(daysLeft) days" }
        if daysLeft < 365 { return "Exp: \(mark)\(daysLeft / 30) months" }
        let years = daysLeft / 365
        return "Exp: \(mark)\(years) \(years == 1 ? "year" : "years")"
    }

    /// B-03: the detail text of the Use First list.
    public static func expiresInText(daysLeft: Int, isEstimate: Bool) -> String {
        if daysLeft < 0 {
            let days = -daysLeft
            return "Expired \(days) \(days == 1 ? "day" : "days") ago"
        }
        if daysLeft == 0 { return "Expires today" }
        let mark = isEstimate ? "~" : ""
        return "Expires in \(mark)\(daysLeft) \(daysLeft == 1 ? "day" : "days")"
    }
}
