import Foundation
import SwiftData
import FoodSafeCore

// MARK: - The cooking session and its timers (§6)

extension KitchenStore {
    /// The stored session with its timers, or nil.
    public func session() throws -> SessionRecord? {
        let sessions = try fetchList(FetchDescriptor<StoredSession>())
        guard let record = sessions.first else { return nil }
        let timers = try fetchList(FetchDescriptor<StoredTimer>()).sorted { $0.stepPosition < $1.stepPosition }
        let swaps = StoreValidation.swaps(from: record.swapsText) ?? [:]
        return SessionRecord(
            recipeId: record.recipeId,
            servings: record.servings,
            currentStep: record.currentStep,
            swaps: swaps,
            startedAt: record.startedAt,
            touchedAt: record.touchedAt,
            timers: timers.map {
                TimerRecord(
                    stepPosition: $0.stepPosition,
                    times: TimerTimes(startedAt: $0.startedAt, duration: $0.duration, endsAt: $0.endsAt),
                    alarmId: $0.alarmId
                )
            }
        )
    }

    public func startSession(recipeId: String, servings: Int, swaps: [String: String], now: Double) throws {
        let existing = (try? context.fetchCount(FetchDescriptor<StoredSession>())) ?? 0
        guard existing == 0 else { throw WriteError.sessionExists }
        guard let recipe = content.recipe(recipeId) else {
            report(.session)
            throw WriteError.invalid("recipe")
        }
        guard servings >= 1, servings <= StoreLimits.maxServings else {
            report(.session)
            throw WriteError.invalid("servings")
        }
        let record = StoredSession(
            recipeId: recipe.id,
            servings: servings,
            currentStep: 1,
            swapsText: StoreValidation.swapsText(swaps),
            startedAt: now,
            touchedAt: now
        )
        context.insert(record)
        try commit("session")
        sink(.cookStart, recipe.id)
    }

    public func setStep(_ step: Int, now: Double) throws {
        guard let record = try currentSession() else { throw WriteError.notFound }
        guard let recipe = content.recipe(record.recipeId) ?? nil else {
            report(.session)
            throw WriteError.invalid("recipe")
        }
        guard step >= 1, step <= recipe.steps.count else {
            report(.session)
            throw WriteError.invalid("step")
        }
        record.currentStep = step
        record.touchedAt = now
        try commit("session")
    }

    public func startTimer(step: Int, seconds: Int, now: Double) throws -> TimerRecord {
        guard let record = try currentSession() else { throw WriteError.notFound }
        guard step >= 1, seconds >= 1 else {
            report(.timer)
            throw WriteError.invalid(step < 1 ? "step" : "seconds")
        }
        if let existing = try timer(step: step) {
            context.delete(existing)
            context.saveDiscardingErrors()
        }
        let times = Timers.start(now: now, seconds: seconds)
        let timer = StoredTimer(
            stepPosition: step,
            startedAt: times.startedAt,
            duration: times.duration,
            endsAt: times.endsAt,
            alarmId: nil
        )
        context.insert(timer)
        record.touchedAt = now
        try commit("timer")
        sink(.timerStart, "\(step)")
        return TimerRecord(stepPosition: step, times: times, alarmId: nil)
    }

    public func extendTimer(step: Int, now: Double) throws -> TimerRecord {
        guard let record = try currentSession() else { throw WriteError.notFound }
        guard let timer = try timer(step: step) else { throw WriteError.notFound }
        let times = Timers.plusMinute(
            TimerTimes(startedAt: timer.startedAt, duration: timer.duration, endsAt: timer.endsAt)
        )
        timer.duration = times.duration
        timer.endsAt = times.endsAt
        record.touchedAt = now
        try commit("timer")
        sink(.timerExtend, "\(step)")
        return TimerRecord(stepPosition: step, times: times, alarmId: timer.alarmId)
    }

    public func removeTimer(step: Int, now: Double) throws {
        guard let record = try currentSession() else { throw WriteError.notFound }
        if let timer = try timer(step: step) {
            context.delete(timer)
            record.touchedAt = now
            try commit("timer")
        }
    }

    public func setAlarmId(step: Int, _ id: String?) throws {
        guard try currentSession() != nil else { throw WriteError.notFound }
        guard let timer = try timer(step: step) else { throw WriteError.notFound }
        if let id, !StoreValidation.isUUID(id) {
            report(.timer)
            throw WriteError.invalid("id")
        }
        timer.alarmId = id
        try commit("timer")
    }

    public func touch(now: Double) throws {
        guard let record = try currentSession() else { throw WriteError.notFound }
        record.touchedAt = now
        try commit("session")
    }

    public func endSession() throws {
        let sessions = (try? context.fetch(FetchDescriptor<StoredSession>())) ?? []
        guard !sessions.isEmpty else { return }
        for session in sessions { context.delete(session) }
        for timer in (try? context.fetch(FetchDescriptor<StoredTimer>())) ?? [] { context.delete(timer) }
        try commit("session")
    }

    /// B-22: drops a session untouched for longer than the idle seconds and with no running timer.
    @discardableResult
    public func discardSessionIfIdle(now: Double) throws -> Bool {
        guard let record = try currentSession() else { return false }
        let ends = ((try? context.fetch(FetchDescriptor<StoredTimer>())) ?? []).map(\.endsAt)
        guard Timers.isSessionDiscarded(now: now, lastTouchedAt: record.touchedAt, timerEnds: ends) else {
            return false
        }
        for session in (try? context.fetch(FetchDescriptor<StoredSession>())) ?? [] { context.delete(session) }
        for timer in (try? context.fetch(FetchDescriptor<StoredTimer>())) ?? [] { context.delete(timer) }
        try commit("session")
        sink(.cookDiscard, "")
        return true
    }

    // MARK: - Helpers

    func currentSession() throws -> StoredSession? {
        try fetchList(FetchDescriptor<StoredSession>()).first
    }

    func timer(step: Int) throws -> StoredTimer? {
        try fetchList(FetchDescriptor<StoredTimer>()).first { $0.stepPosition == step }
    }

    func fetchList<T>(_ descriptor: FetchDescriptor<T>) throws -> [T] {
        do {
            return try context.fetch(descriptor)
        } catch {
            throw storeFailure(error)
        }
    }
}

extension ModelContext {
    /// Saves and drops a failure: used only where the next save of the operation carries the change anyway.
    func saveDiscardingErrors() {
        do {
            try save()
        } catch {
            rollback()
        }
    }
}
