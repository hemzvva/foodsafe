import Foundation
import SwiftData

/// The first stored version of `DATA-MODEL.md` §3.
enum FoodSafeSchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] {
        [StoredRow.self, StoredOutcome.self, StoredSession.self, StoredTimer.self, StoredSettings.self, StoredSaved.self]
    }
}

/// The plan of `DATA-MODEL.md` §9: one version and no stage.
enum FoodSafeMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [FoodSafeSchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}

@Model
final class StoredRow {
    var id: String
    var ingredientId: String?
    var name: String
    var quantityHundredths: Int
    var startingHundredths: Int
    var unitRaw: String
    var zoneRaw: String
    var expiryDay: Int
    var addedAt: Int
    var isEstimate: Bool
    var notes: String

    init(
        id: String, ingredientId: String?, name: String, quantityHundredths: Int, startingHundredths: Int,
        unitRaw: String, zoneRaw: String, expiryDay: Int, addedAt: Int, isEstimate: Bool, notes: String
    ) {
        self.id = id
        self.ingredientId = ingredientId
        self.name = name
        self.quantityHundredths = quantityHundredths
        self.startingHundredths = startingHundredths
        self.unitRaw = unitRaw
        self.zoneRaw = zoneRaw
        self.expiryDay = expiryDay
        self.addedAt = addedAt
        self.isEstimate = isEstimate
        self.notes = notes
    }
}

@Model
final class StoredOutcome {
    var id: String
    var outcomeRaw: String
    var sourceRaw: String
    var ingredientId: String?
    var name: String
    var quantityHundredths: Int
    var unitRaw: String
    var zoneRaw: String
    var daysLeftAtEvent: Int
    var instant: Int
    var dayNumber: Int

    init(
        id: String, outcomeRaw: String, sourceRaw: String, ingredientId: String?, name: String,
        quantityHundredths: Int, unitRaw: String, zoneRaw: String, daysLeftAtEvent: Int, instant: Int, dayNumber: Int
    ) {
        self.id = id
        self.outcomeRaw = outcomeRaw
        self.sourceRaw = sourceRaw
        self.ingredientId = ingredientId
        self.name = name
        self.quantityHundredths = quantityHundredths
        self.unitRaw = unitRaw
        self.zoneRaw = zoneRaw
        self.daysLeftAtEvent = daysLeftAtEvent
        self.instant = instant
        self.dayNumber = dayNumber
    }
}

@Model
final class StoredSession {
    var recipeId: String
    var servings: Int
    var currentStep: Int
    var swapsText: String
    var startedAt: Double
    var touchedAt: Double

    init(recipeId: String, servings: Int, currentStep: Int, swapsText: String, startedAt: Double, touchedAt: Double) {
        self.recipeId = recipeId
        self.servings = servings
        self.currentStep = currentStep
        self.swapsText = swapsText
        self.startedAt = startedAt
        self.touchedAt = touchedAt
    }
}

@Model
final class StoredTimer {
    var stepPosition: Int
    var startedAt: Double
    var duration: Double
    var endsAt: Double
    var alarmId: String?

    init(stepPosition: Int, startedAt: Double, duration: Double, endsAt: Double, alarmId: String?) {
        self.stepPosition = stepPosition
        self.startedAt = startedAt
        self.duration = duration
        self.endsAt = endsAt
        self.alarmId = alarmId
    }
}

@Model
final class StoredSettings {
    var reminderEnabled: Bool
    var reminderMinute: Int
    var welcomeDone: Bool
    var starterDone: Bool
    var revision: Int

    init(reminderEnabled: Bool, reminderMinute: Int, welcomeDone: Bool, starterDone: Bool, revision: Int) {
        self.reminderEnabled = reminderEnabled
        self.reminderMinute = reminderMinute
        self.welcomeDone = welcomeDone
        self.starterDone = starterDone
        self.revision = revision
    }
}

@Model
final class StoredSaved {
    var recipeId: String
    var savedAt: Int

    init(recipeId: String, savedAt: Int) {
        self.recipeId = recipeId
        self.savedAt = savedAt
    }
}
