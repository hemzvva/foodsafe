import Foundation
import SwiftData
import Testing
import FoodSafeCore
@testable import FoodSafeData

/// A recording sink: every event the store sends, as `code detail` lines.
final class Recorder: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [String] = []

    var lines: [String] {
        lock.lock()
        defer { lock.unlock() }
        return storage
    }

    func record(_ code: EventCode, _ detail: String) {
        lock.lock()
        storage.append("\(code.rawValue) \(detail)")
        lock.unlock()
    }

    func contains(_ line: String) -> Bool { lines.contains(line) }
    func containsPrefix(_ prefix: String) -> Bool { lines.contains { $0.hasPrefix(prefix) } }
}

/// A counting id maker that still produces lower-case UUID shapes (I-11).
final class Counter: @unchecked Sendable {
    private let lock = NSLock()
    private var value = 0

    func next() -> String {
        lock.lock()
        value += 1
        let n = value
        lock.unlock()
        return String(format: "%08x-0000-4000-8000-%012x", n, n)
    }
}

enum DataFactory {
    static var today: CalendarDay { CalendarDay(iso: "2026-04-10")! }

    static var content: ContentBundle {
        let tomato = Ingredient(
            id: "tomato", name: "Tomatoes", category: .vegetables, defaultUnit: .g, defaultZone: .fridge,
            typicalShelfDays: 7, artId: "ingredient.tomato", clusterId: nil,
            defaultQuantity: Decimal(500), isStarter: true, aliases: []
        )
        let chicken = Ingredient(
            id: "chicken", name: "Chicken Breast", category: .proteins, defaultUnit: .g, defaultZone: .fridge,
            typicalShelfDays: 3, artId: "ingredient.chicken", clusterId: nil,
            defaultQuantity: Decimal(400), isStarter: true, aliases: []
        )
        let grain = Ingredient(
            id: "rice", name: "Rice", category: .grains, defaultUnit: .g, defaultZone: .pantry,
            typicalShelfDays: 180, artId: "ingredient.rice", clusterId: nil,
            defaultQuantity: Decimal(1000), isStarter: false, aliases: []
        )
        let recipe = Recipe(
            id: "tomato-pasta", title: "Tomato Pasta", heroArtId: "dish.tomato-pasta", totalMinutes: 20,
            baseServings: 2,
            lines: [
                RecipeLine(ingredientId: "tomato", amount: Decimal(200), unit: .g, isOptional: false),
                RecipeLine(ingredientId: "chicken", amount: Decimal(300), unit: .g, isOptional: true),
            ],
            steps: [
                RecipeStep(title: "Chop", instruction: "Chop the tomatoes.", pictureId: "step.chop", ingredientIds: ["tomato"], timerSeconds: nil),
                RecipeStep(title: "Simmer", instruction: "Simmer gently.", pictureId: "step.simmer", ingredientIds: ["tomato", "chicken"], timerSeconds: 600),
            ]
        )
        return ContentBundle(ingredients: [tomato, chicken, grain], recipes: [recipe], clusters: [], factors: [])
    }

