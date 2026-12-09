/// The times of one cooking timer (B-22). Seconds are `Double` (C-2); no clock is read, `now` is an argument (C-6).
public struct TimerTimes: Sendable, Equatable {
    public let startedAt: Double
    public let duration: Double
    public let endsAt: Double

    public init(startedAt: Double, duration: Double, endsAt: Double) {
        self.startedAt = startedAt
        self.duration = duration
        self.endsAt = endsAt
    }
}

/// B-22: what a timer reads, its label, the idle text and the session rule.
public enum Timers {
    /// B-22: a timer that starts now for the given seconds.
    public static func start(now: Double, seconds: Int) -> TimerTimes {
        TimerTimes(startedAt: now, duration: Double(seconds), endsAt: now + Double(seconds))
    }

    /// B-22: the timer one minute longer; the start does not move.
    public static func plusMinute(_ times: TimerTimes) -> TimerTimes {
        let extend = Double(Policy.timerExtendSeconds)
        return TimerTimes(startedAt: times.startedAt, duration: times.duration + extend, endsAt: times.endsAt + extend)
    }

    /// B-22: the seconds left, never below zero; a value that is not finite reads as 0 (C-8).
    public static func remaining(_ times: TimerTimes, now: Double) -> Double {
        guard times.startedAt.isFinite, times.duration.isFinite, times.endsAt.isFinite, now.isFinite else {
            return 0
        }
        return max(0, times.endsAt - now)
    }

    /// B-22: how much of the timer has passed, between 0 and 1; 1 when the duration is 0 or less or a value is not finite (C-8).
    public static func fill(_ times: TimerTimes, now: Double) -> Double {
        guard times.startedAt.isFinite, times.duration.isFinite, times.endsAt.isFinite, now.isFinite,
            times.duration > 0
        else {
            return 1
        }
        return min(1, max(0, (now - times.startedAt) / times.duration))
    }

    /// B-22: `08:05 left`, `1:02:03 left`, or `Time's up`; the remaining seconds are rounded up before splitting.
    public static func label(_ times: TimerTimes, now: Double) -> String {
        let rest = remaining(times, now: now)
        if rest == 0 {
            return "Time's up"
        }
        let total = Int(rest.rounded(.up))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let seconds = total % 60
        if hours > 0 {
            return "\(hours):\(twoDigits(minutes)):\(twoDigits(seconds)) left"
        }
        return "\(twoDigits(minutes)):\(twoDigits(seconds)) left"
    }

    /// B-22: `5 sec`, `2 min`, `2 min 5 sec`, `1 h`, `1 h 5 min`; below 0 reads as `0 sec`, and an hour or more drops leftover seconds (C-8).
    public static func idleText(seconds: Int) -> String {
        if seconds < 60 {
            return "\(max(0, seconds)) sec"
        }
        if seconds < 3600 {
            let minutes = seconds / 60
            let rest = seconds % 60
            return rest == 0 ? "\(minutes) min" : "\(minutes) min \(rest) sec"
        }
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        return minutes == 0 ? "\(hours) h" : "\(hours) h \(minutes) min"
    }

    /// B-22: a session untouched longer than the idle limit, with no timer still running, is discarded.
    public static func isSessionDiscarded(now: Double, lastTouchedAt: Double, timerEnds: [Double]) -> Bool {
        now - lastTouchedAt > Double(Policy.sessionIdleSeconds) && !timerEnds.contains(where: { $0 > now })
    }

    /// B-22: the title of the system alarm of a timed step: the step, a middle dot, the recipe.
    public static func alarmTitle(stepTitle: String, recipeTitle: String) -> String {
        "\(stepTitle) · \(recipeTitle)"
    }

    private static func twoDigits(_ value: Int) -> String {
        value < 10 ? "0\(value)" : "\(value)"
    }
}
