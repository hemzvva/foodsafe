/// Every threshold and limit of `01-PRODUCT/BUSINESS-RULES.md`, one `static let` per row of its policy table.
/// A rule reads a threshold through this type and never as a literal (`CORE-API.md` §2.1).
public enum Policy {
    /// B-02: days left at or below this count on the `Expiring Soon` card.
    public static let expiringSoonCardMaxDays: Int = 1
    /// B-02: days left from 0 to this are in the banner, the reminder and the use-first set.
    public static let alertMaxDays: Int = 2
    /// B-03: days left from 0 to this carry the badge `Soon`.
    public static let soonBadgeMaxDays: Int = 3
    /// B-08: the most required lines that may be missing in an `Almost Ready` recipe.
    public static let kMissing: Int = 1
    /// B-12, B-27: the four scalars trimmed from both ends of a typed query; nothing else is trimmed.
    public static let queryTrim: [Unicode.Scalar] = [" ", "\t", "\n", "\r"]
    /// B-17: the days the daily reminder covers, today included.
    public static let digestDays: Int = 14
    /// B-17: the reminder minute of a new install (18:00).
    public static let defaultReminderMinute: Int = 1080
    /// B-22: what `+1 min` adds to a timer.
    public static let timerExtendSeconds: Int = 60
    /// B-22: a session untouched for longer than this, with no running timer, is discarded.
    public static let sessionIdleSeconds: Int = 21600
    /// B-22: a system alarm this far or farther from the end of its timer is stale.
    public static let alarmSyncToleranceSeconds: Double = 1
    /// B-25: the most bytes a report attaches.
    public static let reportAttachmentMaxBytes: Int = 262144
    /// B-25: the newest event lines a report carries.
    public static let reportEventLines: Int = 40
    /// B-25: the most scalars of the note of a report.
    public static let reportNoteMax: Int = 500
    /// B-25: the most scalars of a fact of a report.
    public static let reportFactMax: Int = 60
    /// B-26: the newest lines the log on the phone keeps.
    public static let logMaxLines: Int = 200
    /// B-26: the most scalars of the detail of an event.
    public static let eventDetailMax: Int = 64
}
