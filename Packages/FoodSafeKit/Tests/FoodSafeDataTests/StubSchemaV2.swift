import SwiftData

/// Test-only V2 schema (DATA-MODEL §9): V1 plus one defaulted field on the settings record.

enum StubSchemaV2: VersionedSchema {
    public static var versionIdentifier: Schema.Version {
        Schema.Version(2, 0, 0)
    }
    public static var models: [any PersistentModel.Type] {
        [StoredRow.self, StoredOutcome.self, StoredSession.self, StoredTimer.self, StoredSettings.self, StoredSaved.self]
    }

    @Model
    public final class StoredRow {
        public var id: String
        public var ingredientId: String?
        public var name: String
        public var quantityHundredths: Int
        public var startingHundredths: Int
        public var unitRaw: String
        public var zoneRaw: String
        public var expiryDay: Int
        public var addedAt: Int
        public var isEstimate: Bool
        public var notes: String

        public init(
            id: String,
            ingredientId: String?,
            name: String,
            quantityHundredths: Int,
            startingHundredths: Int,
            unitRaw: String,
            zoneRaw: String,
            expiryDay: Int,
            addedAt: Int,
            isEstimate: Bool,
            notes: String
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
    public final class StoredOutcome {
        public var id: String
        public var outcomeRaw: String
        public var sourceRaw: String
        public var ingredientId: String?
        public var name: String
        public var quantityHundredths: Int
        public var unitRaw: String
        public var zoneRaw: String
        public var daysLeftAtEvent: Int
        public var instant: Int
        public var dayNumber: Int

        public init(
            id: String,
            outcomeRaw: String,
            sourceRaw: String,
            ingredientId: String?,
            name: String,
            quantityHundredths: Int,
            unitRaw: String,
            zoneRaw: String,
            daysLeftAtEvent: Int,
            instant: Int,
            dayNumber: Int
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
    public final class StoredSession {
        public var recipeId: String
        public var servings: Int
        public var currentStep: Int
        public var swapsText: String
        public var startedAt: Double
        public var touchedAt: Double

        public init(
            recipeId: String,
            servings: Int,
            currentStep: Int,
            swapsText: String,
            startedAt: Double,
            touchedAt: Double
        ) {
            self.recipeId = recipeId
            self.servings = servings
            self.currentStep = currentStep
            self.swapsText = swapsText
            self.startedAt = startedAt
            self.touchedAt = touchedAt
        }
    }

    @Model
    public final class StoredTimer {
        public var stepPosition: Int
        public var startedAt: Double
        public var duration: Double
        public var endsAt: Double
        public var alarmId: String?

        public init(
            stepPosition: Int,
            startedAt: Double,
            duration: Double,
            endsAt: Double,
            alarmId: String?
        ) {
            self.stepPosition = stepPosition
            self.startedAt = startedAt
            self.duration = duration
            self.endsAt = endsAt
            self.alarmId = alarmId
        }
    }

    @Model
    public final class StoredSettings {
        public var reminderEnabled: Bool
        public var reminderMinute: Int
        public var welcomeDone: Bool
        public var starterDone: Bool
        public var revision: Int
        public var greeting: String = ""

        public init(
            reminderEnabled: Bool,
            reminderMinute: Int,
            welcomeDone: Bool,
            starterDone: Bool,
            revision: Int,
            greeting: String = ""
        ) {
            self.reminderEnabled = reminderEnabled
            self.reminderMinute = reminderMinute
            self.welcomeDone = welcomeDone
            self.starterDone = starterDone
            self.revision = revision
            self.greeting = greeting
        }
    }

    @Model
    public final class StoredSaved {
        public var recipeId: String
        public var savedAt: Int

        public init(recipeId: String, savedAt: Int) {
            self.recipeId = recipeId
            self.savedAt = savedAt
        }
    }
}
