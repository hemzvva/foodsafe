import Foundation
import SwiftData
import FoodSafeCore

// MARK: - A confirmed cook (§6) and the starter list

extension KitchenStore {
    /// B-16: stores a confirmed cook in one save, then drops the session and its timers.
    @discardableResult
    public func applyCook(_ result: CookResult, from before: [Row], at: Int, today: CalendarDay) throws -> Int {
        let records = (try? context.fetch(FetchDescriptor<StoredRow>())) ?? []
        var byId = [String: StoredRow]()
        for record in records where byId[record.id] == nil {
            byId[record.id] = record
        }
        let afterById = Dictionary(result.rows.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var touched = 0

        for row in before {
            guard let record = byId[row.id] else { continue }
            guard let now = afterById[row.id] else {
                context.delete(record)
                touched += 1
                continue
            }
            guard let hundredths = DecimalSupport.scaledInt(now.quantity, scale: 2) else { continue }
            if hundredths != record.quantityHundredths {
                record.quantityHundredths = max(hundredths, 0)
                touched += 1
            }
        }

        for event in result.events {
            guard let hundredths = DecimalSupport.scaledInt(event.quantity, scale: 2), hundredths >= 1 else { continue }
            context.insert(
                StoredOutcome(
                    id: makeId(),
                    outcomeRaw: event.outcome.rawValue,
                    sourceRaw: event.source.rawValue,
                    ingredientId: event.ingredientId,
                    name: event.name,
                    quantityHundredths: hundredths,
                    unitRaw: event.unit.rawValue,
                    zoneRaw: event.zone.rawValue,
                    daysLeftAtEvent: event.daysLeftAtEvent,
                    instant: at,
                    dayNumber: today.dayNumber
                )
            )
        }

        for session in (try? context.fetch(FetchDescriptor<StoredSession>())) ?? [] { context.delete(session) }
        for timer in (try? context.fetch(FetchDescriptor<StoredTimer>())) ?? [] { context.delete(timer) }

        try commit("cook")
        sink(.cookFinish, "used=\(touched)")
        return touched
    }

    /// B-20: adds every row of the starter list in one save, or none of them when the store would pass its limit.
    public func applyStarter(_ ingredients: [Ingredient], today: CalendarDay, at: Int) throws {
        let existing = (try? context.fetchCount(FetchDescriptor<StoredRow>())) ?? 0
        guard existing + ingredients.count <= StoreLimits.maxRows else {
            report(.row)
            throw WriteError.full
        }
        for ingredient in ingredients {
            let draft = RowDraft.catalogDefaults(ingredient, today: today, id: "", addedAt: at)
            guard let hundredths = DecimalSupport.scaledInt(draft.quantity, scale: 2), hundredths >= 1 else {
                throw WriteError.invalid("quantity")
            }
            context.insert(
                StoredRow(
                    id: makeId(),
                    ingredientId: ingredient.id,
                    name: ingredient.name,
                    quantityHundredths: hundredths,
                    startingHundredths: hundredths,
                    unitRaw: draft.unit.rawValue,
                    zoneRaw: draft.zone.rawValue,
                    expiryDay: draft.expiry.dayNumber,
                    addedAt: at,
                    isEstimate: draft.isEstimate,
                    notes: ""
                )
            )
        }
        markStarterDone()
        try commit("starter")
        if !ingredients.isEmpty {
            sink(.starterApply, "n=\(ingredients.count)")
        }
    }
}