    static func memoryContainer() throws -> ModelContainer {
        let schema = Schema(versionedSchema: FoodSafeSchemaV1.self)
        return try ModelContainer(for: schema, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    }

    static func openStore(
        recorder: Recorder,
        counter: Counter,
        container: @autoclosure () throws -> ModelContainer,
        commit: (@escaping (ModelContext) throws -> Void)? = nil
    ) throws -> KitchenStore {
        let made = try container()
        if let commit {
            return try KitchenStore.open(content: content, sink: recorder.record, makeId: counter.next, commit: commit) { made }
        }
        return try KitchenStore.open(content: content, sink: recorder.record, makeId: counter.next) { made }
    }

    static func openMemory(recorder: Recorder, counter: Counter) throws -> KitchenStore {
        try openStore(recorder: recorder, counter: counter, container: try memoryContainer())
    }

    static func draft(
        ingredientId: String? = nil,
        name: String = "Thing",
        quantity: String = "1",
        unit: MeasureUnit = .g,
        zone: StorageZone = .fridge,
        expiry: CalendarDay? = nil,
        isEstimate: Bool = false,
        notes: String = ""
    ) -> RowDraft {
        RowDraft(
            ingredientId: ingredientId, name: name, quantity: Decimal(string: quantity) ?? 0,
            unit: unit, zone: zone, expiry: expiry ?? CalendarDay(iso: "2026-04-17")!,
            isEstimate: isEstimate, notes: notes
        )
    }
}

// MARK: - §5 limits and text cleaning

struct LimitsSuite {
    @Test("T-11 the limit constants are the numbers of §5")
    func constants() {
        #expect(StoreLimits.maxRows == 500)
        #expect(StoreLimits.maxNameScalars == 60)
        #expect(StoreLimits.maxNoteScalars == 200)
        #expect(StoreLimits.maxQuantityHundredths == 9_999_999)
        #expect(StoreLimits.maxServings == 12)
        #expect(StoreLimits.timerSumTolerance == 0.001)
    }

    @Test("T-11 clean replaces controls, trims, cuts whole characters and is idempotent")
    func clean() {
        #expect(FieldText.clean("  a\tb\nc  ", max: 60) == "a b c")
        #expect(FieldText.clean("😀😀😀", max: 2) == "😀😀")
        #expect(FieldText.clean("abcd", max: 2) == "ab")
        let once = FieldText.clean("  x\u{0007}yz  ", max: 3)
        #expect(once == "x y")
        #expect(FieldText.clean(once, max: 3) == once)
    }
}

// MARK: - §10.1 and §10.2: round trips and the name snapshot

@MainActor
struct RoundTripSuite {
    @Test("T-11 quantities come back with the digits they went in with")
    func quantities() throws {
        let store = try DataFactory.openMemory(recorder: Recorder(), counter: Counter())
        for text in ["0.01", "0.97", "1234.56", "99999.99"] {
            let added = try store.add(DataFactory.draft(quantity: text), at: 100)
            #expect(added.row.quantity == (Decimal(string: text) ?? -1), "\(text)")
            let read = try #require(store.stock(id: added.id))
            #expect(read.row.quantity == (Decimal(string: text) ?? -1), "\(text) stored")
            #expect(read.row.startingQuantity == read.row.quantity)
        }
        let rounded = try store.add(DataFactory.draft(quantity: "0.005"), at: 101)
        #expect(rounded.row.quantity == Decimal(string: "0.01") ?? -1)
        var threw = false
        do {
            _ = try store.add(DataFactory.draft(quantity: "0.004"), at: 102)
        } catch WriteError.invalid(let word) {
            threw = word == "quantity"
        }
        #expect(threw)
    }

    @Test("T-11 every field of a custom row with an emoji note round trips")
    func customRow() throws {
        let store = try DataFactory.openMemory(recorder: Recorder(), counter: Counter())
        let expiry = CalendarDay(iso: "2026-05-01")!
        let added = try store.add(
            DataFactory.draft(name: "Herbs 🌿", quantity: "2.50", unit: .pcs, zone: .freezer, expiry: expiry, isEstimate: true, notes: "cafe\u{0301} corner 🧀"),
            at: 1700000000
        )
        let read = try #require(store.stock(id: added.id))
        #expect(read.row.ingredientId == nil)
        #expect(read.row.name == "Herbs 🌿")
        #expect(read.row.quantity == Decimal(string: "2.50") ?? -1)
        #expect(read.row.unit == .pcs)
        #expect(read.row.zone == .freezer)
        #expect(read.row.expiry == expiry)
        #expect(read.row.addedAt == 1700000000)
        #expect(read.row.isEstimate)
        #expect(read.notes == "cafe\u{0301} corner 🧀")
    }

