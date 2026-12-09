import Foundation
import SwiftData
import FoodSafeCore

/// Where Data reports events (DATA-MODEL §6); Services supplies the sink that writes the log.
public typealias EventSink = @Sendable (EventCode, String) -> Void

/// A write that was refused or could not be committed (DATA-MODEL §6).
public enum WriteError: Error, Equatable, Sendable {
    case invalid(String)
    case full
    case notFound
    case sessionExists
    case saveFailed
}

/// The store could not be opened, or a read failed after it opened (DATA-MODEL §6).
public enum StoreError: Error, Equatable, Sendable {
    case cannotOpen(domain: String, code: Int)
}

/// The Data layer: every stored record and every operation on them, on the main actor, with one ending per write (DATA-MODEL §6).
@MainActor
public final class KitchenStore {
    let container: ModelContainer
    let context: ModelContext
    let content: ContentBundle
    let sink: EventSink
    let makeId: () -> String
    let commit: (ModelContext) throws -> Void
    let countRows: (ModelContext) throws -> Int
    var reportedInvalid = Set<String>()

    init(
        container: ModelContainer,
        content: ContentBundle,
        sink: @escaping EventSink,
        makeId: @escaping () -> String,
        commit: @escaping (ModelContext) throws -> Void,
        countRows: @escaping (ModelContext) throws -> Int
    ) {
        self.container = container
        self.context = container.mainContext
        self.content = content
        self.sink = sink
        self.makeId = makeId
        self.commit = commit
        self.countRows = countRows
    }

    /// Builds the container, switches autosave off, runs the check of DATA-MODEL §7 and makes the settings record if there is none.
    public static func open(
        content: ContentBundle,
        sink: @escaping EventSink,
        makeId: @escaping () -> String = { UUID().uuidString.lowercased() },
        commit: @escaping (ModelContext) throws -> Void = { context in try context.save() },
        countRows: @escaping (ModelContext) throws -> Int = { context in
            try context.fetchCount(FetchDescriptor<FoodSafeSchemaV1.StoredRow>())
        },
        makeContainer: @escaping () throws -> ModelContainer = {
            try ModelContainer(
                for: Schema(versionedSchema: FoodSafeSchemaV1.self),
                migrationPlan: FoodSafeMigrationPlan.self
            )
        }
    ) throws(StoreError) -> KitchenStore {
        let container: ModelContainer
        do {
            container = try makeContainer()
        } catch {
            let nsError = error as NSError
            sink(.storeOpenFail, "\(nsError.domain):\(nsError.code)")
            throw .cannotOpen(domain: nsError.domain, code: nsError.code)
        }
        let store = KitchenStore(
            container: container, content: content, sink: sink, makeId: makeId, commit: commit, countRows: countRows
        )
        store.context.autosaveEnabled = false
        store.performCheck()
        return store
    }

    /// Every row that passes I-11 to I-13, with the name of DATA-MODEL §2; no order is promised.
    public func stock() throws(StoreError) -> [StockRecord] {
        let storedRows = try fetchAll(FoodSafeSchemaV1.StoredRow.self)
        let duplicates = duplicatedIds(storedRows.map(\.id))
        let valid = storedRows.filter { isValidRow($0) && !duplicates.contains($0.id) }
        if valid.count != storedRows.count {
            reportInvalid("row")
        }
        return valid.map(rowRecord)
    }

    /// The number of stored rows, valid or not, counted without fetching them; `nil` when the count fails.
    public func rowCount() -> Int? {
        try? countRows(context)
    }

    // MARK: - Shared discipline

    /// Sends `state.invalid` with the word, once per launch however often it happens.
    func reportInvalid(_ word: String) {
        guard reportedInvalid.insert(word).inserted else {
            return
        }
        sink(.stateInvalid, word)
    }

    /// The write ending of DATA-MODEL §6: commit, or roll back, report `store.save.fail` and throw `saveFailed`.
    func commitOrFail(word: String) throws(WriteError) {
        do {
            try commit(context)
        } catch {
            throw failedCommit(word: word, error: error)
        }
    }

    func failedCommit(word: String, error: Error) -> WriteError {
        context.rollback()
        let nsError = error as NSError
        sink(.storeSaveFail, "\(word):\(nsError.domain):\(nsError.code)")
        return .saveFailed
    }

    /// A fetch for a read: a failure is reported like a failed open and throws `cannotOpen`.
    func fetchAll<T: PersistentModel>(_ type: T.Type) throws(StoreError) -> [T] {
        do {
            return try context.fetch(FetchDescriptor<T>())
        } catch {
            let nsError = error as NSError
            sink(.storeOpenFail, "\(nsError.domain):\(nsError.code)")
            throw .cannotOpen(domain: nsError.domain, code: nsError.code)
        }
    }

    /// A fetch inside a write: a failure ends the write as a failed commit.
    func fetchAllForWrite<T: PersistentModel>(_ type: T.Type, word: String) throws(WriteError) -> [T] {
        do {
            return try context.fetch(FetchDescriptor<T>())
        } catch {
            throw failedCommit(word: word, error: error)
        }
    }

    func storedRowCountOrFail(word: String) throws(WriteError) -> Int {
        do {
            return try countRows(context)
        } catch {
            throw failedCommit(word: word, error: error)
        }
    }

    func duplicatedIds(_ ids: [String]) -> Set<String> {
        var seen = Set<String>()
        var duplicates = Set<String>()
        for id in ids where !seen.insert(id).inserted {
            duplicates.insert(id)
        }
        return duplicates
    }
}
