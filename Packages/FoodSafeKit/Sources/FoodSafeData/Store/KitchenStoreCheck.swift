import Foundation
import SwiftData
import FoodSafeCore

typealias StoredRow = FoodSafeSchemaV1.StoredRow
typealias StoredOutcome = FoodSafeSchemaV1.StoredOutcome
typealias StoredSession = FoodSafeSchemaV1.StoredSession
typealias StoredTimer = FoodSafeSchemaV1.StoredTimer
typealias StoredSettings = FoodSafeSchemaV1.StoredSettings
typealias StoredSaved = FoodSafeSchemaV1.StoredSaved

@MainActor
extension KitchenStore {
    // MARK: - The check (DATA-MODEL §7)

    /// Reads every record but the outcomes, reports each failure once per launch and repairs what §7 repairs.
    func performCheck() {
        var firstWord: String?
        func note(_ word: String) {
            reportInvalid(word)
            if firstWord == nil {
                firstWord = word
            }
        }

        let rows: [StoredRow]
        let sessions: [StoredSession]
        let timers: [StoredTimer]
        let settingsRecords: [StoredSettings]
        let savedRecords: [StoredSaved]
        do {
            rows = try context.fetch(FetchDescriptor<StoredRow>())
            sessions = try context.fetch(FetchDescriptor<StoredSession>())
            timers = try context.fetch(FetchDescriptor<StoredTimer>())
            settingsRecords = try context.fetch(FetchDescriptor<StoredSettings>())
            savedRecords = try context.fetch(FetchDescriptor<StoredSaved>())
        } catch {
            let nsError = error as NSError
            sink(.storeOpenFail, "\(nsError.domain):\(nsError.code)")
            return
        }

        var changed = false

        let rowDuplicates = duplicatedIds(rows.map(\.id))
        if rows.contains(where: { !isValidRow($0) || rowDuplicates.contains($0.id) }) {
            note("row")
        }

        if sessions.count > 1 || (sessions.count == 1 && !isValidSession(sessions[0])) {
            note("session")
            for session in sessions {
                context.delete(session)
            }
            for timer in timers {
                context.delete(timer)
            }
            changed = true
        } else if let session = sessions.first {
            let stepCount = content.recipe(session.recipeId)?.steps.count ?? 0
            let repeatedSteps = repeatedPositions(timers)
            let broken = timers.filter { !isValidTimer($0, stepCount: stepCount) || repeatedSteps.contains($0.stepPosition) }
            if !broken.isEmpty {
                note("timer")
                for timer in broken {
                    context.delete(timer)
                }
                changed = true
            }
        } else if !timers.isEmpty {
            note("timer")
            for timer in timers {
                context.delete(timer)
            }
            changed = true
        }

        if settingsRecords.isEmpty {
            context.insert(defaultSettings())
            changed = true
        } else {
            var keeper = settingsRecords[0]
            for record in settingsRecords.dropFirst() where record.revision > keeper.revision {
                keeper = record
            }
            if settingsRecords.count > 1 {
                note("settings")
                for record in settingsRecords where record !== keeper {
                    context.delete(record)
                }
                changed = true
            }
            if !(0...1439).contains(keeper.reminderMinute) || keeper.revision < 0 {
                note("settings")
                keeper.reminderMinute = Policy.defaultReminderMinute
                keeper.revision = max(0, keeper.revision)
                changed = true
            }
        }

        var seenSaved = Set<String>()
        var brokenSaved: [StoredSaved] = []
        for record in savedRecords.sorted(by: { $0.savedAt < $1.savedAt }) {
            if !isIdShape(record.recipeId) || seenSaved.contains(record.recipeId) {
                brokenSaved.append(record)
            } else {
                seenSaved.insert(record.recipeId)
            }
        }
        if !brokenSaved.isEmpty {
            note("saved")
            for record in brokenSaved {
                context.delete(record)
            }
            changed = true
        }

        guard changed else {
            return
        }
        do {
            try context.save()
        } catch {
            context.rollback()
            let nsError = error as NSError
            sink(.storeSaveFail, "\(firstWord ?? "settings"):\(nsError.domain):\(nsError.code)")
        }
    }

    func defaultSettings() -> StoredSettings {
        StoredSettings(
            reminderEnabled: false,
            reminderMinute: Policy.defaultReminderMinute,
            welcomeDone: false,
            starterDone: false,
            revision: 0
        )
    }

    // MARK: - Invariants I-11 to I-18

    func isValidRow(_ row: StoredRow) -> Bool {
        isLowerUUID(row.id)
            && (row.ingredientId.map(isIdShape) ?? true)
            && !FieldText.clean(row.name, max: StoreLimits.maxNameScalars).isEmpty
            && row.name.unicodeScalars.count <= StoreLimits.maxNameScalars
            && !hasControlScalar(row.name)
            && row.notes.unicodeScalars.count <= StoreLimits.maxNoteScalars
            && !hasControlScalar(row.notes)
            && (1...StoreLimits.maxQuantityHundredths).contains(row.quantityHundredths)
            && row.quantityHundredths <= row.startingHundredths
            && row.startingHundredths <= StoreLimits.maxQuantityHundredths
            && MeasureUnit(rawValue: row.unitRaw) != nil
            && StorageZone(rawValue: row.zoneRaw) != nil
            && (CalendarDay.first.dayNumber...CalendarDay.last.dayNumber).contains(row.expiryDay)
            && (0...253_402_300_799).contains(row.addedAt)
    }

