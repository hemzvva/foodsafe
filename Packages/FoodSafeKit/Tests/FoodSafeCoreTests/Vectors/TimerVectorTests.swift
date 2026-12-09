import Testing
@testable import FoodSafeCore

@Suite("T-10b vectors: timers and the alarm plan")
struct TimerVectorTests {
    @Test("B-22 timer reading", arguments: try Fixtures.vectors(of: "B-22"))
    func b22(_ vector: Vector) throws {
        let kind = try #require(vector.input["kind"]).string()
        switch kind {
        case "reading":
            var times = Timers.start(
                now: try VectorRead.number(vector.input["startedAt"]),
                seconds: try #require(vector.input["durationSeconds"]).int()
            )
            for _ in 0..<(try #require(vector.input["plusMinutes"]).int()) {
                times = Timers.plusMinute(times)
            }
            let now = try VectorRead.number(vector.input["now"])
            let expected = try vector.expected.object()
            let wantRemaining = try VectorRead.number(expected["remaining"])
            let wantLabel = try #require(expected["label"]).string()
            let wantFill = try VectorRead.number(expected["fill"])
            #expect(Timers.remaining(times, now: now) == wantRemaining, "\(vector.label) remaining")
            #expect(Timers.label(times, now: now) == wantLabel, "\(vector.label) label")
            let fill = Timers.fill(times, now: now)
            #expect(abs(fill - wantFill) <= 0.000000001, "\(vector.label) fill")
        case "idle":
            let want = try vector.expected.string()
            let seconds = try #require(vector.input["seconds"]).int()
            #expect(Timers.idleText(seconds: seconds) == want, "\(vector.label)")
        case "discard":
            let now = try VectorRead.number(vector.input["now"])
            let lastTouchedAt = try VectorRead.number(vector.input["lastTouchedAt"])
            var timerEnds: [Double] = []
            if let value = vector.input["timerEndsAt"], !value.isNull {
                timerEnds = [try VectorRead.number(value)]
            }
            let want = try vector.expected.bool()
            let discarded = Timers.isSessionDiscarded(now: now, lastTouchedAt: lastTouchedAt, timerEnds: timerEnds)
            #expect(discarded == want, "\(vector.label)")
        case "alarmTitle":
            let stepTitle = try #require(vector.input["stepTitle"]).string()
            let recipeTitle = try #require(vector.input["recipeTitle"]).string()
            let want = try vector.expected.string()
            #expect(Timers.alarmTitle(stepTitle: stepTitle, recipeTitle: recipeTitle) == want, "\(vector.label)")
        case "alarmPlan":
            let authorizationText = try #require(vector.input["authorization"]).string()
            let authorization = try #require(
                PermissionState(rawValue: authorizationText), "\(vector.label): \(authorizationText)"
            )
            let now = try VectorRead.number(vector.input["now"])
            var timers: [PlannedTimer] = []
            for value in try #require(vector.input["timers"]).array() {
                let alarmId = try VectorText.optionalText(value["alarmId"])
                timers.append(
                    PlannedTimer(
                        stepPosition: try #require(value["stepPosition"]).int(),
                        endsAt: try VectorRead.number(value["endsAt"]),
                        alarmId: alarmId,
                        title: try #require(value["title"]).string()
                    )
                )
            }
            var system: [SystemAlarm] = []
            for value in try #require(vector.input["system"]).array() {
                var fireDate: Double?
                if let raw = value["fireDate"], !raw.isNull {
                    fireDate = try VectorRead.number(raw)
                }
                system.append(
                    SystemAlarm(id: try #require(value["id"]).string(), fireDate: fireDate)
                )
            }
            let plan = AlarmPlanner.plan(timers: timers, now: now, system: system, authorization: authorization)
            let actual = plan.map(callJSON)
            let normalized = actual.map(normalizedNumbers)
            let want = normalizedNumbers(vector.expected)
            #expect(.array(normalized) == want, "\(vector.label)")
        default:
            Issue.record("\(vector.label): unknown kind \(kind)")
        }
    }

    private func callJSON(_ call: AlarmCall) -> JSONValue {
        switch call {
        case .requestAuthorization:
            return .object(["op": .string("requestAuthorization")])
        case .cancel(let id):
            return .object(["op": .string("cancel"), "id": .string(id)])
        case .forget(let stepPosition):
            return .object(["op": .string("forget"), "stepPosition": .int(stepPosition)])
        case .schedule(let stepPosition, let fireDate, let title):
            return .object([
                "op": .string("schedule"),
                "stepPosition": .int(stepPosition),
                "fireDate": .double(fireDate),
                "title": .string(title)
            ])
        }
    }

    /// The vectors write whole seconds without a fraction; both sides read as `Double` here (TESTING §3.4).
    private func normalizedNumbers(_ value: JSONValue) -> JSONValue {
        switch value {
        case .int(let number):
            return .double(Double(number))
        case .array(let items):
            return .array(items.map(normalizedNumbers))
        case .object(let fields):
            return .object(fields.mapValues(normalizedNumbers))
        default:
            return value
        }
    }
}

extension VectorText {
    /// A text field of a vector, or `nil` for a JSON `null`.
    static func optionalText(_ value: JSONValue?) throws -> String? {
        guard let value, !value.isNull else {
            return nil
        }
        return try value.string()
    }
}
