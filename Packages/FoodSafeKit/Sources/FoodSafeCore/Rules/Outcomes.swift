/// One outcome that the month tally counts (B-18).
public struct TallyEvent: Sendable, Equatable {
    public let outcome: Outcome
    public let daysLeftAtEvent: Int
    public let day: CalendarDay

    public init(outcome: Outcome, daysLeftAtEvent: Int, day: CalendarDay) {
        self.outcome = outcome
        self.daysLeftAtEvent = daysLeftAtEvent
        self.day = day
    }
}

/// The two numbers of the month tally (B-18).
public struct MonthTally: Sendable, Equatable {
    public let usedInTime: Int
    public let thrownAway: Int

    public init(usedInTime: Int, thrownAway: Int) {
        self.usedInTime = usedInTime
        self.thrownAway = thrownAway
    }
}

/// B-18: the tally of a month.
public enum Outcomes {
    /// B-18: used in time and thrown away, for the month of `today`.
    public static func tally(_ events: [TallyEvent], today: CalendarDay) -> MonthTally {
        var usedInTime = 0
        var thrownAway = 0
        for event in events where event.day.year == today.year && event.day.month == today.month {
            if event.outcome == .used && event.daysLeftAtEvent >= 0 {
                usedInTime += 1
            }
            if event.outcome == .thrownAway {
                thrownAway += 1
            }
        }
        return MonthTally(usedInTime: usedInTime, thrownAway: thrownAway)
    }
}
