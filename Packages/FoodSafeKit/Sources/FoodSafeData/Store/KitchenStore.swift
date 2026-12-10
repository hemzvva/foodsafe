import Foundation
import SwiftData
import FoodSafeCore

/// Every stored value and every operation of `01-PRODUCT/DATA-MODEL.md`, on the main actor.
@MainActor
public final class KitchenStore {
    let context: ModelContext
    let content: ContentBundle
    let sink: EventSink
    let makeId: IdMaker
    let commitBlock: (ModelContext) throws -> Void
    var container: ModelContainer?

    private var reportedWords = Set<String>()

    init(context: ModelContext, content: ContentBundle, sink: @escaping EventSink, makeId: @escaping IdMaker, commitBlock: @escaping (ModelContext) throws -> Void = { context in try context.save() }) {
        self.context = context
        self.content = content
        self.sink = sink
        self.makeId = makeId
        self.commitBlock = commitBlock
    }

    /// The default container: the schema of §3, the plan of §3 and a store on disk.
    public static func defaultContainer() throws -> ModelContainer {
        let schema = Schema(versionedSchema: FoodSafeSchemaV1.self)
        return try ModelContainer(for: schema, migrationPlan: FoodSafeMigrationPlan.self)
    }

    /// `DATA-MODEL.md` §6: opens the store, runs the check and makes the settings record when there is none.
    public static func open(
        content: ContentBundle,
        sink: @escaping EventSink,
        makeId: @escaping IdMaker = { UUID().uuidString.lowercased() },
        commit: @escaping (ModelContext) throws -> Void = { context in try context.save() },
        makeContainer: () throws -> ModelContainer = { try defaultContainer() }
    ) throws -> KitchenStore {
        let container: ModelContainer
        do {
            container = try makeContainer()
        } catch {
            let failure = StoreFailure(error)
            sink(.storeOpenFail, "\(failure.domain):\(failure.code)")
            throw StoreError.cannotOpen(domain: failure.domain, code: failure.code)
        }
        let context = container.mainContext
        context.autosaveEnabled = false
        let store = KitchenStore(context: context, content: content, sink: sink, makeId: makeId, commitBlock: commit)
        store.container = container
        store.runCheck()
        store.makeSettingsIfMissing()
        return store
    }

    // MARK: - Reading

    /// Every row that passes I-11 to I-13, with the catalog's current name where the ingredient is still in the content.
    public func stock() throws -> [StockRecord] {
        let records = try fetchRows()
        var seen = Set<String>()
        var duplicated = Set<String>()
        for record in records {
            if !seen.insert(record.id).inserted { duplicated.insert(record.id) }
        }
        var result = [StockRecord]()
        var invalid = false
        for record in records {
            guard !duplicated.contains(record.id), StoreValidation.rowIsValid(record) else {
                invalid = true
                continue
            }
            result.append(stockRecord(from: record))
        }
        if invalid { report(.row) }
        return result
    }

    /// The number of stored rows, valid or not, without loading them.
    public func rowCount() -> Int? {
        do {
            return try context.fetchCount(FetchDescriptor<StoredRow>())
        } catch {
            let failure = StoreFailure(error)
            sink(.storeOpenFail, "\(failure.domain):\(failure.code)")
            return nil
        }
    }

    public func stock(id: String) throws -> StockRecord? {
        guard let record = try fetchRow(id: id) else { return nil }
        guard StoreValidation.rowIsValid(record) else {
            report(.row)
            return nil
        }
        return stockRecord(from: record)
    }

