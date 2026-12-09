import Foundation
import SwiftData
import Testing
@testable import FoodSafeCore
@testable import FoodSafeData

@Suite("T-11 update, remove and restore")
@MainActor
struct RowOperationTests {
    @Test("§10.4 a custom row can be renamed, a catalog row cannot; a higher quantity raises the starting quantity")
    func update() throws {
        let recorder = EventRecorder()
        let store = try openTestStore(content: testContent(), recorder: recorder, ids: CountingIds())
        let expiry = try day("2026-05-01")

        let custom = try store.add(testDraft(name: "Old name", quantity: 100, expiry: expiry), at: 111)
        let renamed = try store.update(
            id: custom.id,
            testDraft(name: "New name", quantity: 150, expiry: try day("2026-06-01"), notes: "n")
        )
        #expect(renamed.row.name == "New name")
        #expect(renamed.row.quantity == 150)
        #expect(renamed.row.startingQuantity == 150)
        #expect(renamed.row.id == custom.id)
        #expect(renamed.row.addedAt == 111)
        #expect(renamed.notes == "n")

        let lowered = try store.update(
            id: custom.id, testDraft(name: "New name", quantity: 120, expiry: expiry)
        )
        #expect(lowered.row.quantity == 120)
        #expect(lowered.row.startingQuantity == 150)

        let catalog = try store.add(testDraft(ingredientId: "tomato", name: "x", quantity: 10, expiry: expiry), at: 222)
        let attempted = try store.update(
            id: catalog.id,
            testDraft(ingredientId: "tomato", name: "Hacked", quantity: 20, expiry: expiry)
        )
        #expect(attempted.row.name == "Tomatoes")
        #expect(attempted.row.ingredientId == "tomato")
        #expect(attempted.row.addedAt == 222)

        #expect(throws: WriteError.notFound) {
            _ = try store.update(id: CountingIds.uuid(9999), testDraft(name: "x", quantity: 1, expiry: expiry))
        }
    }

    @Test("§10.5 usedUp and thrownAway write one outcome in the same save; delete writes none; restore brings the row back")
    func removeAndRestore() throws {
        let recorder = EventRecorder()
        let store = try openTestStore(content: testContent(), recorder: recorder, ids: CountingIds())
        let today = try day("2026-04-18")
        let expiry = try day("2026-04-20")

        let used = try store.add(testDraft(name: "Milk", quantity: 2, unit: .l, expiry: expiry), at: 10)
        _ = try store.update(id: used.id, testDraft(name: "Milk", quantity: 1, unit: .l, expiry: expiry))
        let removal = try store.remove(id: used.id, kind: .usedUp, at: 5000, today: today)
        #expect(removal.outcomeId != nil)
        #expect(mustStock(store).isEmpty)

        let outcomes = storedOutcomes(store)
        #expect(outcomes.count == 1)
        #expect(outcomes.first?.outcomeRaw == "used")
        #expect(outcomes.first?.sourceRaw == "manual")
        #expect(outcomes.first?.name == "Milk")
        #expect(outcomes.first?.quantityHundredths == 100)
        #expect(outcomes.first?.unitRaw == "L")
        #expect(outcomes.first?.daysLeftAtEvent == 2)
        #expect(outcomes.first?.instant == 5000)
        #expect(outcomes.first?.dayNumber == today.dayNumber)
        #expect(outcomes.first?.id == removal.outcomeId)

        try store.restore(removal)
        #expect(mustStock(store).first?.row.quantity == 1)
        #expect(mustStock(store).first?.id == used.id)
        #expect(storedOutcomes(store).isEmpty)
        #expect(throws: WriteError.invalid("row")) {
            try store.restore(removal)
        }

        let gone = try store.add(testDraft(name: "Gone", quantity: 1, expiry: expiry), at: 20)
        _ = try store.remove(id: gone.id, kind: .thrownAway, at: 6000, today: today)
        #expect(storedOutcomes(store).first?.outcomeRaw == "thrownAway")

        let deleted = try store.add(testDraft(name: "Deleted", quantity: 1, expiry: expiry), at: 30)
        let deleteRemoval = try store.remove(id: deleted.id, kind: .delete, at: 7000, today: today)
        #expect(deleteRemoval.outcomeId == nil)
        #expect(storedOutcomes(store).count == 1)
    }

    @Test("§10.5 restore refuses at 500 rows")
    func restoreFull() throws {
        let recorder = EventRecorder()
        let store = try openTestStore(content: testContent(), recorder: recorder, ids: CountingIds())
        let expiry = try day("2027-01-01")
        let today = try day("2026-04-18")
        let first = try store.add(testDraft(name: "first", quantity: 1, expiry: expiry), at: 1)
        let removal = try store.remove(id: first.id, kind: .delete, at: 2, today: today)
        for index in 1...500 {
            _ = try store.add(testDraft(name: "filler \(index)", quantity: 1, expiry: expiry), at: index)
        }
        #expect(throws: WriteError.full) {
            try store.restore(removal)
        }
    }
}