    @Test("T-11 a catalog row shows the catalog name; an outcome keeps its name")
    func nameSnapshot() throws {
        let store = try DataFactory.openMemory(recorder: Recorder(), counter: Counter())
        let added = try store.add(DataFactory.draft(ingredientId: "tomato", name: "Ignored"), at: 100)
        #expect(added.row.name == "Tomatoes")
        let removal = try store.remove(id: added.id, kind: .usedUp, at: 200, today: DataFactory.today)
        #expect(removal.record.row.name == "Tomatoes")
        let events = try store.outcomes(inMonthOf: DataFactory.today)
        #expect(events.count == 1)
        #expect(events.first?.outcome == .used)
    }
}

// MARK: - §10.3 limits, §10.4 update, §10.5 remove and restore

@MainActor
struct RowOpsSuite {
    @Test("T-11 the 500th row is added, the 501st throws full, and room comes back after a removal")
    func limits() throws {
        let store = try DataFactory.openMemory(recorder: Recorder(), counter: Counter())
        var firstId = ""
        for n in 0..<500 {
            let added = try store.add(DataFactory.draft(name: "Item \(n)"), at: n)
            if n == 0 { firstId = added.id }
        }
        #expect(store.rowCount() == 500)
        var threwFull = false
        do {
            _ = try store.add(DataFactory.draft(name: "One too many"), at: 500)
        } catch WriteError.full {
            threwFull = true
        }
        #expect(threwFull)
        // A starter list that would pass 500 adds none.
        var starterThrew = false
        do {
            try store.applyStarter([DataFactory.content.ingredients[0]], today: DataFactory.today, at: 501)
        } catch WriteError.full {
            starterThrew = true
        }
        #expect(starterThrew)
        #expect(store.rowCount() == 500)
        // Removal frees a place; restore is refused while full.
        let removal = try store.remove(id: firstId, kind: .delete, at: 502, today: DataFactory.today)
        _ = try store.add(DataFactory.draft(name: "Backfill"), at: 503)
        var restoreThrew = false
        do {
            try store.restore(removal)
        } catch WriteError.full {
            restoreThrew = true
        }
        #expect(restoreThrew)
    }

    @Test("T-11 update renames a custom row, never a catalog row, and tracks the starting quantity")
    func update() throws {
        let store = try DataFactory.openMemory(recorder: Recorder(), counter: Counter())
        let custom = try store.add(DataFactory.draft(name: "Old", quantity: "10"), at: 100)
        let catalog = try store.add(DataFactory.draft(ingredientId: "tomato", quantity: "10"), at: 100)

        let renamed = try store.update(id: custom.id, DataFactory.draft(name: "New", quantity: "25"))
        #expect(renamed.row.name == "New")
        #expect(renamed.row.quantity == 25)
        #expect(renamed.row.startingQuantity == 25)
        #expect(renamed.row.addedAt == 100)

        let lowered = try store.update(id: custom.id, DataFactory.draft(name: "New", quantity: "5"))
        #expect(lowered.row.startingQuantity == 25)

        let catalogKept = try store.update(id: catalog.id, DataFactory.draft(ingredientId: "tomato", name: "Renamed?", quantity: "10"))
        #expect(catalogKept.row.name == "Tomatoes")
        #expect(catalogKept.row.ingredientId == "tomato")
    }

