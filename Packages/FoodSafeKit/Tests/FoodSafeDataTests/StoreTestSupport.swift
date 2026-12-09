import Foundation
import SwiftData
import Testing
@testable import FoodSafeCore
@testable import FoodSafeData

/// Records the event codes a store sends (DATA-MODEL §10).
@MainActor
final class EventRecorder {
    private(set) var lines: [(EventCode, String)] = []

    func record(_ code: EventCode, _ detail: String) {
        lines.append((code, detail))
    }

    func count(_ code: EventCode, _ detail: String) -> Int {
        lines.filter { $0.0 == code && $0.1 == detail }.count
    }

    func contains(_ code: EventCode, _ detail: String) -> Bool {
        count(code, detail) > 0
    }
}

/// Makes lower-case UUID-shaped ids by counting (DATA-MODEL §10).
@MainActor
final class CountingIds {
    private var value = 0

    func next() -> String {
        value += 1
        return Self.uuid(value)
    }

    static func uuid(_ number: Int) -> String {
        var digits = String(number)
        while digits.count < 12 {
            digits = "0" + digits
        }
        return "00000000-0000-4000-8000-\(digits)"
    }
}

/// A commit seam that can be told to fail (DATA-MODEL §10 item 12).
@MainActor
final class CommitGate {
    var fail = false

    func commit(_ context: ModelContext) throws {
        if fail {
            throw NSError(domain: "testdom", code: 42)
        }
        try context.save()
    }
}

/// A row-count seam that can be told to fail (DATA-MODEL §10 item 13).
@MainActor
final class CountGate {
    var fail = false

    func count(_ context: ModelContext) throws -> Int {
        if fail {
            throw NSError(domain: "testdom", code: 7)
        }
        return try context.fetchCount(FetchDescriptor<StoredRow>())
    }
}

func dec(_ text: String) throws -> Decimal {
    try #require(DecimalSupport.parseDecimal(text))
}

func day(_ iso: String) throws -> CalendarDay {
    try #require(CalendarDay(iso: iso))
}

func inMemoryContainer() throws -> ModelContainer {
    try ModelContainer(
        for: Schema(versionedSchema: FoodSafeSchemaV1.self),
        migrationPlan: FoodSafeMigrationPlan.self,
        configurations: [ModelConfiguration("FoodSafeDataTests", isStoredInMemoryOnly: true)]
    )
}

@MainActor
func openTestStore(
    content: ContentBundle,
    recorder: EventRecorder,
    ids: CountingIds,
    gate: CommitGate? = nil,
    countGate: CountGate? = nil,
    containerMaker: (() throws -> ModelContainer)? = nil
) throws -> KitchenStore {
    let gate = gate ?? CommitGate()
    let countGate = countGate ?? CountGate()
    return try KitchenStore.open(
        content: content,
        sink: { code, detail in
            MainActor.assumeIsolated { recorder.record(code, detail) }
        },
        makeId: { ids.next() },
        commit: { context in try gate.commit(context) },
        countRows: { context in try countGate.count(context) },
        makeContainer: containerMaker ?? { try inMemoryContainer() }
    )
}

func testIngredient(
    _ id: String,
    name: String,
    unit: MeasureUnit = .g,
    zone: StorageZone = .fridge,
    shelfDays: Int = 30,
    quantity: Decimal = 250
) -> Ingredient {
    Ingredient(
        id: id,
        name: name,
        category: .vegetables,
        defaultUnit: unit,
        defaultZone: zone,
        typicalShelfDays: shelfDays,
        artId: "ingredient.\(id)",
        clusterId: nil,
        defaultQuantity: quantity,
        isStarter: true,
        aliases: []
    )
}

func testRecipe(_ id: String, steps: Int = 3) -> Recipe {
    Recipe(
        id: id,
        title: "Recipe \(id)",
        heroArtId: "recipe.\(id)",
        totalMinutes: 20,
        baseServings: 2,
        lines: [],
        steps: (1...max(1, steps)).map { step in
            RecipeStep(
                title: "Step \(step)",
                instruction: "Do step \(step)",
                pictureId: "step.\(step)",
                ingredientIds: [],
                timerSeconds: nil
            )
        }
    )
}