    func isValidOutcome(_ outcome: StoredOutcome) -> Bool {
        isLowerUUID(outcome.id)
            && Outcome(rawValue: outcome.outcomeRaw) != nil
            && OutcomeSource(rawValue: outcome.sourceRaw) != nil
            && (outcome.ingredientId.map(isIdShape) ?? true)
            && (1...StoreLimits.maxNameScalars).contains(outcome.name.unicodeScalars.count)
            && !hasControlScalar(outcome.name)
            && (1...StoreLimits.maxQuantityHundredths).contains(outcome.quantityHundredths)
            && MeasureUnit(rawValue: outcome.unitRaw) != nil
            && StorageZone(rawValue: outcome.zoneRaw) != nil
            && (-3_652_058...3_652_058).contains(outcome.daysLeftAtEvent)
            && (0...253_402_300_799).contains(outcome.instant)
            && (CalendarDay.first.dayNumber...CalendarDay.last.dayNumber).contains(outcome.dayNumber)
    }

    func isValidSession(_ session: StoredSession) -> Bool {
        guard let recipe = content.recipe(session.recipeId) else {
            return false
        }
        return (1...StoreLimits.maxServings).contains(session.servings)
            && (1...recipe.steps.count).contains(session.currentStep)
            && SwapsText.decode(session.swapsText) != nil
            && session.startedAt.isFinite
            && session.touchedAt.isFinite
    }

    func isValidTimer(_ timer: StoredTimer, stepCount: Int) -> Bool {
        (1...stepCount).contains(timer.stepPosition)
            && timer.startedAt.isFinite
            && timer.duration.isFinite
            && timer.endsAt.isFinite
            && timer.duration >= 1
            && timer.duration == timer.duration.rounded()
            && abs(timer.endsAt - (timer.startedAt + timer.duration)) <= StoreLimits.timerSumTolerance
            && (timer.alarmId.map(isLowerUUID) ?? true)
    }

    func isLowerUUID(_ text: String) -> Bool {
        let scalars = Array(text.unicodeScalars)
        guard scalars.count == 36 else {
            return false
        }
        for (index, scalar) in scalars.enumerated() {
            if [8, 13, 18, 23].contains(index) {
                guard scalar.value == 45 else {
                    return false
                }
            } else {
                let isDigit = (48...57).contains(scalar.value)
                let isHexLower = (97...102).contains(scalar.value)
                guard isDigit || isHexLower else {
                    return false
                }
            }
        }
        return true
    }

    /// The shape of I-01, as `ContentValidation` checks it for content ids.
    func isIdShape(_ text: String) -> Bool {
        let scalars = Array(text.unicodeScalars)
        guard (1...40).contains(scalars.count), (97...122).contains(scalars[0].value) else {
            return false
        }
        return scalars.dropFirst().allSatisfy { scalar in
            (97...122).contains(scalar.value) || (48...57).contains(scalar.value) || scalar.value == 45
        }
    }

    func hasControlScalar(_ text: String) -> Bool {
        text.unicodeScalars.contains { $0.value <= 0x1F || (0x7F...0x9F).contains($0.value) }
    }

    func repeatedPositions(_ timers: [StoredTimer]) -> Set<Int> {
        var seen = Set<Int>()
        var repeated = Set<Int>()
        for timer in timers where !seen.insert(timer.stepPosition).inserted {
            repeated.insert(timer.stepPosition)
        }
        return repeated
    }

    // MARK: - Stored row to value

    /// The name of DATA-MODEL §2: the catalog's current name when the ingredient is in the content, the stored snapshot otherwise.
    func resolvedName(_ row: StoredRow) -> String {
        guard let ingredientId = row.ingredientId, let ingredient = content.ingredient(ingredientId) else {
            return row.name
        }
        return ingredient.name
    }

    func rowRecord(_ row: StoredRow) -> StockRecord {
        StockRecord(
            row: Row(
                id: row.id,
                ingredientId: row.ingredientId,
                name: resolvedName(row),
                // Valid rows always convert; the fallbacks only keep a broken record readable.
                quantity: DecimalSupport.ratio(row.quantityHundredths, 100),
                startingQuantity: DecimalSupport.ratio(row.startingHundredths, 100),
                unit: MeasureUnit(rawValue: row.unitRaw) ?? .g,
                zone: StorageZone(rawValue: row.zoneRaw) ?? .pantry,
                expiry: CalendarDay(dayNumber: row.expiryDay),
                addedAt: row.addedAt,
                isEstimate: row.isEstimate
            ),
            notes: row.notes
        )
    }

    func hundredths(of quantity: Decimal) -> Int? {
        DecimalSupport.scaledInt(quantity, scale: 2)
    }
}