    @Test("T-11 remove writes one outcome in the same save; restore undoes both")
    func removeRestore() throws {
        let store = try DataFactory.openMemory(recorder: Recorder(), counter: Counter())
        let today = DataFactory.today
        let added = try store.add(DataFactory.draft(name: "Milk", quantity: "1"), at: 100)
        let expiry = added.row.expiry
        let removal = try store.remove(id: added.id, kind: .thrownAway, at: 200, today: today)
        #expect(removal.outcomeId != nil)
        #expect(store.rowCount() == 0)
        let events = try store.outcomes(inMonthOf: today)
        #expect(events.count == 1)
        #expect(events.first?.outcome == .thrownAway)
        #expect(events.first?.daysLeftAtEvent == Expiry.daysLeft(expiry: expiry, today: today))

        try store.restore(removal)
        #expect(store.rowCount() == 1)
        #expect(try store.stock(id: added.id)?.row.quantity == 1)
        #expect(try store.outcomes(inMonthOf: today).isEmpty)

        let deleted = try store.remove(id: added.id, kind: .delete, at: 300, today: today)
        #expect(deleted.outcomeId == nil)
        #expect(try store.outcomes(inMonthOf: today).isEmpty)
    }
}

// MARK: - §10.6 a confirmed cook, §10.7 the tally

@MainActor
struct CookSuite {
    @Test("T-11 applyCook shrinks, removes, writes outcomes, drops the session, and leaves other rows alone")
    func applyCook() throws {
        let recorder = Recorder()
        let store = try DataFactory.openMemory(recorder: recorder, counter: Counter())
        let tomatoRow = try store.add(DataFactory.draft(ingredientId: "tomato", quantity: "500"), at: 100).row
        let customRow = try store.add(DataFactory.draft(name: "Eggs", quantity: "2", unit: .pcs), at: 101).row
        let untouched = try store.add(DataFactory.draft(name: "Rice bag", quantity: "1", zone: .pantry), at: 102).row

        try store.startSession(recipeId: "tomato-pasta", servings: 2, swaps: [:], now: 1000)

        let shrunk = Row(
            id: tomatoRow.id, ingredientId: tomatoRow.ingredientId, name: tomatoRow.name,
            quantity: Decimal(300), startingQuantity: tomatoRow.startingQuantity,
            unit: tomatoRow.unit, zone: tomatoRow.zone, expiry: tomatoRow.expiry,
            addedAt: tomatoRow.addedAt, isEstimate: tomatoRow.isEstimate
        )
        let event = OutcomeEvent(
            outcome: .used, source: .cook, ingredientId: "tomato", name: "Tomatoes",
            quantity: Decimal(200), unit: .g, zone: .fridge, daysLeftAtEvent: 3
        )
        let today = DataFactory.today
        let touched = try store.applyCook(CookResult(rows: [shrunk], events: [event]), from: [tomatoRow, customRow], at: 2000, today: today)
        #expect(touched == 2)
        #expect(try store.stock(id: tomatoRow.id)?.row.quantity == 300)
        #expect(try store.stock(id: customRow.id) == nil)
        #expect(try store.stock(id: untouched.id)?.row.quantity == 1)
        #expect(try store.session() == nil)
        let events = try store.outcomes(inMonthOf: today)
        #expect(events.count == 1)
        #expect(events.first?.outcome == .used)
        #expect(recorder.contains("cook.finish used=2"))
    }

