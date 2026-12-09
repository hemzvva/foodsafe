/// One running or finished timer as the planner sees it (B-22).
public struct PlannedTimer: Sendable, Equatable {
    public let stepPosition: Int
    public let endsAt: Double
    public let alarmId: String?
    public let title: String

    public init(stepPosition: Int, endsAt: Double, alarmId: String?, title: String) {
        self.stepPosition = stepPosition
        self.endsAt = endsAt
        self.alarmId = alarmId
        self.title = title
    }
}

/// One alarm the system already holds (B-22); `fireDate` is `nil` when the alarm has no fixed date.
public struct SystemAlarm: Sendable, Equatable {
    public let id: String
    public let fireDate: Double?

    public init(id: String, fireDate: Double?) {
        self.id = id
        self.fireDate = fireDate
    }
}

/// One call the plan asks the alarm service to make (B-22); the plan performs no call itself.
public enum AlarmCall: Sendable, Equatable {
    case requestAuthorization
    case cancel(id: String)
    case forget(stepPosition: Int)
    case schedule(stepPosition: Int, fireDate: Double, title: String)
}

/// B-22: the plan of calls that makes the system's alarms equal the running timers.
public enum AlarmPlanner {
    /// B-22: request first, then cancels by id, forgets by step, schedules by step (`COOKING-TIMERS-AND-ALARMS.md` §5).
    public static func plan(
        timers: [PlannedTimer],
        now: Double,
        system: [SystemAlarm],
        authorization: PermissionState
    ) -> [AlarmCall] {
        var byId: [String: SystemAlarm] = [:]
        for alarm in system {
            byId[alarm.id] = alarm
        }
        var owned = Set<String>()
        var cancels = Set<String>()
        var forgets: [Int] = []
        var schedules: [AlarmCall] = []

        for timer in timers.sorted(by: { $0.stepPosition < $1.stepPosition }) {
            var alarm: SystemAlarm?
            if let alarmId = timer.alarmId, !owned.contains(alarmId), let found = byId[alarmId] {
                owned.insert(alarmId)
                alarm = found
            }
            if timer.endsAt <= now {
                if timer.alarmId != nil, alarm == nil {
                    forgets.append(timer.stepPosition)
                }
                continue
            }
            if let alarm, let fireDate = alarm.fireDate,
                abs(fireDate - timer.endsAt) < Double(Policy.alarmSyncToleranceSeconds)
            {
                continue
            }
            if let alarm {
                cancels.insert(alarm.id)
            }
            if authorization == .denied {
                if timer.alarmId != nil {
                    forgets.append(timer.stepPosition)
                }
            } else {
                schedules.append(
                    .schedule(stepPosition: timer.stepPosition, fireDate: timer.endsAt, title: timer.title)
                )
            }
        }
        for alarm in system where !owned.contains(alarm.id) {
            cancels.insert(alarm.id)
        }

        var plan: [AlarmCall] = []
        if authorization == .notDetermined, !schedules.isEmpty {
            plan.append(.requestAuthorization)
        }
        plan += cancels.sorted().map(AlarmCall.cancel)
        plan += forgets.sorted().map(AlarmCall.forget)
        plan += schedules
        return plan
    }
}
