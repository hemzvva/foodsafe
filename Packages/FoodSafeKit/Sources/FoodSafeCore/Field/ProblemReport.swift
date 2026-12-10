import Foundation

/// B-25: the channel a build came from.
public enum ReportChannel: String, CaseIterable, Sendable {
    case appstore
    case testflight
    case development
}

/// B-25: how much of the diagnostics a report attaches.
public enum AttachmentState: String, Sendable {
    case none
    case included
    case tooLarge = "too-large"
}

/// B-25: which saved diagnostic files a report attaches.
public struct AttachmentPlan: Sendable, Equatable {
    public let state: AttachmentState
    public let files: Int
    public let bytes: Int

    public init(state: AttachmentState, files: Int, bytes: Int) {
        self.state = state
        self.files = files
        self.bytes = bytes
    }
}

/// B-25: the facts a report is built from (`FIELD-QUALITY.md` §3.3). A nil field reads `unknown`.
public struct ReportRecord: Sendable, Equatable {
    public var appVersion: String?
    public var build: String?
    public var channel: ReportChannel?
    public var deviceModel: String?
    public var osVersion: String?
    public var osBuild: String?
    public var calendar: String?
    public var tzOffsetMinutes: Int?
    public var notifications: PermissionState?
    public var alarms: PermissionState?
    public var reminderMinute: Int?
    public var textSize: String?
    public var reduceMotion: Bool?
    public var lowPower: Bool?
    public var freeMB: Int?
    public var items: Int?
    public var diagnosticSizes: [Int]
    public var eventLines: [String]
    public var note: String?

    /// Every field nil or empty.
    public init() {
        diagnosticSizes = []
        eventLines = []
    }
}

/// B-25: the plain text of the problem report.
public enum ProblemReport {
    /// The format number, always the first line.
    public static let firstLine = "FOODSAFE-REPORT 1"

    /// B-25: a fact: control scalars become spaces, spaces are trimmed, at most 60 scalars remain.
    public static func factText(_ raw: String?) -> String {
        var cleaned = ""
        for scalar in (raw ?? "").unicodeScalars {
            let value = scalar.value
            if value < 32 || value == 127 {
                cleaned.append(" ")
            } else {
                cleaned.unicodeScalars.append(scalar)
            }
        }
        let trimmed = TextSupport.trimmed(cleaned, scalars: [" "])
        let cut = TextSupport.cut(trimmed, scalars: Policy.reportFactMax)
        return cut.isEmpty ? "unknown" : cut
    }

    /// B-25: the note: CRLF and CR become LF, the four query scalars are trimmed, at most 500 scalars remain.
    public static func noteText(_ raw: String?) -> String {
        let normalized = (raw ?? "").replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
        let trimmed = TextSupport.trimmed(normalized, scalars: Policy.queryTrim)
        let cut = TextSupport.cut(trimmed, scalars: Policy.reportNoteMax)
        return cut.isEmpty ? "none" : cut
    }

    /// B-25: files newest first while their total stays within the limit; the first that does not fit ends the selection.
    public static func attachmentPlan(sizes: [Int], limit: Int = Policy.reportAttachmentMaxBytes) -> AttachmentPlan {
        guard !sizes.isEmpty else { return AttachmentPlan(state: .none, files: 0, bytes: 0) }
        var total = 0
        var count = 0
        for size in sizes {
            if total + size > limit { break }
            total += size
            count += 1
        }
        if count == 0 { return AttachmentPlan(state: .tooLarge, files: 0, bytes: 0) }
        return AttachmentPlan(state: .included, files: count, bytes: total)
    }

    /// B-25: the whole report, one fact per line, then the newest event lines, then the note.
    public static func build(_ record: ReportRecord) -> String {
        var lines = [firstLine]
        lines.append("App: \(factText(record.appVersion)) (\(factText(record.build)))")
        lines.append("Channel: " + word(record.channel?.rawValue, ReportChannel.allCases.map(\.rawValue)))
        lines.append("Device: " + factText(record.deviceModel))
        lines.append("System: iOS \(factText(record.osVersion)) (\(factText(record.osBuild)))")
        lines.append("Calendar: " + factText(record.calendar))
        lines.append("Time zone: " + zoneText(record.tzOffsetMinutes))
        lines.append("Notifications: " + word(record.notifications?.rawValue, PermissionState.allCases.map(\.rawValue)))
        lines.append("Alarms: " + word(record.alarms?.rawValue, PermissionState.allCases.map(\.rawValue)))
        lines.append("Reminder: " + reminderText(record.reminderMinute))
        lines.append("Text size: " + factText(record.textSize))
        lines.append("Reduce Motion: " + onOff(record.reduceMotion))
        lines.append("Low Power Mode: " + onOff(record.lowPower))
        lines.append("Storage free: " + wholeText(record.freeMB, suffix: " MB"))
        lines.append("Items: " + wholeText(record.items, suffix: ""))
        lines.append("Diagnostics: " + diagnosticsText(record.diagnosticSizes))
        let shown = EventLog.keep(record.eventLines, newest: Policy.reportEventLines)
        if shown.count == record.eventLines.count {
            lines.append("Events: \(shown.count)")
        } else {
            lines.append("Events: \(shown.count) of \(record.eventLines.count)")
        }
        lines += shown
        lines.append("Note: " + noteText(record.note))
        return lines.joined(separator: "\n")
    }

    static func word(_ value: String?, _ allowed: [String]) -> String {
        guard let value, allowed.contains(value) else { return "unknown" }
        return value
    }

    static func onOff(_ value: Bool?) -> String {
        switch value {
        case true: "on"
        case false: "off"
        case nil: "unknown"
        }
    }

    /// A count: 0 or more; nil reads `unknown`.
    static func whole(_ value: Int?) -> Int? {
        guard let value, value >= 0 else { return nil }
        return value
    }

    /// A count and its unit, or `unknown`.
    static func wholeText(_ value: Int?, suffix: String) -> String {
        guard let number = whole(value) else { return "unknown" }
        return String(number) + suffix
    }

    /// B-25: `UTC+01:00` for -720 to 840 minutes; anything else reads `unknown`.
    static func zoneText(_ minutes: Int?) -> String {
        guard let minutes, minutes >= -720, minutes <= 840 else { return "unknown" }
        let sign = minutes < 0 ? "-" : "+"
        let magnitude = abs(minutes)
        return "UTC\(sign)\(Timers.twoDigits(magnitude / 60)):\(Timers.twoDigits(magnitude % 60))"
    }

    /// B-25: `off` without a reminder time, `on 18:00` for 0 to 1439 minutes, `unknown` otherwise.
    static func reminderText(_ minute: Int?) -> String {
        guard let minute else { return "off" }
        guard minute >= 0, minute <= 1439 else { return "unknown" }
        return "on \(Timers.twoDigits(minute / 60)):\(Timers.twoDigits(minute % 60))"
    }

    static func diagnosticsText(_ sizes: [Int]) -> String {
        let plan = attachmentPlan(sizes: sizes)
        switch plan.state {
        case .none:
            return "none"
        case .included:
            return "included (\(plan.files) \(plan.files == 1 ? "file" : "files"), \(plan.bytes) bytes)"
        case .tooLarge:
            return "too large (\(sizes.first ?? 0) bytes)"
        }
    }
}
