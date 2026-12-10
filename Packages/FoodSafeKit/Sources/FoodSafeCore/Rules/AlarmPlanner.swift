/// B-22: a timer that a step of the recipe is running, as the alarm plan sees it.
public struct PlannedTimer: Sendable, Equatable {
    public let stepPosition: Int
    public let endsAt: Double
    /// Lower-case text, or nil when the timer owns no alarm.
    public let alarmId: String?
    public let title: String

    public init(stepPosition: Int, endsAt: Double, alarmId: String?, title: String) {
        self.stepPosition = stepPosition
        self.endsAt = endsAt
        self.alarmId = alarmId
        self.title = title
    }
}

/// B-22: an alarm the system holds; nil fire date means it has no fixed date.
public struct SystemAlarm: Sendable, Equatable {
    public let id: String
    public let fireDate: Double?

    public init(id: String, fireDate: Double?) {
        self.id = id
        self.fireDate = fireDate
    }
}

/// B-22: one call of the plan, in the order it is made.
public enum AlarmCall: Sendable, Equatable {
    case requestAuthorization
    case cancel(id: String)
    case forget(stepPosition: Int)
    case schedule(stepPosition: Int, fireDate: Double, title: String)
}

/// B-22: the calls that make the system's alarms equal the running timers. The plan performs no call.
public enum AlarmPlanner {
    /// B-22: request first, then cancels by id, then forgets by step, then schedules by step.
    public static func plan(
        timers: [PlannedTimer],
        now: Double,
        system: [SystemAlarm],
        authorization: PermissionState
    ) -> [AlarmCall] {
        var alarmById = [String: SystemAlarm]()
        for alarm in system where alarmById[alarm.id] == nil {
            alarmById[alarm.id] = alarm
        }
        var owned = Set<String>()
        var cancels = Set<String>()
        var forgets = [Int]()
        var schedules = [AlarmCall]()

        for timer in timers.sorted(by: { $0.stepPosition < $1.stepPosition }) {
            var ownedAlarm: SystemAlarm?
            if let alarmId = timer.alarmId, !owned.contains(alarmId), let alarm = alarmById[alarmId] {
                owned.insert(alarmId)
                ownedAlarm = alarm
            }
            if timer.endsAt <= now {
                if timer.alarmId != nil && ownedAlarm == nil {
                    forgets.append(timer.stepPosition)
                }
                continue
            }
            if let ownedAlarm, let fireDate = ownedAlarm.fireDate,
               abs(fireDate - timer.endsAt) < Policy.alarmSyncToleranceSeconds {
                continue
            }
            if let ownedAlarm {
                cancels.insert(ownedAlarm.id)
            }
            if authorization == .denied {
                if timer.alarmId != nil {
                    forgets.append(timer.stepPosition)
                }
            } else {
                schedules.append(.schedule(stepPosition: timer.stepPosition, fireDate: timer.endsAt, title: timer.title))
            }
        }
        for alarm in system where !owned.contains(alarm.id) {
            cancels.insert(alarm.id)
        }

        var result = [AlarmCall]()
        if authorization == .notDetermined && !schedules.isEmpty {
            result.append(.requestAuthorization)
        }
        result += cancels.sorted().map { AlarmCall.cancel(id: $0) }
        result += forgets.sorted().map { AlarmCall.forget(stepPosition: $0) }
        return result + schedules
    }
}
