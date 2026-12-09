import Foundation
import SwiftData
import Testing
@testable import FoodSafeCore
@testable import FoodSafeData

@Suite("T-11 cook, tally, sessions and timers")
@MainActor
struct CookOperationTests {
    @Test("§10.6 a confirmed cook deletes, shrinks, writes outcomes, ends the session and reports used=")
    func applyCook() throws {
        let recorder = EventRecorder()
        let store = try openTestStore(content: testContent(), recorder: recorder, ids: CountingIds())
        let expiry = try day("2026-05-01")
        let today = try day("2026-04-18")

        let a = try store.add(testDraft(name: "A", quantity: 500, expiry: expiry), at: 1)
        let b = try store.add(testDraft(name: "B", quantity: 300, expiry: expiry), at: 2)
        let c = try store.add(testDraft(name: "C", quantity: 10, expiry: expiry), at: 3)
        store.context.insert(
            StoredRow(
                id: CountingIds.uuid(777), ingredientId: nil, name: "Broken", quantityHundredths: 0,
                startingHundredths: 0, unitRaw: "g", zoneRaw: "fridge", expiryDay: expiry.dayNumber,
                addedAt: 4, isEstimate: false, notes: ""
            )
        )
        try backdoorSave(store)

        try store.startSession(recipeId: "tomato-pasta", servings: 2, swaps: [:], now: 1000)
        _ = try store.startTimer(step: 1, seconds: 480, now: 1000)

        let before = mustStock(store).map(\.row)
        #expect(before.count == 3)
        var resultRows: [Row] = []
        for row in before where row.id == a.id {
            resultRows.append(
                Row(
                    id: row.id, ingredientId: row.ingredientId, name: row.name, quantity: 200,
                    startingQuantity: row.startingQuantity, unit: row.unit, zone: row.zone,
                    expiry: row.expiry, addedAt: row.addedAt, isEstimate: row.isEstimate
                )
            )
        }
        resultRows.append(try #require(before.first(where: { $0.id == c.id })))
        let removedB = try #require(before.first(where: { $0.id == b.id }))
        let events = [
            OutcomeEvent(
                outcome: .used, source: .cook, ingredientId: removedB.ingredientId, name: removedB.name,
                quantity: removedB.quantity, unit: removedB.unit, zone: removedB.zone,
                daysLeftAtEvent: Expiry.daysLeft(expiry: removedB.expiry, today: today)
            )
        ]
        try store.applyCook(
            CookResult(rows: resultRows, events: events), from: before, at: 9000, today: today
        )

        let after = mustStock(store)
        #expect(after.count == 2)
        #expect(after.first(where: { $0.id == a.id })?.row.quantity == 200)
        #expect(after.first(where: { $0.id == c.id })?.row.quantity == 10)

        let outcomes = storedOutcomes(store)
        #expect(outcomes.count == 1)
        #expect(outcomes.first?.name == "B")
        #expect(outcomes.first?.sourceRaw == "cook")
        #expect(outcomes.first?.instant == 9000)
        #expect(outcomes.first?.dayNumber == today.dayNumber)

        // The broken row the cook never saw is untouched.
        #expect(storedRows(store).contains(where: { $0.id == CountingIds.uuid(777) && $0.quantityHundredths == 0 }))
        #expect(mustSession(store) == nil)
        #expect(storedTimers(store).isEmpty)
        #expect(recorder.contains(.cookFinish, "used=2"))
    }

    @Test("§10.7 the tally returns only the month asked, boundaries included")
    func tally() throws {
        let recorder = EventRecorder()
        let store = try openTestStore(content: testContent(), recorder: recorder, ids: CountingIds())

        func outcome(id: Int, day iso: String, quantity: Int = 100) throws {
            store.context.insert(
                StoredOutcome(
                    id: CountingIds.uuid(id), outcomeRaw: "used", sourceRaw: "manual", ingredientId: nil,
                    name: "X", quantityHundredths: quantity, unitRaw: "g", zoneRaw: "fridge",
                    daysLeftAtEvent: 1, instant: 1000, dayNumber: try day(iso).dayNumber
                )
            )
        }
        try outcome(id: 1, day: "2026-01-01")
        try outcome(id: 2, day: "2026-01-31")
        try outcome(id: 3, day: "2026-02-01")
        try outcome(id: 4, day: "2025-12-31")
        try outcome(id: 5, day: "2026-01-15", quantity: 0)
        try backdoorSave(store)

        let january = try store.outcomes(inMonthOf: try day("2026-01-20"))
        #expect(january.count == 2)
        #expect(january.allSatisfy { $0.day.year == 2026 && $0.day.month == 1 })
        #expect(recorder.count(.stateInvalid, "event") == 1)

        let range = KitchenStore.monthDayRange(for: try day("2026-01-20"))
        let januaryFirst = try day("2026-01-01").dayNumber
        let januaryLast = try day("2026-01-31").dayNumber
        #expect(range?.lowerBound == januaryFirst)
        #expect(range?.upperBound == januaryLast)
        let december = KitchenStore.monthDayRange(for: try day("2026-12-10"))
        let decemberLast = try day("2026-12-31").dayNumber
        #expect(december?.upperBound == decemberLast)
    }

    @Test("§10.8 sessions and timers follow §6, including replacing a timer and the six-hour rule")
    func sessionsAndTimers() throws {
        let recorder = EventRecorder()
        let store = try openTestStore(content: testContent(), recorder: recorder, ids: CountingIds())

        try store.startSession(
            recipeId: "tomato-pasta", servings: 2, swaps: ["lemon": "vinegar"], now: 100.5
        )
        #expect(throws: WriteError.sessionExists) {
            try store.startSession(recipeId: "tomato-pasta", servings: 1, swaps: [:], now: 101)
        }
        #expect(mustSession(store)?.currentStep == 1)
        #expect(mustSession(store)?.swaps == ["lemon": "vinegar"])
        #expect(mustSession(store)?.startedAt == 100.5)

        try store.setStep(3, now: 200)
        #expect(mustSession(store)?.currentStep == 3)
        #expect(throws: WriteError.invalid("step")) { try store.setStep(4, now: 201) }
        #expect(throws: WriteError.invalid("step")) { try store.setStep(0, now: 201) }

        let started = try store.startTimer(step: 2, seconds: 480, now: 1000)
        #expect(started.times == TimerTimes(startedAt: 1000, duration: 480, endsAt: 1480))
        #expect(mustSession(store)?.touchedAt == 1000)
        #expect(recorder.contains(.timerStart, "2"))

        let restarted = try store.startTimer(step: 2, seconds: 60, now: 1010)
        #expect(restarted.times.endsAt == 1070)
        #expect(mustSession(store)?.timers.count == 1)

        let extended = try store.extendTimer(step: 2, now: 1020)
        #expect(extended.times.duration == 120)
        #expect(extended.times.endsAt == 1130)
        #expect(recorder.contains(.timerExtend, "2"))

        try store.setAlarmId(step: 2, CountingIds.uuid(50))
        #expect(mustSession(store)?.timers.first?.alarmId == CountingIds.uuid(50))
        try store.setAlarmId(step: 2, nil)
        #expect(mustSession(store)?.timers.first?.alarmId == nil)

        #expect(throws: WriteError.invalid("seconds")) { _ = try store.startTimer(step: 1, seconds: 0, now: 1030) }
        #expect(throws: WriteError.notFound) { _ = try store.extendTimer(step: 3, now: 1030) }

        try store.removeTimer(step: 2, now: 1040)
        #expect(mustSession(store)?.timers.isEmpty == true)
        try store.removeTimer(step: 2, now: 1041)

        // Exactly six hours idle keeps the session; one second more drops it.
        try store.touch(now: 2000)
        #expect(mustDiscard(store, now: 2000 + 21600) == false)
        #expect(mustSession(store) != nil)
        #expect(mustDiscard(store, now: 2000 + 21601) == true)
        #expect(mustSession(store) == nil)
        #expect(recorder.contains(.cookDiscard, ""))

        // A running timer keeps the session past the idle limit.
        try store.startSession(recipeId: "tomato-pasta", servings: 1, swaps: [:], now: 3000)
        _ = try store.startTimer(step: 1, seconds: 72000, now: 3000)
        #expect(mustDiscard(store, now: 3000 + 21601) == false)
        try store.endSession()
        #expect(mustSession(store) == nil)
        #expect(storedTimers(store).isEmpty)
        try store.endSession()
    }
}
