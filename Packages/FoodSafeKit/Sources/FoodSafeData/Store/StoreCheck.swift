import Foundation
import SwiftData
import FoodSafeCore

// MARK: - The check of §7 and the settings record

extension KitchenStore {
    /// The check of §7: each failure is reported once per launch, and the reader of each record does what its table row says.
    func runCheck() {
        _ = try? stock()

        let sessions = (try? context.fetch(FetchDescriptor<StoredSession>())) ?? []
        if sessions.count > 1 || sessions.contains(where: { !Self.sessionIsValid($0) }) {
            report(.session)
            for session in sessions { context.delete(session) }
            let timers = (try? context.fetch(FetchDescriptor<StoredTimer>())) ?? []
            for timer in timers { context.delete(timer) }
            saveAfterCheck()
        } else if let session = sessions.first {
            var seen = Set<Int>()
            let timers = ((try? context.fetch(FetchDescriptor<StoredTimer>())) ?? []).sorted { $0.stepPosition < $1.stepPosition }
            for timer in timers {
                let valid = Self.timerIsValid(timer, session: session) && seen.insert(timer.stepPosition).inserted
                if !valid {
                    report(.timer)
                    context.delete(timer)
                }
            }
            saveAfterCheck()
        } else {
            let timers = (try? context.fetch(FetchDescriptor<StoredTimer>())) ?? []
            if !timers.isEmpty {
                report(.timer)
                for timer in timers { context.delete(timer) }
                saveAfterCheck()
            }
        }

        let saved = (try? context.fetch(FetchDescriptor<StoredSaved>())) ?? []
        var seenRecipes = Set<String>()
        var savedInvalid = false
        for record in saved {
            let valid = StoreValidation.isContentId(record.recipeId) && seenRecipes.insert(record.recipeId).inserted
            if !valid {
                savedInvalid = true
                context.delete(record)
            }
        }
        if savedInvalid {
            report(.saved)
            saveAfterCheck()
        }

        let settings = (try? context.fetch(FetchDescriptor<StoredSettings>())) ?? []
        if settings.count > 1 {
            report(.settings)
            let ordered = settings.sorted { $0.revision > $1.revision }
            for record in ordered.dropFirst() { context.delete(record) }
            saveAfterCheck()
        }
    }

    func saveAfterCheck() {
        do {
            try context.save()
        } catch {
            context.rollback()
            let failure = StoreFailure(error)
            sink(.storeSaveFail, "settings:\(failure.domain):\(failure.code)")
        }
    }

    /// A store with no settings record is the first launch: the record is made with its defaults and nothing is reported.
    func makeSettingsIfMissing() {
        let existing = (try? context.fetch(FetchDescriptor<StoredSettings>())) ?? []
        guard existing.isEmpty else { return }
        context.insert(Self.defaultSettings())
        try? commit("settings")
    }

    /// The one settings record: the highest revision, or a fresh default when a record breaks I-18.
    func settingsRecord() throws -> SettingsRecord {
        let records = try context.fetch(FetchDescriptor<StoredSettings>())
        guard let chosen = records.sorted(by: { $0.revision > $1.revision }).first else {
            return SettingsRecord(
                reminderEnabled: false, reminderMinute: Policy.defaultReminderMinute,
                welcomeDone: false, starterDone: false
            )
        }
        if records.count > 1 { report(.settings) }
        if !StoreValidation.settingsIsValid(chosen) {
            report(.settings)
            return SettingsRecord(
                reminderEnabled: chosen.reminderEnabled, reminderMinute: Policy.defaultReminderMinute,
                welcomeDone: chosen.welcomeDone, starterDone: chosen.starterDone
            )
        }
        return SettingsRecord(
            reminderEnabled: chosen.reminderEnabled,
            reminderMinute: chosen.reminderMinute,
            welcomeDone: chosen.welcomeDone,
            starterDone: chosen.starterDone
        )
    }

    /// B-25: the minute of the report: the minute when the switch is on, and `-1` when it is off or cannot be read.
    public func reminderMinuteForReport() -> Int {
        guard let record = try? settingsRecord(), record.reminderEnabled else { return -1 }
        return record.reminderMinute
    }

    public func setReminder(enabled: Bool, minute: Int) throws {
        guard (0...1439).contains(minute) else {
            report(.settings)
            throw WriteError.invalid("minute")
        }
        let records = (try? context.fetch(FetchDescriptor<StoredSettings>())) ?? []
        if let record = records.sorted(by: { $0.revision > $1.revision }).first {
            record.reminderEnabled = enabled
            record.reminderMinute = minute
            record.revision += 1
        } else {
            let record = Self.defaultSettings()
            record.reminderEnabled = enabled
            record.reminderMinute = minute
            context.insert(record)
        }
        try commit("settings")
    }

    public func setWelcomeDone() throws {
        let records = (try? context.fetch(FetchDescriptor<StoredSettings>())) ?? []
        if let record = records.sorted(by: { $0.revision > $1.revision }).first {
            record.welcomeDone = true
            record.revision += 1
        } else {
            let record = Self.defaultSettings()
            record.welcomeDone = true
            context.insert(record)
        }
        try commit("settings")
    }

    func markStarterDone() {
        let records = (try? context.fetch(FetchDescriptor<StoredSettings>())) ?? []
        if let record = records.sorted(by: { $0.revision > $1.revision }).first {
            record.starterDone = true
            record.revision += 1
        } else {
            let record = Self.defaultSettings()
            record.starterDone = true
            context.insert(record)
        }
    }

    public func setSaved(_ recipeId: String, _ isSaved: Bool, at: Int) throws {
        guard StoreValidation.isContentId(recipeId) else {
            report(.saved)
            throw WriteError.invalid("recipe")
        }
        let records = (try? context.fetch(FetchDescriptor<StoredSaved>())) ?? []
        let matching = records.filter { $0.recipeId == recipeId }
        if isSaved {
            if matching.isEmpty { context.insert(StoredSaved(recipeId: recipeId, savedAt: at)) }
        } else {
            for record in matching { context.delete(record) }
        }
        try commit("saved")
    }

    // MARK: - The checks of one record

    static func defaultSettings() -> StoredSettings {
        StoredSettings(
            reminderEnabled: false,
            reminderMinute: Policy.defaultReminderMinute,
            welcomeDone: false,
            starterDone: false,
            revision: 0
        )
    }

    static func sessionIsValid(_ record: StoredSession) -> Bool {
        guard StoreValidation.swaps(from: record.swapsText) != nil else { return false }
        guard record.servings >= 1, record.servings <= StoreLimits.maxServings else { return false }
        guard record.startedAt.isFinite, record.touchedAt.isFinite else { return false }
        guard (1...).contains(record.currentStep) else { return false }
        return true
    }

    static func timerIsValid(_ record: StoredTimer, session: StoredSession) -> Bool {
        guard record.stepPosition >= 1, record.stepPosition <= 64 else { return false }
        guard record.startedAt.isFinite, record.duration.isFinite, record.endsAt.isFinite else { return false }
        guard record.duration >= 1, record.duration == record.duration.rounded() else { return false }
        guard abs(record.endsAt - (record.startedAt + record.duration)) <= StoreLimits.timerSumTolerance else { return false }
        if let alarmId = record.alarmId, !StoreValidation.isUUID(alarmId) { return false }
        _ = session
        return true
    }
}
