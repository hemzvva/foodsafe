import SwiftData
import FoodSafeCore

@MainActor
extension KitchenStore {
    /// Cleans the draft, checks quantity and ingredient, checks I-14, and stores the row with its starting quantity and instant.
    public func add(_ draft: RowDraft, at: Int) throws(WriteError) -> StockRecord {
        let cleaned = try validated(draft, for: nil)
        if try storedRowCountOrFail(word: "add") >= StoreLimits.maxRows {
            throw .full
        }
        let stored = StoredRow(
            id: makeId(),
            ingredientId: draft.ingredientId,
            name: cleaned.snapshotName,
            quantityHundredths: cleaned.hundredths,
            startingHundredths: cleaned.hundredths,
            unitRaw: draft.unit.rawValue,
            zoneRaw: draft.zone.rawValue,
            expiryDay: draft.expiry.dayNumber,
            addedAt: at,
            isEstimate: draft.isEstimate,
            notes: cleaned.notes
        )
        context.insert(stored)
        try commitOrFail(word: "add")
        return rowRecord(stored)
    }

    /// Replaces quantity, unit, zone, expiry, notes and the estimate flag; a higher quantity raises the starting quantity; id, ingredient and instant never change.
    public func update(id: String, _ draft: RowDraft) throws(WriteError) -> StockRecord {
        let rows = try fetchAllForWrite(StoredRow.self, word: "update")
        guard let stored = rows.first(where: { $0.id == id }) else {
            throw .notFound
        }
        let cleaned = try validated(draft, for: stored)
        stored.name = cleaned.snapshotName
        stored.quantityHundredths = cleaned.hundredths
        if cleaned.hundredths > stored.startingHundredths {
            stored.startingHundredths = cleaned.hundredths
        }
        stored.unitRaw = draft.unit.rawValue
        stored.zoneRaw = draft.zone.rawValue
        stored.expiryDay = draft.expiry.dayNumber
        stored.isEstimate = draft.isEstimate
        stored.notes = cleaned.notes
        try commitOrFail(word: "update")
        return rowRecord(stored)
    }

    /// Deletes the row; `usedUp` and `thrownAway` write one outcome in the same save, `delete` writes none.
    public func remove(id: String, kind: RemovalKind, at: Int, today: CalendarDay) throws(WriteError) -> Removal {
        let rows = try fetchAllForWrite(StoredRow.self, word: "remove")
        guard let stored = rows.first(where: { $0.id == id }) else {
            throw .notFound
        }
        let record = rowRecord(stored)
        var outcomeId: String?
        if kind != .delete {
            let newId = makeId()
            outcomeId = newId
            context.insert(
                StoredOutcome(
                    id: newId,
                    outcomeRaw: kind == .usedUp ? Outcome.used.rawValue : Outcome.thrownAway.rawValue,
                    sourceRaw: OutcomeSource.manual.rawValue,
                    ingredientId: stored.ingredientId,
                    name: FieldText.clean(record.row.name, max: StoreLimits.maxNameScalars),
                    quantityHundredths: stored.quantityHundredths,
                    unitRaw: stored.unitRaw,
                    zoneRaw: stored.zoneRaw,
                    daysLeftAtEvent: Expiry.daysLeft(expiry: CalendarDay(dayNumber: stored.expiryDay), today: today),
                    instant: at,
                    dayNumber: today.dayNumber
                )
            )
        }
        context.delete(stored)
        try commitOrFail(word: "remove")
        return Removal(record: record, outcomeId: outcomeId)
    }

    /// Undo of `remove`: puts the row back with the same id and every field and deletes its outcome, in one save.
    public func restore(_ removal: Removal) throws(WriteError) {
        if try storedRowCountOrFail(word: "restore") >= StoreLimits.maxRows {
            throw .full
        }
        let rows = try fetchAllForWrite(StoredRow.self, word: "restore")
        guard !rows.contains(where: { $0.id == removal.record.id }) else {
            throw .invalid("row")
        }
        let row = removal.record.row
        context.insert(
            StoredRow(
                id: row.id,
                ingredientId: row.ingredientId,
                name: row.name,
                quantityHundredths: hundredths(of: row.quantity) ?? 0,
                startingHundredths: hundredths(of: row.startingQuantity) ?? 0,
                unitRaw: row.unit.rawValue,
                zoneRaw: row.zone.rawValue,
                expiryDay: row.expiry.dayNumber,
                addedAt: row.addedAt,
                isEstimate: row.isEstimate,
                notes: removal.record.notes
            )
        )
        if let outcomeId = removal.outcomeId {
            let outcomes = try fetchAllForWrite(StoredOutcome.self, word: "restore")
            for outcome in outcomes where outcome.id == outcomeId {
                context.delete(outcome)
            }
        }
        try commitOrFail(word: "restore")
    }

    /// The cleaned and checked parts of a draft; for an update the stored row decides the name, for an add the draft does.
    func validated(_ draft: RowDraft, for stored: StoredRow?) throws(WriteError) -> (hundredths: Int, snapshotName: String, notes: String) {
        guard let hundredths = hundredths(of: draft.quantity),
            (1...StoreLimits.maxQuantityHundredths).contains(hundredths)
        else {
            throw .invalid("quantity")
        }
        if let ingredientId = draft.ingredientId, stored == nil, content.ingredient(ingredientId) == nil {
            throw .invalid("ingredient")
        }
        let notes = FieldText.clean(draft.notes, max: StoreLimits.maxNoteScalars)
        let snapshotName: String
        if let stored {
            if let ingredientId = stored.ingredientId, let ingredient = content.ingredient(ingredientId) {
                snapshotName = ingredient.name
            } else {
                snapshotName = FieldText.clean(draft.name, max: StoreLimits.maxNameScalars)
                guard !snapshotName.isEmpty else {
                    throw .invalid("name")
                }
            }
        } else if let ingredientId = draft.ingredientId, let ingredient = content.ingredient(ingredientId) {
            snapshotName = ingredient.name
        } else {
            snapshotName = FieldText.clean(draft.name, max: StoreLimits.maxNameScalars)
            guard !snapshotName.isEmpty else {
                throw .invalid("name")
            }
        }
        return (hundredths, snapshotName, notes)
    }
}