    @Test("T-11 the tally returns only the month asked, at its first and last days")
    func tally() throws {
        let store = try DataFactory.openMemory(recorder: Recorder(), counter: Counter())
        func removeOn(_ dayText: String) throws {
            let day = CalendarDay(iso: dayText)!
            let row = try store.add(DataFactory.draft(name: "Item \(dayText)"), at: 100)
            _ = try store.remove(id: row.id, kind: .usedUp, at: 100, today: day)
        }
        try removeOn("2025-12-31")
        try removeOn("2026-01-01")
        try removeOn("2026-01-31")
        try removeOn("2026-02-01")
        let january = try store.outcomes(inMonthOf: CalendarDay(iso: "2026-01-15")!)
        #expect(january.count == 2)
        #expect(january.allSatisfy { $0.day.month == 1 && $0.day.year == 2026 })
        let december = try store.outcomes(inMonthOf: CalendarDay(iso: "2025-12-25")!)
        #expect(december.count == 1)
    }
}

// MARK: - §10.8 sessions and timers, §10.14 doubles and swaps

@MainActor
struct SessionSuite {
    @Test("T-11 a second session throws, steps and timers follow the rules")
    func sessionsAndTimers() throws {
        let recorder = Recorder()
        let store = try DataFactory.openMemory(recorder: recorder, counter: Counter())
        try store.startSession(recipeId: "tomato-pasta", servings: 2, swaps: ["tomato": "chicken"], now: 1000.5)
        var threwExists = false
        do {
            try store.startSession(recipeId: "tomato-pasta", servings: 1, swaps: [:], now: 1001)
        } catch WriteError.sessionExists {
            threwExists = true
        }
        #expect(threwExists)

        var session = try #require(try store.session())
        #expect(session.currentStep == 1)
        #expect(session.swaps == ["tomato": "chicken"])
        #expect(session.startedAt == 1000.5)

        try store.setStep(2, now: 1100)
        session = try #require(try store.session())
        #expect(session.currentStep == 2)
        #expect(session.touchedAt == 1100)

        var threwStep = false
        do {
            try store.setStep(3, now: 1101)
        } catch WriteError.invalid(let word) {
            threwStep = word == "step"
        }
        #expect(threwStep)

        let timer = try store.startTimer(step: 2, seconds: 600, now: 1200)
        #expect(timer.times.duration == 600)
        #expect(timer.times.endsAt == 1800)
        let replaced = try store.startTimer(step: 2, seconds: 300, now: 1300)
        #expect(replaced.times.duration == 300)
        #expect(try store.session()?.timers.count == 1)

        let extended = try store.extendTimer(step: 2, now: 1400)
        #expect(extended.times.duration == 360)
        #expect(extended.times.endsAt == 1660)

        try store.setAlarmId(step: 2, "00000000-0000-4000-8000-000000000099")
        #expect(try store.session()?.timers.first?.alarmId == "00000000-0000-4000-8000-000000000099")

        try store.removeTimer(step: 2, now: 1500)
        #expect(try store.session()?.timers.isEmpty == true)
        #expect(recorder.contains("cook.start tomato-pasta"))
    }

    @Test("T-11 discard keeps a session at exactly six hours and with a running timer")
    func discard() throws {
        let recorder = Recorder()
        let store = try DataFactory.openMemory(recorder: recorder, counter: Counter())
        try store.startSession(recipeId: "tomato-pasta", servings: 1, swaps: [:], now: 0)
        #expect(try store.discardSessionIfIdle(now: 21_600) == false)
        #expect(try store.session() != nil)
        _ = try store.startTimer(step: 1, seconds: 200_000, now: 0)
        #expect(try store.discardSessionIfIdle(now: 100_000) == false)
        try store.endSession()
        try store.startSession(recipeId: "tomato-pasta", servings: 1, swaps: [:], now: 0)
        #expect(try store.discardSessionIfIdle(now: 21_601) == true)
        #expect(try store.session() == nil)
        #expect(recorder.containsPrefix("cook.discard"))
    }

    @Test("T-11 session doubles come back bit for bit and the swaps text round trips")
    func doublesAndSwaps() throws {
        let store = try DataFactory.openMemory(recorder: Recorder(), counter: Counter())
        try store.startSession(recipeId: "tomato-pasta", servings: 2, swaps: ["chicken": "rice", "tomato": "rice"], now: 1_700_000_000.123456)
        let session = try #require(try store.session())
        #expect(session.startedAt == 1_700_000_000.123456)
        #expect(session.swaps == ["chicken": "rice", "tomato": "rice"])

        // Back door: a timer whose duration is not a whole number of seconds.
        let context = store.contextForTests
        context.insert(StoredTimer(stepPosition: 1, startedAt: 1_700_000_000.123456, duration: 1000.5, endsAt: 1_700_000_000.123456 + 1000.5, alarmId: nil))
        try context.save()
        let withTimer = try #require(try store.session())
        #expect(withTimer.timers.first?.times.duration == 1000.5)
        #expect(withTimer.timers.first?.times.startedAt == 1_700_000_000.123456)

        #expect(StoreValidation.swapsText(["b-item": "x", "a-item": "y"]) == "a-item=y;b-item=x")
        #expect(StoreValidation.swaps(from: "a-item=y;a-item=z") == nil)
        #expect(StoreValidation.swaps(from: "badpair") == nil)
        #expect(StoreValidation.swaps(from: "") == [:])
    }
}

// MARK: - §10.9 settings, §10.10 saved recipes

@MainActor
struct SettingsSuite {
    @Test("T-11 a new store holds the defaults and reports nothing")
    func defaults() throws {
        let recorder = Recorder()
        let store = try DataFactory.openMemory(recorder: recorder, counter: Counter())
        let settings = try store.settings()
        #expect(settings.reminderEnabled == false)
        #expect(settings.reminderMinute == 1080)
        #expect(settings.welcomeDone == false)
        #expect(settings.starterDone == false)
        #expect(!recorder.containsPrefix("state.invalid"))
    }

