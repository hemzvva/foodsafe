import Foundation
import FoodSafeCore

/// The numbers of `DATA-MODEL.md` §5. A test lists the same numbers as literals, so that a change in one place alone fails.
public enum StoreLimits {
    public static let maxRows = 500
    public static let maxNameScalars = 60
    public static let maxNoteScalars = 200
    public static let maxQuantityHundredths = 9_999_999
    public static let maxServings = 12
    public static let timerSumTolerance = 0.001
}

/// `DATA-MODEL.md` §5: one place decides what a stored text is.
public enum FieldText {
    /// Replaces every control scalar with a space, trims spaces, keeps whole characters within `max` scalars, trims again.
    public static func clean(_ text: String, max: Int) -> String {
        var replaced = ""
        for scalar in text.unicodeScalars {
            let value = scalar.value
            let isControl = (value >= 0 && value <= 0x1F) || (value >= 0x7F && value <= 0x9F)
            if isControl {
                replaced.append(" ")
            } else {
                replaced.unicodeScalars.append(scalar)
            }
        }
        let trimmed = trimSpaces(replaced)
        var kept = ""
        var count = 0
        for character in trimmed {
            let scalars = character.unicodeScalars.count
            guard count + scalars <= max else { break }
            kept.append(character)
            count += scalars
        }
        return trimSpaces(kept)
    }

    static func trimSpaces(_ text: String) -> String {
        var scalars = Array(text.unicodeScalars)
        while let first = scalars.first, first == " " { scalars.removeFirst() }
        while let last = scalars.last, last == " " { scalars.removeLast() }
        return String(String.UnicodeScalarView(scalars))
    }
}

/// A stock row and its note, as the Data layer returns it.
public struct StockRecord: Sendable, Equatable, Identifiable {
    public let row: Row
    public let notes: String

    public var id: String { row.id }

    public init(row: Row, notes: String) {
        self.row = row
        self.notes = notes
    }
}

/// What a screen hands in to add or change a row.
public struct RowDraft: Sendable, Equatable {
    public var ingredientId: String?
    public var name: String
    public var quantity: Decimal
    public var unit: MeasureUnit
    public var zone: StorageZone
    public var expiry: CalendarDay
    public var isEstimate: Bool
    public var notes: String

    public init(
        ingredientId: String?,
        name: String,
        quantity: Decimal,
        unit: MeasureUnit,
        zone: StorageZone,
        expiry: CalendarDay,
        isEstimate: Bool,
        notes: String
    ) {
        self.ingredientId = ingredientId
        self.name = name
        self.quantity = quantity
        self.unit = unit
        self.zone = zone
        self.expiry = expiry
        self.isEstimate = isEstimate
        self.notes = notes
    }

    /// B-19: the draft of a picker row, from the catalog's values through the one rule of the starter list.
    public static func catalogDefaults(_ ingredient: Ingredient, today: CalendarDay, id: String, addedAt: Int) -> RowDraft {
        let row = StarterList.row(for: ingredient, today: today, id: id, addedAt: addedAt)
        return RowDraft(
            ingredientId: row.ingredientId,
            name: row.name,
            quantity: row.quantity,
            unit: row.unit,
            zone: row.zone,
            expiry: row.expiry,
            isEstimate: row.isEstimate,
            notes: ""
        )
    }
}

/// What a removal left behind: the record taken out and the outcome it wrote, for Undo.
public struct Removal: Sendable, Equatable {
    public let record: StockRecord
    public let outcomeId: String?

    public init(record: StockRecord, outcomeId: String?) {
        self.record = record
        self.outcomeId = outcomeId
    }
}

/// One timer of the cooking session.
public struct TimerRecord: Sendable, Equatable {
    public let stepPosition: Int
    public let times: TimerTimes
    public let alarmId: String?

    public init(stepPosition: Int, times: TimerTimes, alarmId: String?) {
        self.stepPosition = stepPosition
        self.times = times
        self.alarmId = alarmId
    }
}

/// The cooking in progress.
public struct SessionRecord: Sendable, Equatable {
    public let recipeId: String
    public let servings: Int
    public let currentStep: Int
    public let swaps: [String: String]
    public let startedAt: Double
    public let touchedAt: Double
    /// Ordered by step position.
    public let timers: [TimerRecord]

    public init(
        recipeId: String, servings: Int, currentStep: Int, swaps: [String: String],
        startedAt: Double, touchedAt: Double, timers: [TimerRecord]
    ) {
        self.recipeId = recipeId
        self.servings = servings
        self.currentStep = currentStep
        self.swaps = swaps
        self.startedAt = startedAt
        self.touchedAt = touchedAt
        self.timers = timers
    }
}

/// The one settings record.
public struct SettingsRecord: Sendable, Equatable {
    public let reminderEnabled: Bool
    public let reminderMinute: Int
    public let welcomeDone: Bool
    public let starterDone: Bool

    public init(reminderEnabled: Bool, reminderMinute: Int, welcomeDone: Bool, starterDone: Bool) {
        self.reminderEnabled = reminderEnabled
        self.reminderMinute = reminderMinute
        self.welcomeDone = welcomeDone
        self.starterDone = starterDone
    }
}

/// `DATA-MODEL.md` §6: a bad argument, a full store, a missing record, a second session, or a save that failed.
public enum WriteError: Error, Equatable, Sendable {
    case invalid(String)
    case full
    case notFound
    case sessionExists
    case saveFailed
}

/// A store that cannot be opened or read.
public enum StoreError: Error, Equatable, Sendable {
    case cannotOpen(domain: String, code: Int)
}

/// The three ways a row leaves the stock (B-18).
public enum RemovalKind: Sendable {
    case usedUp
    case thrownAway
    case delete
}

/// The numbers of B-16: how many rows a cook reduced or removed.
public struct CookCounts: Sendable, Equatable {
    public let touched: Int

    public init(touched: Int) {
        self.touched = touched
    }
}
