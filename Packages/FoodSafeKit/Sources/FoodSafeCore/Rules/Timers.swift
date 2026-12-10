import Foundation

/// B-22: the three numbers of a running timer, in seconds of the system clock.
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

/// B-22: what a timer reads, when a session is discarded, and the title of its alarm. The clock is an argument.
public enum Timers {
    /// B-22: the three numbers of a timer started now.
    public static func start(now: Double, seconds: Int) -> TimerTimes {
        let duration = Double(max(seconds, 0))
        return TimerTimes(startedAt: now, duration: duration, endsAt: now + duration)
    }

    /// B-22: `+1 min` adds the extend seconds to the duration and to the end.
    public static func plusMinute(_ times: TimerTimes) -> TimerTimes {
        let extra = Double(Policy.timerExtendSeconds)
        return TimerTimes(startedAt: times.startedAt, duration: times.duration + extra, endsAt: times.endsAt + extra)
    }

    /// B-22: the end minus now, never below 0.
    public static func remaining(_ times: TimerTimes, now: Double) -> Double {
        guard times.endsAt.isFinite, now.isFinite else { return 0 }
        return max(0, times.endsAt - now)
    }

    /// B-22: the part of the timer that has passed, held between 0 and 1.
    public static func fill(_ times: TimerTimes, now: Double) -> Double {
        guard times.duration > 0, times.duration.isFinite, now.isFinite, times.startedAt.isFinite, times.endsAt.isFinite else {
            return 1
        }
        let elapsed = (now - times.startedAt) / times.duration
        return min(1, max(0, elapsed))
    }

    /// B-22: `Time's up`, `mm:ss left`, or `h:mm:ss left` from one hour.
    public static func label(_ times: TimerTimes, now: Double) -> String {
        let left = remaining(times, now: now)
        guard left > 0 else { return "Time's up" }
        let rounded = Int(left.rounded(.up))
        let hours = rounded / 3600
        let minutes = (rounded % 3600) / 60
        let seconds = rounded % 60
        if hours > 0 {
            return "\(hours):\(twoDigits(minutes)):\(twoDigits(seconds)) left"
        }
        return "\(twoDigits(minutes)):\(twoDigits(seconds)) left"
    }

    /// B-22: the length of a timer that has not started.
    public static func idleText(seconds: Int) -> String {
        let value = max(0, seconds)
        if value < 60 { return "\(value) sec" }
        if value < 3600 {
            let minutes = value / 60
            let rest = value % 60
            return rest == 0 ? "\(minutes) min" : "\(minutes) min \(rest) sec"
        }
        let hours = value / 3600
        let minutes = (value % 3600) / 60
        return minutes == 0 ? "\(hours) h" : "\(hours) h \(minutes) min"
    }

    /// B-22: a session untouched for longer than the idle seconds, with no running timer, is discarded.
    public static func isSessionDiscarded(now: Double, lastTouchedAt: Double, timerEnds: [Double]) -> Bool {
        let idle = now - lastTouchedAt > Double(Policy.sessionIdleSeconds)
        let running = timerEnds.contains { $0 > now }
        return idle && !running
    }

    /// B-22: the title of a system alarm: the step, a middle dot and the recipe.
    public static func alarmTitle(stepTitle: String, recipeTitle: String) -> String {
        "\(stepTitle) · \(recipeTitle)"
    }

    static func twoDigits(_ value: Int) -> String {
        value < 10 ? "0\(value)" : String(value)
    }
}
