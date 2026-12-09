import SwiftData
import FoodSafeCore

@MainActor
extension KitchenStore {
    /// The stored session with its timers, ordered by step position, or `nil`.
    public func session() throws(StoreError) -> SessionRecord? {
        let sessions = try fetchAll(StoredSession.self)
        guard let stored = sessions.first else {
            return nil
        }
        return try sessionRecord(stored)
    }

    /// Stores a session at step 1 with `startedAt` and `touchedAt` set to `now`, and no timer.
    public func startSession(recipeId: String, servings: Int, swaps: [String: String], now: Double) throws(WriteError) {
        let sessions = try fetchAllForWrite(StoredSession.self, word: "session")
        guard sessions.isEmpty else {
            throw .sessionExists
        }
        guard content.recipe(recipeId) != nil else {
            reportInvalid("session")
            throw .invalid("recipe")
        }
        guard (1...StoreLimits.maxServings).contains(servings) else {
            reportInvalid("session")
            throw .invalid("servings")
        }
        context.insert(
            StoredSession(
                recipeId: recipeId,
                servings: servings,
                currentStep: 1,
                swapsText: SwapsText.encode(swaps),
                startedAt: now,
                touchedAt: now
            )
        )
        try commitOrFail(word: "session")
        sink(.cookStart, recipeId)
    }

    /// Sets `currentStep` and `touchedAt`.
    public func setStep(_ step: Int, now: Double) throws(WriteError) {
        guard let stored = try sessionObject(word: "session") else {
            throw .notFound
        }
        guard (1...stepCount(of: stored)).contains(step) else {
            reportInvalid("session")
            throw .invalid("step")
        }
        stored.currentStep = step
        stored.touchedAt = now
        try commitOrFail(word: "session")
    }

    /// Stores a timer for the step, replacing one the step already had; sets `touchedAt`.
    public func startTimer(step: Int, seconds: Int, now: Double) throws(WriteError) -> TimerRecord {
        guard let stored = try sessionObject(word: "timer") else {
            throw .notFound
        }
        guard (1...stepCount(of: stored)).contains(step) else {
            reportInvalid("timer")
            throw .invalid("step")
        }
        guard seconds >= 1 else {
            reportInvalid("timer")
            throw .invalid("seconds")
        }
        for timer in try fetchAllForWrite(StoredTimer.self, word: "timer") where timer.stepPosition == step {
            context.delete(timer)
        }
        let times = Timers.start(now: now, seconds: seconds)
        context.insert(
            StoredTimer(
                stepPosition: step,
                startedAt: times.startedAt,
                duration: times.duration,
                endsAt: times.endsAt,
                alarmId: nil
            )
        )
        stored.touchedAt = now
        try commitOrFail(word: "timer")
        sink(.timerStart, "\(step)")
        return TimerRecord(stepPosition: step, times: times, alarmId: nil)
    }

    /// Stores the step's timer one minute longer; sets `touchedAt`.
    public func extendTimer(step: Int, now: Double) throws(WriteError) -> TimerRecord {
        guard let stored = try sessionObject(word: "timer") else {
            throw .notFound
        }
        guard let timer = try timerObject(step: step, word: "timer") else {
            throw .notFound
        }
        let times = Timers.plusMinute(
            TimerTimes(startedAt: timer.startedAt, duration: timer.duration, endsAt: timer.endsAt)
        )
        timer.duration = times.duration
        timer.endsAt = times.endsAt
        stored.touchedAt = now
        try commitOrFail(word: "timer")
        sink(.timerExtend, "\(step)")
        return TimerRecord(stepPosition: step, times: times, alarmId: timer.alarmId)
    }

    /// Deletes the step's timer and sets `touchedAt`; nothing when the step has none.
    public func removeTimer(step: Int, now: Double) throws(WriteError) {
        guard let stored = try sessionObject(word: "timer") else {
            throw .notFound
        }
        if let timer = try timerObject(step: step, word: "timer") {
            context.delete(timer)
        }
        stored.touchedAt = now
        try commitOrFail(word: "timer")
    }

    /// Stores the id of the system alarm scheduled for the step's timer, or `nil` after it was cancelled.
    public func setAlarmId(step: Int, _ id: String?) throws(WriteError) {
        guard try sessionObject(word: "timer") != nil else {
            throw .notFound
        }
        guard let timer = try timerObject(step: step, word: "timer") else {
            throw .notFound
        }
        timer.alarmId = id
        try commitOrFail(word: "timer")
    }

    /// Sets `touchedAt` of the session.
    public func touch(now: Double) throws(WriteError) {
        guard let stored = try sessionObject(word: "session") else {
            throw .notFound
        }
        stored.touchedAt = now
        try commitOrFail(word: "session")
    }

    /// Deletes the session and every timer; nothing when there is no session.
    public func endSession() throws(WriteError) {
        let sessions = try fetchAllForWrite(StoredSession.self, word: "session")
        guard !sessions.isEmpty else {
            return
        }
        for session in sessions {
            context.delete(session)
        }
        for timer in try fetchAllForWrite(StoredTimer.self, word: "timer") {
            context.delete(timer)
        }
        try commitOrFail(word: "session")
    }

    /// Applies B-22 and, if it says so, deletes the session and its timers; returns whether it did.
    public func discardSessionIfIdle(now: Double) throws(WriteError) -> Bool {
        guard let stored = try sessionObject(word: "session") else {
            return false
        }
        let timers = try fetchAllForWrite(StoredTimer.self, word: "session")
        let ends = timers.map(\.endsAt)
        guard Timers.isSessionDiscarded(now: now, lastTouchedAt: stored.touchedAt, timerEnds: ends) else {
            return false
        }
        context.delete(stored)
        for timer in timers {
            context.delete(timer)
        }
        try commitOrFail(word: "session")
        sink(.cookDiscard, "")
        return true
    }

    func sessionObject(word: String) throws(WriteError) -> StoredSession? {
        try fetchAllForWrite(StoredSession.self, word: word).first
    }

    func timerObject(step: Int, word: String) throws(WriteError) -> StoredTimer? {
        try fetchAllForWrite(StoredTimer.self, word: word).first(where: { $0.stepPosition == step })
    }

    func stepCount(of session: StoredSession) -> Int {
        content.recipe(session.recipeId)?.steps.count ?? 0
    }

    func sessionRecord(_ stored: StoredSession) throws(StoreError) -> SessionRecord {
        let timers = try fetchAll(StoredTimer.self)
        let records = timers
            .sorted(by: { $0.stepPosition < $1.stepPosition })
            .map { timer in
                TimerRecord(
                    stepPosition: timer.stepPosition,
                    times: TimerTimes(startedAt: timer.startedAt, duration: timer.duration, endsAt: timer.endsAt),
                    alarmId: timer.alarmId
                )
            }
        return SessionRecord(
            recipeId: stored.recipeId,
            servings: stored.servings,
            currentStep: stored.currentStep,
            swaps: SwapsText.decode(stored.swapsText) ?? [:],
            startedAt: stored.startedAt,
            touchedAt: stored.touchedAt,
            timers: records
        )
    }
}
