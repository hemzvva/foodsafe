import Foundation
import SwiftData
import Testing
@testable import FoodSafeCore
@testable import FoodSafeData

@Suite("T-11 failures and counting")
@MainActor
struct FailureTests {
    @Test("§10.12 a throwing commit leaves the store as it was, reports store.save.fail and throws saveFailed")
    func commitFailure() throws {
        let recorder = EventRecorder()
        let gate = CommitGate()
        let store = try openTestStore(
            content: testContent(), recorder: recorder, ids: CountingIds(), gate: gate
        )
        let expiry = try day("2027-01-01")
        let kept = try store.add(testDraft(name: "Kept", quantity: 1, expiry: expiry), at: 1)

        gate.fail = true
        #expect(throws: WriteError.saveFailed) {
            _ = try store.add(testDraft(name: "Lost", quantity: 1, expiry: expiry), at: 2)
        }
        #expect(recorder.contains(.storeSaveFail, "add:testdom:42"))
        gate.fail = false

        #expect(mustStock(store).map(\.id) == [kept.id])
        #expect(store.rowCount() == 1)
    }

    @Test("§10.12 a throwing makeContainer reports store.open.fail and throws cannotOpen")
    func openFailure() throws {
        let recorder = EventRecorder()
        #expect(throws: StoreError.cannotOpen(domain: "testdom", code: 42)) {
            _ = try KitchenStore.open(
                content: testContent(),
                sink: { code, detail in
                    MainActor.assumeIsolated { recorder.record(code, detail) }
                },
                makeContainer: { throw NSError(domain: "testdom", code: 42) }
            )
        }
        #expect(recorder.contains(.storeOpenFail, "testdom:42"))
    }

    @Test("§10.13 rowCount counts valid and invalid rows, and is nil when the count fails")
    func counting() throws {
        let recorder = EventRecorder()
        let countGate = CountGate()
        let store = try openTestStore(
            content: testContent(), recorder: recorder, ids: CountingIds(), countGate: countGate
        )
        let expiry = try day("2027-01-01")
        _ = try store.add(testDraft(name: "One", quantity: 1, expiry: expiry), at: 1)
        _ = try store.add(testDraft(name: "Two", quantity: 1, expiry: expiry), at: 2)
        store.context.insert(
            StoredRow(
                id: CountingIds.uuid(888), ingredientId: nil, name: "Broken", quantityHundredths: 0,
                startingHundredths: 0, unitRaw: "g", zoneRaw: "fridge", expiryDay: expiry.dayNumber,
                addedAt: 3, isEstimate: false, notes: ""
            )
        )
        try backdoorSave(store)
        #expect(store.rowCount() == 3)

        countGate.fail = true
        #expect(store.rowCount() == nil)
    }
}
