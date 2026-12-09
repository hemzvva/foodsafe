import Foundation
import SwiftData
import FoodSafeCore

@MainActor
extension KitchenStore {
    /// Stores a confirmed cook (B-16): rows of `before` are deleted or shrunk as `result` says, every other record is untouched, the events become outcomes and the session and its timers are deleted, all in one save.
    public func applyCook(_ result: CookResult, from before: [Row], at: Int, today: CalendarDay) throws(WriteError) {
        let rows = try fetchAllForWrite(StoredRow.self, word: "cook")
        var byId: [String: StoredRow] = [:]
        for row in rows where byId[row.id] == nil {
            byId[row.id] = row
        }
        var resultById: [String: Row] = [:]
        for row in result.rows where resultById[row.id] == nil {
            resultById[row.id] = row
        }

        var reducedOrRemoved = 0
        for beforeRow in before {
            guard let stored = byId[beforeRow.id] else {
                continue
            }
            if let after = resultById[beforeRow.id] {
                let newHundredths = hundredths(of: after.quantity) ?? stored.quantityHundredths
                if newHundredths != stored.quantityHundredths {
                    stored.quantityHundredths = newHundredths
                    reducedOrRemoved += 1
                }
            } else {
                context.delete(stored)
                reducedOrRemoved += 1
            }
        }

        for event in result.events {
            context.insert(
                StoredOutcome(
                    id: makeId(),
                    outcomeRaw: event.outcome.rawValue,
                    sourceRaw: event.source.rawValue,
                    ingredientId: event.ingredientId,
                    name: FieldText.clean(event.name, max: StoreLimits.maxNameScalars),
                    quantityHundredths: hundredths(of: event.quantity) ?? 0,
                    unitRaw: event.unit.rawValue,
                    zoneRaw: event.zone.rawValue,
                    daysLeftAtEvent: event.daysLeftAtEvent,
                    instant: at,
                    dayNumber: today.dayNumber
                )
            )
        }

        for session in try fetchAllForWrite(StoredSession.self, word: "cook") {
            context.delete(session)
        }
        for timer in try fetchAllForWrite(StoredTimer.self, word: "cook") {
            context.delete(timer)
        }

        try commitOrFail(word: "cook")
        sink(.cookFinish, "used=\(reducedOrRemoved)")
    }

    /// Builds each starter row and adds them all or none, and sets `starterDone`; an empty list only sets `starterDone`.
    public func applyStarter(_ ingredients: [Ingredient], today: CalendarDay, at: Int) throws(WriteError) {
        let storedCount = try storedRowCountOrFail(word: "starter")
        guard storedCount + ingredients.count <= StoreLimits.maxRows else {
            throw .full
        }
        for ingredient in ingredients {
            let row = StarterList.row(for: ingredient, today: today, id: makeId(), addedAt: at)
            let hundredths = hundredths(of: row.quantity) ?? 0
            context.insert(
                StoredRow(
                    id: row.id,
                    ingredientId: row.ingredientId,
                    name: row.name,
                    quantityHundredths: hundredths,
                    startingHundredths: hundredths,
                    unitRaw: row.unit.rawValue,
                    zoneRaw: row.zone.rawValue,
                    expiryDay: row.expiry.dayNumber,
                    addedAt: row.addedAt,
                    isEstimate: row.isEstimate,
                    notes: ""
                )
            )
        }
        let settings = try settingsObject(word: "starter")
        settings.starterDone = true
        settings.revision += 1
        try commitOrFail(word: "starter")
        if !ingredients.isEmpty {
            sink(.starterApply, "n=\(ingredients.count)")
        }
    }

    /// The outcomes of the month of `day`, found by a predicate on the day range so older history is never loaded; one that fails I-15 is left out.
    public func outcomes(inMonthOf day: CalendarDay) throws(StoreError) -> [TallyEvent] {
        guard let range = Self.monthDayRange(for: day) else {
            return []
        }
        let descriptor = FetchDescriptor<StoredOutcome>(
            predicate: #Predicate { $0.dayNumber >= range.lowerBound && $0.dayNumber <= range.upperBound }
        )
        let fetched: [StoredOutcome]
        do {
            fetched = try context.fetch(descriptor)
        } catch {
            let nsError = error as NSError
            sink(.storeOpenFail, "\(nsError.domain):\(nsError.code)")
            throw .cannotOpen(domain: nsError.domain, code: nsError.code)
        }
        let duplicates = duplicatedIds(fetched.map(\.id))
        var events: [TallyEvent] = []
        var leftOut = false
        for outcome in fetched {
            if isValidOutcome(outcome), !duplicates.contains(outcome.id),
                let kind = Outcome(rawValue: outcome.outcomeRaw)
            {
                events.append(
                    TallyEvent(
                        outcome: kind,
                        daysLeftAtEvent: outcome.daysLeftAtEvent,
                        day: CalendarDay(dayNumber: outcome.dayNumber)
                    )
                )
            } else {
                leftOut = true
            }
        }
        if leftOut {
            reportInvalid("event")
        }
        return events
    }

    /// The day numbers from the first to the last day of the month of `day`.
    static func monthDayRange(for day: CalendarDay) -> ClosedRange<Int>? {
        guard let first = CalendarDay(year: day.year, month: day.month, day: 1) else {
            return nil
        }
        let nextMonthFirst: CalendarDay
        if day.month == 12 {
            guard let next = CalendarDay(year: day.year + 1, month: 1, day: 1) else {
                return first.dayNumber...CalendarDay.last.dayNumber
            }
            nextMonthFirst = next
        } else {
            guard let next = CalendarDay(year: day.year, month: day.month + 1, day: 1) else {
                return nil
            }
            nextMonthFirst = next
        }
        return first.dayNumber...(nextMonthFirst.dayNumber - 1)
    }
}
