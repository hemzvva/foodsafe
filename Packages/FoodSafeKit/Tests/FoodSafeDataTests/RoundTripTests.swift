import Foundation
import SwiftData
import Testing
@testable import FoodSafeCore
@testable import FoodSafeData

@Suite("T-11 round trips, limits and the schema")
@MainActor
struct RoundTripTests {
    @Test("§10.1 every field of a row comes back equal; quantities keep their digits")
    func rowRoundTrip() throws {
        let recorder = EventRecorder()
        let store = try openTestStore(content: testContent(), recorder: recorder, ids: CountingIds())
        let expiry = try day("2026-05-01")

        let catalog = try store.add(
            testDraft(ingredientId: "tomato", name: "ignored", quantity: try dec("0.97"), expiry: expiry),
            at: 1000
        )
        #expect(catalog.row.name == "Tomatoes")
        #expect(catalog.row.quantity == (mustDec("0.97")))
        #expect(catalog.row.startingQuantity == (mustDec("0.97")))

        let custom = try store.add(
            testDraft(
                name: "My 🍎 apples", quantity: try dec("1234.56"), expiry: expiry,
                isEstimate: true, notes: "e\u{0301} 🥛 note"
            ),
            at: 2000
        )
        #expect(custom.row.ingredientId == nil)
        #expect(custom.row.name == "My 🍎 apples")
        #expect(custom.row.isEstimate)
        #expect(custom.notes == "e\u{0301} 🥛 note")

        for text in ["0.01", "99999.99"] {
            let added = try store.add(
                testDraft(name: "q \(text)", quantity: try dec(text), expiry: expiry), at: 3000
            )
            #expect(added.row.quantity == (mustDec(text)), "\(text)")
        }

        let rounded = try store.add(
            testDraft(name: "half up", quantity: try dec("0.005"), expiry: expiry), at: 4000
        )
        #expect(rounded.row.quantity == (mustDec("0.01")))

        #expect(throws: WriteError.invalid("quantity")) {
            _ = try store.add(testDraft(name: "too small", quantity: try dec("0.004"), expiry: expiry), at: 5000)
        }
        #expect(throws: WriteError.invalid("quantity")) {
            _ = try store.add(testDraft(name: "too big", quantity: try dec("100000"), expiry: expiry), at: 5000)
        }
        #expect(throws: WriteError.invalid("ingredient")) {
            _ = try store.add(
                testDraft(ingredientId: "no-such", name: "x", quantity: 1, expiry: expiry), at: 5000
            )
        }

        let all = mustStock(store)
        #expect(all.count == 5)
        #expect(all.first(where: { $0.id == custom.id })?.row.addedAt == 2000)
        #expect(all.first(where: { $0.id == catalog.id })?.row.expiry == expiry)
    }

    @Test("§10.2 a catalog row shows the content's current name; an outcome keeps its name")
    func nameSnapshot() throws {
        let container = try inMemoryContainer()
        let recorder = EventRecorder()
        let ids = CountingIds()
        let contentA = testContent()
        let renamed = ContentBundle(
            ingredients: [testIngredient("tomato", name: "Cherry Tomatoes", quantity: 450)],
            recipes: [testRecipe("tomato-pasta")],
            clusters: [],
            factors: []
        )
        let without = ContentBundle(ingredients: [], recipes: [testRecipe("tomato-pasta")], clusters: [], factors: [])

        let storeA = try openTestStore(content: contentA, recorder: recorder, ids: ids, containerMaker: { container })
        let expiry = try day("2026-05-01")
        let added = try storeA.add(
            testDraft(ingredientId: "tomato", name: "x", quantity: 10, expiry: expiry), at: 100
        )
        #expect(added.row.name == "Tomatoes")

        let storeB = try openTestStore(content: renamed, recorder: recorder, ids: ids, containerMaker: { container })
        #expect(mustStock(storeB).first?.row.name == "Cherry Tomatoes")

        let storeC = try openTestStore(content: without, recorder: recorder, ids: ids, containerMaker: { container })
        #expect(mustStock(storeC).first?.row.name == "Tomatoes")

        _ = try storeA.remove(id: added.id, kind: .usedUp, at: 200, today: try day("2026-04-18"))
        #expect(storedOutcomes(storeA).first?.name == "Tomatoes")
    }

    @Test("§10.3 the 500th row is added, the 501st is full, and a removal frees a place")
    func rowLimit() throws {
        let recorder = EventRecorder()
        let store = try openTestStore(content: testContent(), recorder: recorder, ids: CountingIds())
        let expiry = try day("2027-01-01")
        var firstId = ""
        for index in 1...500 {
            let added = try store.add(testDraft(name: "row \(index)", quantity: 1, expiry: expiry), at: index)
            if index == 1 {
                firstId = added.id
            }
        }
        #expect(throws: WriteError.full) {
            _ = try store.add(testDraft(name: "one too many", quantity: 1, expiry: expiry), at: 501)
        }
        _ = try store.remove(id: firstId, kind: .delete, at: 600, today: try day("2026-04-18"))
        _ = try store.add(testDraft(name: "fits again", quantity: 1, expiry: expiry), at: 601)
        #expect(store.rowCount() == 500)
    }

    @Test("§10.3 applyStarter past the limit adds none")
    func starterLimit() throws {
        let recorder = EventRecorder()
        let store = try openTestStore(content: testContent(), recorder: recorder, ids: CountingIds())
        let expiry = try day("2027-01-01")
        for index in 1...499 {
            _ = try store.add(testDraft(name: "row \(index)", quantity: 1, expiry: expiry), at: index)
        }
        let lemon = testIngredient("lemon", name: "Lemons", unit: .pcs, quantity: 4)
        let vinegar = testIngredient("vinegar", name: "White Vinegar", unit: .ml, zone: .pantry, quantity: 1000)
        #expect(throws: WriteError.full) {
            try store.applyStarter([lemon, vinegar], today: try day("2026-04-18"), at: 1000)
        }
        #expect(store.rowCount() == 499)
        #expect(mustSettings(store).starterDone == false)
    }

    @Test("§10.3 names and notes are cut at their limits; FieldText.clean is idempotent and never cuts a character in two")
    func textLimits() throws {
        let recorder = EventRecorder()
        let store = try openTestStore(content: testContent(), recorder: recorder, ids: CountingIds())
        let expiry = try day("2027-01-01")
        let longName = String(repeating: "a", count: 70)
        let longNote = String(repeating: "n", count: 250)
        let added = try store.add(
            testDraft(name: longName, quantity: 1, expiry: expiry, notes: longNote), at: 1
        )
        #expect(added.row.name.unicodeScalars.count == 60)
        #expect(added.notes.unicodeScalars.count == 200)

        #expect(FieldText.clean("  hi\tthere\n", max: 60) == "hi there")
        #expect(FieldText.clean("ab\u{0301}cd", max: 2) == "a")
        #expect(FieldText.clean("ab\u{0301}cd", max: 3) == "ab\u{0301}")
        #expect(FieldText.clean("ab\u{0301}cd", max: 4) == "ab\u{0301}c")
        for sample in ["  x  ", "a\tb\r\nc", "e\u{0301} 🍎 test"] {
            #expect(FieldText.clean(FieldText.clean(sample, max: 5), max: 5) == FieldText.clean(sample, max: 5))
        }

        #expect(StoreLimits.maxRows == 500)
        #expect(StoreLimits.maxNameScalars == 60)
        #expect(StoreLimits.maxNoteScalars == 200)
        #expect(StoreLimits.maxQuantityHundredths == 9_999_999)
        #expect(StoreLimits.maxServings == 12)
        #expect(StoreLimits.timerSumTolerance == 0.001)
    }

    @Test("§10.14 doubles come back bit for bit and the swaps text round trips sorted")
    func doublesAndSwaps() throws {
        let recorder = EventRecorder()
        let store = try openTestStore(content: testContent(), recorder: recorder, ids: CountingIds())
        try store.startSession(
            recipeId: "tomato-pasta", servings: 2,
            swaps: ["lemon": "vinegar", "garlic": "tomato"], now: 1_700_000_000.123456
        )
        #expect(mustSession(store)?.startedAt == 1_700_000_000.123456)

        let sessions = try store.context.fetch(FetchDescriptor<StoredSession>())
        #expect(sessions.first?.swapsText == "garlic=tomato;lemon=vinegar")
        #expect(SwapsText.decode("garlic=tomato;lemon=vinegar") == ["garlic": "tomato", "lemon": "vinegar"])
        #expect(SwapsText.decode("lemon=vinegar;garlic=tomato") == nil)
        #expect(SwapsText.decode("garlic=tomato;garlic=x") == nil)
        #expect(SwapsText.decode("garlic") == nil)
        #expect(SwapsText.encode(["b": "y", "a": "x"]) == "a=x;b=y")
        #expect(SwapsText.encode([:]) == "")

        store.context.insert(
            StoredTimer(stepPosition: 1, startedAt: 1000.25, duration: 1000.5, endsAt: 2000.75, alarmId: nil)
        )
        try backdoorSave(store)
        #expect(mustSession(store)?.timers.first?.times.duration == 1000.5)
        #expect(mustSession(store)?.timers.first?.times.startedAt == 1000.25)
    }

    @Test("§10.15 the schema has exactly the six records; the plan has one schema and no stage")
    func schemaShape() {
        let models = FoodSafeSchemaV1.models
        #expect(models.count == 6)
        let expected: [ObjectIdentifier] = [
            ObjectIdentifier(StoredRow.self), ObjectIdentifier(StoredOutcome.self),
            ObjectIdentifier(StoredSession.self), ObjectIdentifier(StoredTimer.self),
            ObjectIdentifier(StoredSettings.self), ObjectIdentifier(StoredSaved.self)
        ]
        #expect(Set(models.map { ObjectIdentifier($0) }) == Set(expected))
        #expect(FoodSafeMigrationPlan.schemas.count == 1)
        #expect(FoodSafeMigrationPlan.schemas.first.map { ObjectIdentifier($0) } == ObjectIdentifier(FoodSafeSchemaV1.self))
        #expect(FoodSafeMigrationPlan.stages.isEmpty)
    }
}