    @Test("T-11 the reminder minute is kept when the switch goes off; 1440 throws")
    func reminder() throws {
        let store = try DataFactory.openMemory(recorder: Recorder(), counter: Counter())
        try store.setReminder(enabled: true, minute: 480)
        try store.setReminder(enabled: false, minute: 480)
        #expect(try store.settings().reminderMinute == 480)
        #expect(try store.settings().reminderEnabled == false)
        #expect(store.reminderMinuteForReport() == -1)
        var threw = false
        do {
            try store.setReminder(enabled: true, minute: 1440)
        } catch WriteError.invalid(let word) {
            threw = word == "minute"
        }
        #expect(threw)
        try store.setWelcomeDone()
        #expect(try store.settings().welcomeDone)
    }

    @Test("T-11 saving twice leaves one record and removing removes it")
    func saved() throws {
        let store = try DataFactory.openMemory(recorder: Recorder(), counter: Counter())
        try store.setSaved("tomato-pasta", true, at: 100)
        try store.setSaved("tomato-pasta", true, at: 101)
        #expect(try store.saved() == ["tomato-pasta"])
        try store.setSaved("tomato-pasta", false, at: 102)
        #expect(try store.saved().isEmpty)
    }
}

// MARK: - §10.11 the check, §10.13 counting

@MainActor
struct CheckSuite {
    @Test("T-11 an invalid row is left out of stock, still counted, and reported once")
    func invalidRow() throws {
        let recorder = Recorder()
        let container = try DataFactory.memoryContainer()
        let context = container.mainContext
        context.insert(
            StoredRow(
                id: "00000000-0000-4000-8000-000000000001", ingredientId: nil, name: "Bad",
                quantityHundredths: 0, startingHundredths: 0, unitRaw: "g", zoneRaw: "fridge",
                expiryDay: DataFactory.today.dayNumber, addedAt: 1, isEstimate: false, notes: ""
            )
        )
        try context.save()
        let store = try DataFactory.openStore(recorder: recorder, counter: Counter(), container: container)
        #expect(try store.stock().isEmpty)
        _ = try store.stock()
        #expect(store.rowCount() == 1)
        #expect(recorder.lines.filter { $0 == "state.invalid row" }.count == 1)
    }

    @Test("T-11 an invalid session is deleted by the check at open")
    func invalidSession() throws {
        let recorder = Recorder()
        let container = try DataFactory.memoryContainer()
        let context = container.mainContext
        context.insert(StoredSession(recipeId: "tomato-pasta", servings: 99, currentStep: 1, swapsText: "", startedAt: 0, touchedAt: 0))
        try context.save()
        let store = try DataFactory.openStore(recorder: recorder, counter: Counter(), container: container)
        #expect(try store.session() == nil)
        #expect(recorder.contains("state.invalid session"))
    }

