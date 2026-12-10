import Foundation
import Testing
@testable import FoodSafeCore

// MARK: - B-22

struct TimerSuite: RuleSuite {
    let rules: Set<String> = ["B-22"]

    func handles(_ vector: Vector) -> Bool {
        ["reading", "idle", "discard", "alarmTitle", "alarmPlan"].contains(vectorKind(vector))
    }

    func check(_ vector: Vector) throws {
        switch vectorKind(vector) {
        case "idle":
            let seconds = try vector.input.required("seconds").int()
            #expect(Timers.idleText(seconds: seconds) == (try vector.expected.string()), "\(vector.label)")
        case "discard":
            let now = try vector.input.required("now").double()
            let lastTouched = try vector.input.required("lastTouchedAt").double()
            let timerText = try vector.input.optionalString("timerEndsAt")
            var ends = [Double]()
            if let timerText {
                ends = [try vector.input.required("timerEndsAt").double()]
                _ = timerText
            }
            let discarded = Timers.isSessionDiscarded(now: now, lastTouchedAt: lastTouched, timerEnds: ends)
            #expect(discarded == (try vector.expected.bool()), "\(vector.label)")
        case "alarmTitle":
            let step = try vector.input.required("stepTitle").string()
            let recipe = try vector.input.required("recipeTitle").string()
            #expect(Timers.alarmTitle(stepTitle: step, recipeTitle: recipe) == (try vector.expected.string()), "\(vector.label)")
        case "reading":
            var times = Timers.start(
                now: try vector.input.required("startedAt").double(),
                seconds: try vector.input.required("durationSeconds").int()
            )
            let extensions = try vector.input.required("plusMinutes").int()
            for _ in 0..<max(extensions, 0) { times = Timers.plusMinute(times) }
            let now = try vector.input.required("now").double()
            let expected = try vector.expected.object()
            let remaining = Timers.remaining(times, now: now)
            let expectedRemaining = try expected["remaining"]?.double() ?? -1
            #expect(abs(remaining - expectedRemaining) <= 1e-9, "\(vector.label) remaining")
            #expect(Timers.label(times, now: now) == (try expected["label"]?.string()), "\(vector.label) label")
            let fill = Timers.fill(times, now: now)
            let expectedFill = try expected["fill"]?.double() ?? -1
            #expect(abs(fill - expectedFill) <= 0.000000001, "\(vector.label) fill")
        case "alarmPlan":
            var timers = [PlannedTimer]()
            for entry in try vector.input.required("timers").array() {
                let alarmValue = try entry["alarmId"]
                let alarmId: String? = alarmValue == nil || alarmValue?.isNull == true ? nil : (try alarmValue?.string())
                timers.append(
                    PlannedTimer(
                        stepPosition: try entry.required("stepPosition").int(),
                        endsAt: try entry.required("endsAt").double(),
                        alarmId: alarmId,
                        title: try entry.required("title").string()
                    )
                )
            }
            var alarms = [SystemAlarm]()
            for entry in try vector.input.required("system").array() {
                let fireValue = try entry["fireDate"]
                let fire: Double? = fireValue == nil || fireValue?.isNull == true ? nil : (try fireValue?.double())
                alarms.append(SystemAlarm(id: try entry.required("id").string(), fireDate: fire))
            }
            let authorizationText = try vector.input.required("authorization").string()
            guard let authorization = PermissionState(rawValue: authorizationText) else {
                Issue.record("\(vector.label): unknown permission \(authorizationText)")
                return
            }
            let plan = AlarmPlanner.plan(
                timers: timers, now: try vector.input.required("now").double(),
                system: alarms, authorization: authorization
            )
            #expect(.array(plan.map(VectorText.call)) == vector.expected, "\(vector.label)")
        default:
            Issue.record("\(vector.label): unknown kind \(vectorKind(vector))")
        }
    }
}

// MARK: - B-25, B-26

struct FieldSuite: RuleSuite {
    let rules: Set<String> = ["B-25", "B-26"]

    func handles(_ vector: Vector) -> Bool {
        let kinds = ["utc", "detail", "eventLine", "eventCodes", "logKeep", "limits", "fact", "note", "attachment", "report"]
        let kind = vectorKind(vector)
        return kind.isEmpty || kinds.contains(kind)
    }

