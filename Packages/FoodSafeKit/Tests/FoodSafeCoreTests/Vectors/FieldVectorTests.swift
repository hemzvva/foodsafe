import Testing
@testable import FoodSafeCore

@Suite("T-10c vectors: problem report and event log")
struct FieldVectorTests {
    @Test("B-25 problem report", arguments: try Fixtures.vectors(of: "B-25"))
    func b25(_ vector: Vector) throws {
        let kind = try #require(vector.input["kind"]).string()
        switch kind {
        case "fact":
            let raw = try VectorText.optionalText(vector.input["raw"])
            let want = try vector.expected.string()
            #expect(ProblemReport.factText(raw) == want, "\(vector.label)")
        case "note":
            let raw = try VectorText.optionalText(vector.input["raw"])
            let want = try vector.expected.string()
            #expect(ProblemReport.noteText(raw) == want, "\(vector.label)")
        case "attachment":
            var sizes: [Int] = []
            for value in try #require(vector.input["sizes"]).array() {
                sizes.append(try value.int())
            }
            let limit = try #require(vector.input["limit"]).int()
            let plan = ProblemReport.attachmentPlan(sizes: sizes, limit: limit)
            let actual = JSONValue.object([
                "state": .string(plan.state.rawValue),
                "files": .int(plan.files),
                "bytes": .int(plan.bytes)
            ])
            #expect(actual == vector.expected, "\(vector.label)")
        case "limits":
            let actual = JSONValue.object([
                "attachmentMaxBytes": .int(Policy.reportAttachmentMaxBytes),
                "channels": .array(ReportChannel.allCases.map { .string($0.rawValue) }),
                "eventLines": .int(Policy.reportEventLines),
                "factMax": .int(Policy.reportFactMax),
                "firstLine": .string(ProblemReport.firstLine),
                "noteMax": .int(Policy.reportNoteMax),
                "permissionWords": .array(PermissionState.allCases.map { .string($0.rawValue) })
            ])
            #expect(actual == vector.expected, "\(vector.label)")
        case "report":
            let record = try Self.record(from: #require(vector.input["report"]))
            let want = try #require(vector.expected.object()["text"]).string()
            #expect(ProblemReport.build(record) == want, "\(vector.label)")
        default:
            Issue.record("\(vector.label): unknown kind \(kind)")
        }
    }

    @Test("B-26 event log", arguments: try Fixtures.vectors(of: "B-26"))
    func b26(_ vector: Vector) throws {
        let kind = try #require(vector.input["kind"]).string()
        switch kind {
        case "utc":
            let epoch = try #require(vector.input["epoch"]).int()
            let want = try vector.expected.string()
            #expect(EventLog.utcText(epoch: epoch) == want, "\(vector.label)")
        case "detail":
            let raw = try #require(vector.input["raw"]).string()
            let want = try vector.expected.string()
            #expect(EventLog.detailText(raw) == want, "\(vector.label)")
        case "eventLine":
            let epoch = try #require(vector.input["epoch"]).int()
            let codeText = try #require(vector.input["code"]).string()
            let detail = try #require(vector.input["detail"]).string()
            if let code = EventCode(rawValue: codeText) {
                let want = try vector.expected.string()
                #expect(EventLog.line(epoch: epoch, code: code, detail: detail) == want, "\(vector.label)")
            } else {
                #expect(vector.expected.isNull, "\(vector.label)")
            }
        case "eventCodes":
            let want = try VectorRead.ids(vector.expected)
            #expect(EventCode.allCases.map(\.rawValue) == want, "\(vector.label)")
        case "logKeep":
            var lines: [String] = []
            for value in try #require(vector.input["lines"]).array() {
                lines.append(try value.string())
            }
            let max = try #require(vector.input["max"]).int()
            let want = try VectorRead.ids(vector.expected)
            #expect(EventLog.keep(lines, newest: max) == want, "\(vector.label)")
        case "limits":
            let actual = JSONValue.object([
                "detailMax": .int(Policy.eventDetailMax),
                "logMaxLines": .int(Policy.logMaxLines)
            ])
            #expect(actual == vector.expected, "\(vector.label)")
        default:
            Issue.record("\(vector.label): unknown kind \(kind)")
        }
    }

    @Test("B-25 an empty record is the 18-line report of CORE-API §6")
    func emptyReport() {
        let want = [
            "FOODSAFE-REPORT 1",
            "App: unknown (unknown)",
            "Channel: unknown",
            "Device: unknown",
            "System: iOS unknown (unknown)",
            "Calendar: unknown",
            "Time zone: unknown",
            "Notifications: unknown",
            "Alarms: unknown",
            "Reminder: off",
            "Text size: unknown",
            "Reduce Motion: unknown",
            "Low Power Mode: unknown",
            "Storage free: unknown",
            "Items: unknown",
            "Diagnostics: none",
            "Events: 0",
            "Note: none"
        ].joined(separator: "\n")
        #expect(ProblemReport.build(ReportRecord()) == want)
    }

    // MARK: - Lenient reading of the `report` object (TESTING §3.3)

    private static func record(from value: JSONValue) throws -> ReportRecord {
        let object = try value.object()
        var record = ReportRecord()
        record.appVersion = text(object["appVersion"])
        record.build = text(object["build"])
        record.channel = object["channel"].flatMap { $0.stringValue }.flatMap(ReportChannel.init(rawValue:))
        record.deviceModel = text(object["deviceModel"])
        record.osVersion = text(object["osVersion"])
        record.osBuild = text(object["osBuild"])
        record.calendar = text(object["calendar"])
        record.tzOffsetMinutes = integer(object["tzOffsetMinutes"])
        record.notifications = object["notifications"].flatMap { $0.stringValue }.flatMap(PermissionState.init(rawValue:))
        record.alarms = object["alarms"].flatMap { $0.stringValue }.flatMap(PermissionState.init(rawValue:))
        record.reminderMinute = integer(object["reminderMinute"])
        record.textSize = text(object["textSize"])
        if let flag = object["reduceMotion"], case .bool(let value) = flag {
            record.reduceMotion = value
        }
        if let flag = object["lowPower"], case .bool(let value) = flag {
            record.lowPower = value
        }
        record.freeMB = integer(object["freeMB"])
        record.items = integer(object["items"])
        if let list = object["diagnosticSizes"], case .array(let items) = list {
            record.diagnosticSizes = items.compactMap { item in
                if case .int(let number) = item {
                    return number
                }
                return nil
            }
        }
        if let list = object["eventLines"], case .array(let items) = list {
            record.eventLines = items.compactMap { item in
                if case .string(let text) = item {
                    return text
                }
                return nil
            }
        }
        record.note = text(object["note"])
        return record
    }

    private static func text(_ value: JSONValue?) -> String? {
        guard let value, case .string(let text) = value else {
            return nil
        }
        return text
    }

    private static func integer(_ value: JSONValue?) -> Int? {
        guard let value, case .int(let number) = value else {
            return nil
        }
        return number
    }
}

extension JSONValue {
    /// The text of the value, or `nil` when it is not a text (the lenient reading of TESTING §3.3).
    fileprivate var stringValue: String? {
        if case .string(let text) = self {
            return text
        }
        return nil
    }
}