func testContent() -> ContentBundle {
    ContentBundle(
        ingredients: [
            testIngredient("tomato", name: "Tomatoes", quantity: 450),
            testIngredient("garlic", name: "Garlic", unit: .pcs, zone: .pantry, quantity: 2),
            testIngredient("pasta", name: "Pasta", zone: .pantry, shelfDays: 180, quantity: 500),
            testIngredient("lemon", name: "Lemons", unit: .pcs, quantity: 4),
            testIngredient("vinegar", name: "White Vinegar", unit: .ml, zone: .pantry, shelfDays: 365, quantity: 1000)
        ],
        recipes: [testRecipe("tomato-pasta")],
        clusters: [],
        factors: []
    )
}

func testDraft(
    ingredientId: String? = nil,
    name: String,
    quantity: Decimal,
    unit: MeasureUnit = .g,
    zone: StorageZone = .fridge,
    expiry: CalendarDay,
    isEstimate: Bool = false,
    notes: String = ""
) -> RowDraft {
    RowDraft(
        ingredientId: ingredientId,
        name: name,
        quantity: quantity,
        unit: unit,
        zone: zone,
        expiry: expiry,
        isEstimate: isEstimate,
        notes: notes
    )
}

@MainActor
func storedRows(_ store: KitchenStore) -> [StoredRow] {
    do {
        return try store.context.fetch(FetchDescriptor<StoredRow>())
    } catch {
        Issue.record("fetching rows failed: \(error)")
        return []
    }
}

@MainActor
func storedOutcomes(_ store: KitchenStore) -> [StoredOutcome] {
    do {
        return try store.context.fetch(FetchDescriptor<StoredOutcome>())
    } catch {
        Issue.record("fetching outcomes failed: \(error)")
        return []
    }
}

@MainActor
func storedTimers(_ store: KitchenStore) -> [StoredTimer] {
    do {
        return try store.context.fetch(FetchDescriptor<StoredTimer>())
    } catch {
        Issue.record("fetching timers failed: \(error)")
        return []
    }
}

@MainActor
func storedSaved(_ store: KitchenStore) -> [StoredSaved] {
    do {
        return try store.context.fetch(FetchDescriptor<StoredSaved>())
    } catch {
        Issue.record("fetching saved failed: \(error)")
        return []
    }
}

// MARK: - Reads that record an issue instead of throwing into an #expect

@MainActor
func mustStock(_ store: KitchenStore) -> [StockRecord] {
    do {
        return try store.stock()
    } catch {
        Issue.record("stock() failed: \(error)")
        return []
    }
}

@MainActor
func mustSettings(_ store: KitchenStore) -> SettingsRecord {
    do {
        return try store.settings()
    } catch {
        Issue.record("settings() failed: \(error)")
        return SettingsRecord(
            reminderEnabled: false, reminderMinute: -1, welcomeDone: false, starterDone: false
        )
    }
}

@MainActor
func mustSaved(_ store: KitchenStore) -> Set<String> {
    do {
        return try store.saved()
    } catch {
        Issue.record("saved() failed: \(error)")
        return []
    }
}

@MainActor
func mustSession(_ store: KitchenStore) -> SessionRecord? {
    do {
        return try store.session()
    } catch {
        Issue.record("session() failed: \(error)")
        return nil
    }
}

@MainActor
func mustDiscard(_ store: KitchenStore, now: Double) -> Bool {
    do {
        return try store.discardSessionIfIdle(now: now)
    } catch {
        Issue.record("discardSessionIfIdle failed: \(error)")
        return false
    }
}

func mustDec(_ text: String) -> Decimal {
    do {
        return try dec(text)
    } catch {
        Issue.record("not a decimal: \(text)")
        return -1
    }
}

/// Puts a record into the store the way a damaged store could hold it: through the context, past every check (DATA-MODEL §10 item 11).
@MainActor
func backdoorSave(_ store: KitchenStore) throws {
    try store.context.save()
}
