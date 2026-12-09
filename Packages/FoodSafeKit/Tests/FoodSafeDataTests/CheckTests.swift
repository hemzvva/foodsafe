import Foundation
import SwiftData
import Testing
@testable import FoodSafeCore
@testable import FoodSafeData

@Suite("T-11 the check of DATA-MODEL §7")
@MainActor
struct CheckTests {
    private func brokenRow(id: Int, name: String = "Broken") -> StoredRow {
        StoredRow(
            id: CountingIds.uuid(id), ingredientId: nil, name: name, quantityHundredths: 0,
            startingHundredths: 0, unitRaw: "g", zoneRaw: "fridge", expiryDay: 20561,
            addedAt: 1, isEstimate: false, notes: ""
        )
    }

    private func goodRow(id: Int, name: String) -> StoredRow {
        StoredRow(
            id: CountingIds.uuid(id), ingredientId: nil, name: name, quantityHundredths: 100,
            startingHundredths: 100, unitRaw: "g", zoneRaw: "fridge", expiryDay: 20561,
            addedAt: 1, isEstimate: false, notes: ""
        )
    }

    @Test("§10.11 a broken row and a shared id leave stock() out, reported once; the records stay")
    func rowWord() throws {
        let recorder = EventRecorder()
        let store = try openTestStore(content: testContent(), recorder: recorder, ids: CountingIds())
        store.context.insert(brokenRow(id: 901))
        store.context.insert(goodRow(id: 902, name: "Twin A"))
        store.context.insert(goodRow(id: 902, name: "Twin B"))
        store.context.insert(goodRow(id: 903, name: "Kept"))
        try backdoorSave(store)

        store.performCheck()
        store.performCheck()
        #expect(recorder.count(.stateInvalid, "row") == 1)
        #expect(mustStock(store).map(\.row.name) == ["Kept"])
        #expect(store.rowCount() == 4)
    }

    @Test("§10.11 a broken session deletes every session and timer and leaves the stock")
    func sessionWord() throws {
        let recorder = EventRecorder()
        let store = try openTestStore(content: testContent(), recorder: recorder, ids: CountingIds())
        let expiry = try day("2027-01-01")
        _ = try store.add(testDraft(name: "Stock", quantity: 1, expiry: expiry), at: 1)
        store.context.insert(
            StoredSession(recipeId: "tomato-pasta", servings: 99, currentStep: 1, swapsText: "", startedAt: 1, touchedAt: 1)
        )
        store.context.insert(
            StoredTimer(stepPosition: 1, startedAt: 1, duration: 60, endsAt: 61, alarmId: nil)
        )
        try backdoorSave(store)

        store.performCheck()
        #expect(recorder.count(.stateInvalid, "session") == 1)
        #expect(mustSession(store) == nil)
        #expect(storedTimers(store).isEmpty)
        #expect(mustStock(store).count == 1)
    }

    @Test("§10.11 a broken timer is deleted; the session stays")
    func timerWord() throws {
        let recorder = EventRecorder()
        let store = try openTestStore(content: testContent(), recorder: recorder, ids: CountingIds())
        try store.startSession(recipeId: "tomato-pasta", servings: 1, swaps: [:], now: 100)
        store.context.insert(
            StoredTimer(stepPosition: 2, startedAt: 100, duration: 0, endsAt: 100, alarmId: nil)
        )
        try backdoorSave(store)

        store.performCheck()
        #expect(recorder.count(.stateInvalid, "timer") == 1)
        #expect(mustSession(store) != nil)
        #expect(storedTimers(store).isEmpty)
    }

    @Test("§10.11 more than one settings record keeps the highest revision; a broken one is replaced keeping its flags")
    func settingsWord() throws {
        let recorder = EventRecorder()
        let store = try openTestStore(content: testContent(), recorder: recorder, ids: CountingIds())
        try store.setReminder(enabled: true, minute: 700)
        store.context.insert(
            StoredSettings(
                reminderEnabled: false, reminderMinute: 500, welcomeDone: true, starterDone: true, revision: 99
            )
        )
        try backdoorSave(store)

        store.performCheck()
        #expect(recorder.count(.stateInvalid, "settings") == 1)
        #expect(mustSettings(store).reminderMinute == 500)
        #expect(mustSettings(store).welcomeDone == true)

        let recorder2 = EventRecorder()
        let store2 = try openTestStore(content: testContent(), recorder: recorder2, ids: CountingIds())
        try store2.setWelcomeDone()
        let records = try store2.context.fetch(FetchDescriptor<StoredSettings>())
        records.first?.reminderMinute = 2000
        try backdoorSave(store2)
        store2.performCheck()
        #expect(recorder2.count(.stateInvalid, "settings") == 1)
        #expect(mustSettings(store2).reminderMinute == 1080)
        #expect(mustSettings(store2).welcomeDone == true)
    }

    @Test("§10.11 a broken saved record and a duplicate recipe are deleted")
    func savedWord() throws {
        let recorder = EventRecorder()
        let store = try openTestStore(content: testContent(), recorder: recorder, ids: CountingIds())
        store.context.insert(StoredSaved(recipeId: "Bad ID", savedAt: 1))
        store.context.insert(StoredSaved(recipeId: "tomato-pasta", savedAt: 2))
        store.context.insert(StoredSaved(recipeId: "tomato-pasta", savedAt: 3))
        try backdoorSave(store)

        store.performCheck()
        #expect(recorder.count(.stateInvalid, "saved") == 1)
        #expect(mustSaved(store) == ["tomato-pasta"])
        #expect(storedSaved(store).count == 1)
    }

    @Test("§10.11 a healthy store reports none")
    func healthyStore() throws {
        let recorder = EventRecorder()
        let store = try openTestStore(content: testContent(), recorder: recorder, ids: CountingIds())
        let expiry = try day("2027-01-01")
        _ = try store.add(testDraft(ingredientId: "tomato", name: "x", quantity: 1, expiry: expiry), at: 1)
        try store.startSession(recipeId: "tomato-pasta", servings: 1, swaps: [:], now: 10)
        let before = recorder.lines.count
        store.performCheck()
        #expect(recorder.lines.count == before)
    }
}