    func check(_ vector: Vector) throws {
        switch vectorKind(vector) {
        case "utc":
            #expect(EventLog.utcText(epoch: try vector.input.required("epoch").int()) == (try vector.expected.string()), "\(vector.label)")
        case "detail":
            #expect(EventLog.detailText(try vector.input.required("raw").string()) == (try vector.expected.string()), "\(vector.label)")
        case "eventLine":
            let codeText = try vector.input.required("code").string()
            let epoch = try vector.input.required("epoch").int()
            let detail = try vector.input.required("detail").string()
            guard let code = EventCode(rawValue: codeText) else {
                #expect(vector.expected.isNull, "\(vector.label): a code outside the list writes nothing")
                return
            }
            #expect(EventLog.line(epoch: epoch, code: code, detail: detail) == (try vector.expected.string()), "\(vector.label)")
        case "eventCodes":
            #expect(EventCode.allCases.map(\.rawValue) == (try vector.expected.stringList()), "\(vector.label)")
        case "logKeep":
            let lines = try vector.input.required("lines").stringList()
            let max = try vector.input.required("max").int()
            #expect(EventLog.keep(lines, newest: max) == (try vector.expected.stringList()), "\(vector.label)")
        case "limits":
            try limits(vector)
        case "fact":
            let raw = try vector.input.optionalString("raw")
            #expect(ProblemReport.factText(raw) == (try vector.expected.string()), "\(vector.label)")
        case "note":
            let raw = try vector.input.optionalString("raw")
            #expect(ProblemReport.noteText(raw) == (try vector.expected.string()), "\(vector.label)")
        case "attachment":
            let sizes = try vector.input.required("sizes").array().compactMap { $0.strictInt() }
            let limit = try vector.input.required("limit").int()
            let plan = ProblemReport.attachmentPlan(sizes: sizes, limit: limit)
            let expected = try vector.expected.object()
            #expect(plan.state.rawValue == (try expected["state"]?.string()), "\(vector.label) state")
            #expect(plan.files == (try expected["files"]?.int()), "\(vector.label) files")
            #expect(plan.bytes == (try expected["bytes"]?.int()), "\(vector.label) bytes")
        case "report":
            let record = try ReportReader.record(from: vector.input.required("report"))
            let expected = try vector.expected.object()
            #expect(ProblemReport.build(record) == (try expected["text"]?.string()), "\(vector.label)")
        default:
            Issue.record("\(vector.label): unknown kind \(vectorKind(vector))")
        }
    }

    /// The `limits` vector of B-25 and the one of B-26 name different symbols; both are checked from the same values.
    private func limits(_ vector: Vector) throws {
        let expected = try vector.expected.object()
        if vector.rule == "B-26" {
            #expect(Policy.logMaxLines == (try expected["logMaxLines"]?.int()), "\(vector.label) log lines")
            #expect(Policy.eventDetailMax == (try expected["detailMax"]?.int()), "\(vector.label) detail")
            return
        }
        #expect(ProblemReport.firstLine == (try expected["firstLine"]?.string()), "\(vector.label) first line")
        #expect(Policy.reportAttachmentMaxBytes == (try expected["attachmentMaxBytes"]?.int()), "\(vector.label) attachment")
        #expect(Policy.reportEventLines == (try expected["eventLines"]?.int()), "\(vector.label) event lines")
        #expect(Policy.reportNoteMax == (try expected["noteMax"]?.int()), "\(vector.label) note")
        #expect(Policy.reportFactMax == (try expected["factMax"]?.int()), "\(vector.label) fact")
        #expect(ReportChannel.allCases.map(\.rawValue) == (try expected["channels"]?.stringList()), "\(vector.label) channels")
        #expect(PermissionState.allCases.map(\.rawValue) == (try expected["permissionWords"]?.stringList()), "\(vector.label) words")
    }
}

/// Reads the `report` object of a B-25 vector into a `ReportRecord`; a value of the wrong type is nil (`TESTING.md` §3.3).
enum ReportReader {
    static func record(from value: JSONValue) throws -> ReportRecord {
        var record = ReportRecord()
        record.appVersion = try value.optionalString("appVersion")
        record.build = try value.optionalString("build")
        let channelText = try value.optionalString("channel")
        record.channel = channelText.flatMap { ReportChannel(rawValue: $0) }
        record.deviceModel = try value.optionalString("deviceModel")
        record.osVersion = try value.optionalString("osVersion")
        record.osBuild = try value.optionalString("osBuild")
        record.calendar = try value.optionalString("calendar")
        record.tzOffsetMinutes = value["tzOffsetMinutes"]?.strictInt()
        let notificationsText = try value.optionalString("notifications")
        record.notifications = notificationsText.flatMap { PermissionState(rawValue: $0) }
        let alarmsText = try value.optionalString("alarms")
        record.alarms = alarmsText.flatMap { PermissionState(rawValue: $0) }
        record.reminderMinute = value["reminderMinute"]?.strictInt()
        record.textSize = try value.optionalString("textSize")
        record.reduceMotion = try value["reduceMotion"]?.bool()
        record.lowPower = try value["lowPower"]?.bool()
        record.freeMB = value["freeMB"]?.strictInt()
        record.items = value["items"]?.strictInt()
        if let sizes = value["diagnosticSizes"] {
            record.diagnosticSizes = try sizes.array().compactMap { $0.strictInt() }
        }
        if let lines = value["eventLines"] {
            record.eventLines = try lines.stringList()
        }
        record.note = try value.optionalString("note")
        return record
    }
}
