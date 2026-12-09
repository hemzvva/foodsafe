import Foundation

/// Every threshold and limit that a rule uses, named as the oracle's constant in
/// lower camel case (`01-PRODUCT/BUSINESS-RULES.md`, table `Policy numbers`).
/// A rule reads a threshold only through this type (CORE-API §2.1).
public enum Policy {
    /// B-02: days left at or below this value count on the Home card `Expiring Soon`.
    public static let expiringSoonCardMaxDays = 1

    /// B-02: days left from 0 to this value count in the alert set and the reminder.
    public static let alertMaxDays = 2

    /// B-03: days left from 0 to this value carry the badge `Soon`.
    public static let soonBadgeMaxDays = 3

    /// B-08: the most required lines that may be missing in an `Almost Ready` recipe.
    public static let kMissing = 1

    /// B-12, B-27: the four scalars trimmed from both ends of a typed query.
    public static let queryTrim: [Unicode.Scalar] = [" ", "\t", "\n", "\r"]

    /// B-17: the days that the daily reminder covers, today included.
    public static let digestDays = 14

    /// B-17: the minute of the day of the reminder of a new install (18:00).
    public static let defaultReminderMinute = 1080

    /// B-22: what `+1 min` adds to a timer, in seconds.
    public static let timerExtendSeconds = 60

    /// B-22: a cooking session untouched for longer than this, with no running timer, is discarded.
    public static let sessionIdleSeconds = 21600

    /// B-22: a system alarm this far or farther from its timer is stale.
    public static let alarmSyncToleranceSeconds = 1

    /// B-25: the most that a problem report attaches, in bytes.
    public static let reportAttachmentMaxBytes = 262144

    /// B-25: the newest event lines that a problem report carries.
    public static let reportEventLines = 40

    /// B-25: the most scalars of the note of a problem report.
    public static let reportNoteMax = 500

    /// B-25: the most scalars of one fact of a problem report.
    public static let reportFactMax = 60

    /// B-26: the newest lines that the event log keeps.
    public static let logMaxLines = 200

    /// B-26: the most scalars of the detail of an event.
    public static let eventDetailMax = 64
}
