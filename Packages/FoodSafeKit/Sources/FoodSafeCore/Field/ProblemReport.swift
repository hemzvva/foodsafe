/// B-25: the text of the problem report, format 1, built from its arguments only.
public enum ProblemReport {
    /// The first line of every report.
    public static let firstLine = "FOODSAFE-REPORT 1"

    /// B-25: a fact of the report; control scalars become spaces, spaces are trimmed from both ends, at most 60 scalars are kept; empty reads `unknown`.
    public static func factText(_ raw: String?) -> String {
        let scalars = (raw ?? "").unicodeScalars.map { scalar -> Unicode.Scalar in
            scalar.value < 32 || scalar.value == 127 ? " " : scalar
        }
        let trimmed = trimming(scalars, where: { $0 == " " })
        let kept = trimmed.prefix(Policy.reportFactMax)
        guard !kept.isEmpty else {
            return "unknown"
        }
        return String(String.UnicodeScalarView(kept))
    }

    /// B-25: the note of the person; CRLF and CR become LF, the ends are trimmed, at most 500 scalars are kept; empty reads `none`.
    public static func noteText(_ raw: String?) -> String {
        let source = Array((raw ?? "").unicodeScalars)
        var scalars: [Unicode.Scalar] = []
        var index = 0
        while index < source.count {
            if source[index] == "\r" {
                scalars.append("\n")
                index += index + 1 < source.count && source[index + 1] == "\n" ? 2 : 1
            } else {
                scalars.append(source[index])
                index += 1
            }
        }
        let trimmed = trimming(scalars, where: { Policy.queryTrim.contains($0) })
        let kept = trimmed.prefix(Policy.reportNoteMax)
        guard !kept.isEmpty else {
            return "none"
        }
        return String(String.UnicodeScalarView(kept))
    }

    /// B-25: which saved diagnostic files the report attaches, newest first, while their total stays within the limit; the first file that does not fit ends the selection.
    public static func attachmentPlan(sizes: [Int], limit: Int = Policy.reportAttachmentMaxBytes) -> AttachmentPlan {
        guard !sizes.isEmpty else {
            return AttachmentPlan(state: .none, files: 0, bytes: 0)
        }
        var total = 0
        var count = 0
        for size in sizes {
            if total + size > limit {
                break
            }
            total += size
            count += 1
        }
        guard count > 0 else {
            return AttachmentPlan(state: .tooLarge, files: 0, bytes: 0)
        }
        return AttachmentPlan(state: .included, files: count, bytes: total)
    }

    /// B-25: the whole report text, one fact per line in a fixed order, then the newest event lines, then the note; joined by LF with no line break at the end.
    public static func build(_ record: ReportRecord) -> String {
        let reminder: String
        if let minute = record.reminderMinute {
            reminder = (0...1439).contains(minute) ? "on \(twoDigits(minute / 60)):\(twoDigits(minute % 60))" : "unknown"
        } else {
            reminder = "off"
        }

        let zone: String
        if let offset = record.tzOffsetMinutes, (-720...840).contains(offset) {
            let sign = offset < 0 ? "-" : "+"
            zone = "UTC\(sign)\(twoDigits(abs(offset) / 60)):\(twoDigits(abs(offset) % 60))"
        } else {
            zone = "unknown"
        }

        let plan = attachmentPlan(sizes: record.diagnosticSizes)
        let diagnostics: String
        switch plan.state {
        case .none:
            diagnostics = "none"
        case .included:
            diagnostics = "included (\(plan.files) \(plan.files == 1 ? "file" : "files"), \(plan.bytes) bytes)"
        case .tooLarge:
            diagnostics = "too large (\(record.diagnosticSizes.first ?? 0) bytes)"
        }

        let shown = EventLog.keep(record.eventLines, newest: Policy.reportEventLines)
        let head = shown.count == record.eventLines.count
            ? "Events: \(shown.count)"
            : "Events: \(shown.count) of \(record.eventLines.count)"

        var lines = [
            firstLine,
            "App: \(factText(record.appVersion)) (\(factText(record.build)))",
            "Channel: \(record.channel?.rawValue ?? "unknown")",
            "Device: \(factText(record.deviceModel))",
            "System: iOS \(factText(record.osVersion)) (\(factText(record.osBuild)))",
            "Calendar: \(factText(record.calendar))",
            "Time zone: \(zone)",
            "Notifications: \(record.notifications?.rawValue ?? "unknown")",
            "Alarms: \(record.alarms?.rawValue ?? "unknown")",
            "Reminder: \(reminder)",
            "Text size: \(factText(record.textSize))",
            "Reduce Motion: \(onOff(record.reduceMotion))",
            "Low Power Mode: \(onOff(record.lowPower))",
            "Storage free: \(whole(record.freeMB, low: 0).map { "\($0) MB" } ?? "unknown")",
            "Items: \(whole(record.items, low: 0).map(String.init) ?? "unknown")",
            "Diagnostics: \(diagnostics)",
            head
        ]
        lines += shown
        lines.append("Note: \(noteText(record.note))")
        return lines.joined(separator: "\n")
    }

    private static func trimming(_ scalars: [Unicode.Scalar], where predicate: (Unicode.Scalar) -> Bool) -> ArraySlice<Unicode.Scalar> {
        var slice = ArraySlice(scalars)
        while let first = slice.first, predicate(first) {
            slice = slice.dropFirst()
        }
        while let last = slice.last, predicate(last) {
            slice = slice.dropLast()
        }
        return slice
    }

    private static func onOff(_ value: Bool?) -> String {
        guard let value else {
            return "unknown"
        }
        return value ? "on" : "off"
    }

    private static func whole(_ value: Int?, low: Int) -> Int? {
        guard let value, value >= low else {
            return nil
        }
        return value
    }

    private static func twoDigits(_ value: Int) -> String {
        value < 10 ? "0\(value)" : "\(value)"
    }
}