    @Test("T-11 duplicate settings keep the highest revision")
    func duplicateSettings() throws {
        let container = try DataFactory.memoryContainer()
        let context = container.mainContext
        context.insert(StoredSettings(reminderEnabled: false, reminderMinute: 100, welcomeDone: false, starterDone: false, revision: 1))
        context.insert(StoredSettings(reminderEnabled: true, reminderMinute: 200, welcomeDone: true, starterDone: false, revision: 5))
        try context.save()
        let store = try DataFactory.openStore(recorder: Recorder(), counter: Counter(), container: container)
        let settings = try store.settings()
        #expect(settings.reminderMinute == 200)
        #expect(settings.welcomeDone)
        let remaining = try context.fetch(FetchDescriptor<StoredSettings>())
        #expect(remaining.count == 1)
    }
}

// MARK: - §10.12 failures, §10.15 the schema, §9 reopening a file store

struct SyntheticError: Error {}

@MainActor
struct FailureSuite {
    @Test("T-11 a failed commit leaves the store as it was and throws saveFailed")
    func saveFailure() throws {
        let recorder = Recorder()
        let failing: (ModelContext) throws -> Void = { _ in throw SyntheticError() }
        let store = try DataFactory.openStore(recorder: recorder, counter: Counter(), container: try DataFactory.memoryContainer(), commit: failing)
        var threw = false
        do {
            _ = try store.add(DataFactory.draft(name: "Doomed"), at: 1)
        } catch WriteError.saveFailed {
            threw = true
        }
        #expect(threw)
        #expect(try store.stock().isEmpty)
        #expect(recorder.containsPrefix("store.save.fail add:"))
    }

    @Test("T-11 a container that cannot be made throws cannotOpen and reports store.open.fail")
    func openFailure() {
        let recorder = Recorder()
        let counter = Counter()
        var caught: StoreError?
        do {
            _ = try KitchenStore.open(content: DataFactory.content, sink: recorder.record, makeId: counter.next) {
                throw SyntheticError()
            }
        } catch let error as StoreError {
            caught = error
        } catch {
            Issue.record("unexpected error \(error)")
        }
        #expect(caught != nil)
        if case .cannotOpen = caught { } else { Issue.record("expected cannotOpen, got \(String(describing: caught))") }
        #expect(recorder.containsPrefix("store.open.fail"))
    }
}

struct SchemaSuite {
    @Test("T-11 the schema lists exactly the six records and the plan has no stage")
    func schema() {
        let names = FoodSafeSchemaV1.models.map { String(describing: $0) }.sorted()
        #expect(names == ["StoredOutcome", "StoredRow", "StoredSaved", "StoredSession", "StoredSettings", "StoredTimer"])
        #expect(FoodSafeMigrationPlan.schemas.count == 1)
        #expect(FoodSafeMigrationPlan.stages.isEmpty)
    }
}

@MainActor
struct ReopenSuite {
    @Test("T-11 a file store reopened through the migration plan keeps every field")
    func reopen() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "FoodSafeTests-\(UUID().uuidString).store")
        defer { try? FileManager.default.removeItem(at: url) }
        let created: () throws -> ModelContainer = {
            let schema = Schema(versionedSchema: FoodSafeSchemaV1.self)
            return try ModelContainer(for: schema, configurations: ModelConfiguration(url: url))
        }
        do {
            let store = try DataFactory.openStore(recorder: Recorder(), counter: Counter(), container: try created())
            _ = try store.add(DataFactory.draft(name: "Kept", quantity: "12.34", notes: "note"), at: 777)
        }
        let reopened: () throws -> ModelContainer = {
            let schema = Schema(versionedSchema: FoodSafeSchemaV1.self)
            return try ModelContainer(for: schema, migrationPlan: FoodSafeMigrationPlan.self, configurations: ModelConfiguration(url: url))
        }
        let store = try DataFactory.openStore(recorder: Recorder(), counter: Counter(), container: try reopened())
        let rows = try store.stock()
        #expect(rows.count == 1)
        #expect(rows.first?.row.quantity == Decimal(string: "12.34") ?? -1)
        #expect(rows.first?.row.addedAt == 777)
        #expect(rows.first?.notes == "note")
    }
}

// The back door of §10.11: tests reach the context the store holds.
extension KitchenStore {
    var contextForTests: ModelContext { context }
}
