import Foundation
import SwiftData
import Testing
@testable import FoodSafeCore
@testable import FoodSafeData

/// The one stub step from V1 to the test-only V2 (DATA-MODEL §9).
enum StubMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [FoodSafeSchemaV1.self, StubSchemaV2.self]
    }

    static var stages: [MigrationStage] {
        [
            MigrationStage.lightweight(
                fromVersion: FoodSafeSchemaV1.self,
                toVersion: StubSchemaV2.self
            )
        ]
    }
}

@Suite("T-11 migration (DATA-MODEL §9)")
@MainActor
struct MigrationTests {
    @Test("a V1 store opens under the plan with the V2 schema and every field survives")
    func v1ToV2() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "foodsafe-migration-test.store")
        try removeStore(at: url)
        defer { try? removeStore(at: url) }

        try writeV1Store(at: url)

        let container = try ModelContainer(
            for: Schema(versionedSchema: StubSchemaV2.self),
            migrationPlan: StubMigrationPlan.self,
            configurations: [ModelConfiguration("FoodSafeMigration", url: url)]
        )
        let context = container.mainContext

        let row = try #require(try context.fetch(FetchDescriptor<StubSchemaV2.StoredRow>()).first)
        #expect(row.id == CountingIds.uuid(1))
        #expect(row.name == "Tomatoes")
        #expect(row.quantityHundredths == 45000)
        #expect(row.expiryDay == 20561)

        let outcome = try #require(try context.fetch(FetchDescriptor<StubSchemaV2.StoredOutcome>()).first)
        #expect(outcome.name == "Old Milk")
        #expect(outcome.daysLeftAtEvent == -3)

        let session = try #require(try context.fetch(FetchDescriptor<StubSchemaV2.StoredSession>()).first)
        #expect(session.recipeId == "tomato-pasta")
        #expect(session.swapsText == "lemon=vinegar")

        let timer = try #require(try context.fetch(FetchDescriptor<StubSchemaV2.StoredTimer>()).first)
        #expect(timer.stepPosition == 2)
        #expect(timer.alarmId == CountingIds.uuid(9))

        let settings = try #require(try context.fetch(FetchDescriptor<StubSchemaV2.StoredSettings>()).first)
        #expect(settings.reminderEnabled == true)
        #expect(settings.reminderMinute == 600)
        #expect(settings.welcomeDone == true)
        #expect(settings.revision == 7)
        #expect(settings.greeting == "")

        let saved = try #require(try context.fetch(FetchDescriptor<StubSchemaV2.StoredSaved>()).first)
        #expect(saved.recipeId == "tomato-pasta")
    }

    private func writeV1Store(at url: URL) throws {
        let container = try ModelContainer(
            for: Schema(versionedSchema: FoodSafeSchemaV1.self),
            migrationPlan: FoodSafeMigrationPlan.self,
            configurations: [ModelConfiguration("FoodSafeMigration", url: url)]
        )
        let context = container.mainContext
        context.insert(
            StoredRow(
                id: CountingIds.uuid(1), ingredientId: "tomato", name: "Tomatoes",
                quantityHundredths: 45000, startingHundredths: 45000, unitRaw: "g", zoneRaw: "fridge",
                expiryDay: 20561, addedAt: 1000, isEstimate: true, notes: "note"
            )
        )
        context.insert(
            StoredOutcome(
                id: CountingIds.uuid(2), outcomeRaw: "thrownAway", sourceRaw: "manual", ingredientId: nil,
                name: "Old Milk", quantityHundredths: 97, unitRaw: "L", zoneRaw: "fridge",
                daysLeftAtEvent: -3, instant: 2000, dayNumber: 20560
            )
        )
        context.insert(
            StoredSession(
                recipeId: "tomato-pasta", servings: 4, currentStep: 2,
                swapsText: "lemon=vinegar", startedAt: 3000.5, touchedAt: 4000.5
            )
        )
        context.insert(
            StoredTimer(
                stepPosition: 2, startedAt: 3000.5, duration: 480, endsAt: 3480.5,
                alarmId: CountingIds.uuid(9)
            )
        )
        context.insert(
            StoredSettings(
                reminderEnabled: true, reminderMinute: 600, welcomeDone: true, starterDone: false, revision: 7
            )
        )
        context.insert(StoredSaved(recipeId: "tomato-pasta", savedAt: 5000))
        try context.save()
    }

    private func removeStore(at url: URL) throws {
        let manager = FileManager.default
        let directory = url.deletingLastPathComponent()
        for name in try manager.contentsOfDirectory(atPath: directory.path)
        where name.hasPrefix(url.lastPathComponent) {
            try manager.removeItem(at: directory.appending(path: name))
        }
    }
}
