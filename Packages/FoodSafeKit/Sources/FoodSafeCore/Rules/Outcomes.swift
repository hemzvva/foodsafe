import Foundation

/// B-18: the monthly tally of the outcomes.
public enum Outcomes {
    /// A stored outcome, with the day of its instant in the person's calendar.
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

    /// The two numbers of the This-month card.
    public struct MonthTally: Sendable, Equatable {
        public let usedInTime: Int
        public let thrownAway: Int

        public init(usedInTime: Int, thrownAway: Int) {
            self.usedInTime = usedInTime
            self.thrownAway = thrownAway
        }
    }

    /// B-18: used in time counts the used events of 0 or more days left; thrown away counts every thrown-away event.
    public static func tally(_ events: [TallyEvent], today: CalendarDay) -> MonthTally {
        var used = 0
        var thrown = 0
        for event in events where event.day.year == today.year && event.day.month == today.month {
            switch event.outcome {
            case .used where event.daysLeftAtEvent >= 0:
                used += 1
            case .thrownAway:
                thrown += 1
            default:
                break
            }
        }
        return MonthTally(usedInTime: used, thrownAway: thrown)
    }
}