    /// B-18: the outcomes of the month of `day`, found by a predicate on their day number.
    public func outcomes(inMonthOf day: CalendarDay) throws -> [Outcomes.TallyEvent] {
        let first = CalendarDay(year: day.year, month: day.month, day: 1) ?? CalendarDay.first
        let last = Self.lastDayOfMonth(day)
        let lower = first.dayNumber
        let upper = last.dayNumber
        let descriptor = FetchDescriptor<StoredOutcome>(
            predicate: #Predicate<StoredOutcome> { record in
                record.dayNumber >= lower && record.dayNumber <= upper
            }
        )
        let records: [StoredOutcome]
        do {
            records = try context.fetch(descriptor)
        } catch {
            throw storeFailure(error)
        }
        var result = [Outcomes.TallyEvent]()
        var invalid = false
        for record in records {
            guard StoreValidation.outcomeIsValid(record),
                  let outcome = Outcome(rawValue: record.outcomeRaw)
            else {
                invalid = true
                continue
            }
            result.append(
                Outcomes.TallyEvent(
                    outcome: outcome,
                    daysLeftAtEvent: record.daysLeftAtEvent,
                    day: CalendarDay(dayNumber: record.dayNumber)
                )
            )
        }
        if invalid { report(.event) }
        return result
    }

    public func saved() throws -> Set<String> {
        let records: [StoredSaved]
        do {
            records = try context.fetch(FetchDescriptor<StoredSaved>())
        } catch {
            throw storeFailure(error)
        }
        var seen = Set<String>()
        var duplicated = Set<String>()
        for record in records {
            if !seen.insert(record.recipeId).inserted { duplicated.insert(record.recipeId) }
        }
        var result = Set<String>()
        var invalid = false
        for record in records {
            guard StoreValidation.isContentId(record.recipeId), !duplicated.contains(record.recipeId) else {
                invalid = true
                continue
            }
            result.insert(record.recipeId)
        }
        if invalid { report(.saved) }
        return result
    }

    public func settings() throws -> SettingsRecord {
        do {
            return try settingsRecord()
        } catch {
            throw storeFailure(error)
        }
    }

    // MARK: - Writing

    public func add(_ draft: RowDraft, at: Int) throws -> StockRecord {
        let prepared = try prepare(draft, existing: nil)
        let count = (try? context.fetchCount(FetchDescriptor<StoredRow>())) ?? 0
        guard count < StoreLimits.maxRows else {
            report(.row)
            throw WriteError.full
        }
        let row = StoredRow(
            id: makeId(),
            ingredientId: prepared.ingredientId,
            name: prepared.name,
            quantityHundredths: prepared.hundredths,
            startingHundredths: prepared.hundredths,
            unitRaw: prepared.unit.rawValue,
            zoneRaw: prepared.zone.rawValue,
            expiryDay: prepared.expiry.dayNumber,
            addedAt: at,
            isEstimate: prepared.isEstimate,
            notes: prepared.notes
        )
        context.insert(row)
        try commit("add")
        return stockRecord(from: row)
    }

    public func update(id: String, _ draft: RowDraft) throws -> StockRecord {
        guard let record = try fetchRow(id: id) else { throw WriteError.notFound }
        let prepared = try prepare(draft, existing: record)
        record.quantityHundredths = prepared.hundredths
        if prepared.hundredths > record.startingHundredths {
            record.startingHundredths = prepared.hundredths
        }
        record.unitRaw = prepared.unit.rawValue
        record.zoneRaw = prepared.zone.rawValue
        record.expiryDay = prepared.expiry.dayNumber
        record.isEstimate = prepared.isEstimate
        record.notes = prepared.notes
        record.name = prepared.name
        try commit("update")
        return stockRecord(from: record)
    }

    /// B-18: takes a row out; `usedUp` and `thrownAway` write one outcome in the same save.
    public func remove(id: String, kind: RemovalKind, at: Int, today: CalendarDay) throws -> Removal {
        guard let record = try fetchRow(id: id) else { throw WriteError.notFound }
        let stockRecord = stockRecord(from: record)
        var outcomeId: String?
        if kind != .delete, let outcome = outcomeKind(kind) {
            let id = makeId()
            context.insert(
                StoredOutcome(
                    id: id,
                    outcomeRaw: outcome.rawValue,
                    sourceRaw: OutcomeSource.manual.rawValue,
                    ingredientId: record.ingredientId,
                    name: record.name,
                    quantityHundredths: record.quantityHundredths,
                    unitRaw: record.unitRaw,
                    zoneRaw: record.zoneRaw,
                    daysLeftAtEvent: Expiry.daysLeft(expiry: CalendarDay(dayNumber: record.expiryDay), today: today),
                    instant: at,
                    dayNumber: today.dayNumber
                )
            )
            outcomeId = id
        }
        context.delete(record)
        try commit("remove")
        return Removal(record: stockRecord, outcomeId: outcomeId)
    }

    /// The Undo of `remove`: the row comes back with its id and the outcome goes.
    public func restore(_ removal: Removal) throws {
        let count = (try? context.fetchCount(FetchDescriptor<StoredRow>())) ?? 0
        guard count < StoreLimits.maxRows else { throw WriteError.full }
        if let existing = try fetchRow(id: removal.record.id), existing.quantityHundredths >= 0 {
            throw WriteError.invalid("row")
        }
        let row = removal.record.row
        guard let hundredths = DecimalSupport.scaledInt(row.quantity, scale: 2),
              let starting = DecimalSupport.scaledInt(row.startingQuantity, scale: 2),
              hundredths >= 1, starting >= hundredths
        else { throw WriteError.invalid("quantity") }
        context.insert(
            StoredRow(
                id: row.id,
                ingredientId: row.ingredientId,
                name: row.name,
                quantityHundredths: hundredths,
                startingHundredths: starting,
                unitRaw: row.unit.rawValue,
                zoneRaw: row.zone.rawValue,
                expiryDay: row.expiry.dayNumber,
                addedAt: row.addedAt,
                isEstimate: row.isEstimate,
                notes: removal.record.notes
            )
        )
        if let outcomeId = removal.outcomeId, let outcome = try fetchOutcome(id: outcomeId) {
            context.delete(outcome)
        }
        try commit("restore")
    }

    // MARK: - Commit and reporting

    /// One operation's ending: commit, or roll back and report `store.save.fail`.
    func commit(_ word: String) throws {
        do {
            try commitBlock(context)
        } catch {
            context.rollback()
            let failure = StoreFailure(error)
            sink(.storeSaveFail, "\(word):\(failure.domain):\(failure.code)")
            throw WriteError.saveFailed
        }
    }

    func report(_ word: CheckWord) {
        guard reportedWords.insert(word.rawValue).inserted else { return }
        sink(.stateInvalid, word.rawValue)
    }

    func storeFailure(_ error: Error) -> StoreError {
        let failure = StoreFailure(error)
        sink(.storeOpenFail, "\(failure.domain):\(failure.code)")
        return .cannotOpen(domain: failure.domain, code: failure.code)
    }

    // MARK: - Helpers

    /// The event a removal writes, or nil for `delete`.
    func outcomeKind(_ kind: RemovalKind) -> Outcome? {
        switch kind {
        case .usedUp: .used
        case .thrownAway: .thrownAway
        case .delete: nil
        }
    }

    struct PreparedDraft {
        let ingredientId: String?
        let name: String
        let hundredths: Int
        let unit: MeasureUnit
        let zone: StorageZone
        let expiry: CalendarDay
        let isEstimate: Bool
        let notes: String
    }

    /// Cleans a draft and checks it (§6, `add` and `update`).
    func prepare(_ draft: RowDraft, existing: StoredRow?) throws -> PreparedDraft {
        let quantityText: String
        let hundredths: Int
        let rounded = DecimalSupport.roundHalfUp(draft.quantity, scale: 2)
        guard let value = DecimalSupport.scaledInt(rounded, scale: 2), value >= 1,
              value <= StoreLimits.maxQuantityHundredths
        else { throw WriteError.invalid("quantity") }
        hundredths = value
        quantityText = String(value)

        var ingredientId: String?
        var name = FieldText.clean(draft.name, max: StoreLimits.maxNameScalars)
        if let raw = draft.ingredientId {
            guard let ingredient = content.ingredient(raw) else {
                report(.row)
                throw WriteError.invalid("ingredient")
            }
            ingredientId = ingredient.id
            name = ingredient.name
        } else if let existing, existing.ingredientId != nil {
            // A catalog row never becomes a custom row: the name stays the catalog's.
            name = existing.name
            ingredientId = existing.ingredientId
        }
        guard !quantityText.isEmpty else { throw WriteError.invalid("quantity") }
        guard StoreValidation.isText(name, max: StoreLimits.maxNameScalars) else {
            report(.row)
            throw WriteError.invalid("name")
        }
        let notes = FieldText.clean(draft.notes, max: StoreLimits.maxNoteScalars)
        return PreparedDraft(
            ingredientId: ingredientId,
            name: name,
            hundredths: hundredths,
            unit: draft.unit,
            zone: draft.zone,
            expiry: draft.expiry,
            isEstimate: draft.isEstimate,
            notes: notes
        )
    }

    func stockRecord(from record: StoredRow) -> StockRecord {
        let quantity = Decimal(record.quantityHundredths) / Decimal(100)
        let starting = Decimal(record.startingHundredths) / Decimal(100)
        let unit = MeasureUnit(rawValue: record.unitRaw) ?? .g
        let zone = StorageZone(rawValue: record.zoneRaw) ?? .pantry
        let name = record.ingredientId.flatMap { content.ingredient($0)?.name } ?? record.name
        return StockRecord(
            row: Row(
                id: record.id,
                ingredientId: record.ingredientId,
                name: name,
                quantity: quantity,
                startingQuantity: starting,
                unit: unit,
                zone: zone,
                expiry: CalendarDay(dayNumber: record.expiryDay),
                addedAt: record.addedAt,
                isEstimate: record.isEstimate
            ),
            notes: record.notes
        )
    }

    func fetchRows() throws -> [StoredRow] {
        do {
            return try context.fetch(FetchDescriptor<StoredRow>())
        } catch {
            throw storeFailure(error)
        }
    }

    func fetchRow(id: String) throws -> StoredRow? {
        do {
            return try context.fetch(FetchDescriptor<StoredRow>(predicate: #Predicate { $0.id == id })).first
        } catch {
            throw storeFailure(error)
        }
    }

    func fetchOutcome(id: String) throws -> StoredOutcome? {
        do {
            return try context.fetch(FetchDescriptor<StoredOutcome>(predicate: #Predicate { $0.id == id })).first
        } catch {
            throw storeFailure(error)
        }
    }

    static func lastDayOfMonth(_ day: CalendarDay) -> CalendarDay {
        let first = CalendarDay(year: day.year, month: day.month, day: 1) ?? CalendarDay.first
        var current = first
        var offset = 1
        while offset <= 31 {
            let next = first.adding(days: offset)
            if next.month != first.month || next.year != first.year { return current }
            current = next
            offset += 1
        }
        return current
    }
}

/// The words of the check of §7.
enum CheckWord: String {
    case row
    case event
    case session
    case timer
    case settings
    case saved
}
