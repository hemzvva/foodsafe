import SwiftData
import FoodSafeCore

@MainActor
extension KitchenStore {
    /// The one settings record.
    public func settings() throws(StoreError) -> SettingsRecord {
        let records = try fetchAll(StoredSettings.self)
        guard let stored = records.max(by: { $0.revision < $1.revision }) else {
            let fresh = defaultSettings()
            return SettingsRecord(
                reminderEnabled: fresh.reminderEnabled,
                reminderMinute: fresh.reminderMinute,
                welcomeDone: fresh.welcomeDone,
                starterDone: fresh.starterDone
            )
        }
        return SettingsRecord(
            reminderEnabled: stored.reminderEnabled,
            reminderMinute: stored.reminderMinute,
            welcomeDone: stored.welcomeDone,
            starterDone: stored.starterDone
        )
    }

    /// Stores the switch and the minute, keeping the minute when the switch goes off; raises `revision`.
    public func setReminder(enabled: Bool, minute: Int) throws(WriteError) {
        guard (0...1439).contains(minute) else {
            throw .invalid("minute")
        }
        let stored = try settingsObject(word: "settings")
        stored.reminderEnabled = enabled
        stored.reminderMinute = minute
        stored.revision += 1
        try commitOrFail(word: "settings")
    }

    /// Sets `welcomeDone`; raises `revision`.
    public func setWelcomeDone() throws(WriteError) {
        let stored = try settingsObject(word: "settings")
        stored.welcomeDone = true
        stored.revision += 1
        try commitOrFail(word: "settings")
    }

    /// The ids of the saved recipes.
    public func saved() throws(StoreError) -> Set<String> {
        let records = try fetchAll(StoredSaved.self)
        return Set(records.map(\.recipeId).filter { isIdShape($0) })
    }

    /// Adds or removes the record of a saved recipe; saving twice leaves one record.
    public func setSaved(_ recipeId: String, _ isSaved: Bool, at: Int) throws(WriteError) {
        guard isIdShape(recipeId) else {
            throw .invalid("recipe")
        }
        let records = try fetchAllForWrite(StoredSaved.self, word: "saved")
        let matching = records.filter { $0.recipeId == recipeId }
        if isSaved {
            if matching.isEmpty {
                context.insert(StoredSaved(recipeId: recipeId, savedAt: at))
            }
        } else {
            for record in matching {
                context.delete(record)
            }
        }
        try commitOrFail(word: "saved")
    }

    /// The settings record to write to, made with its defaults when there is none.
    func settingsObject(word: String) throws(WriteError) -> StoredSettings {
        let records = try fetchAllForWrite(StoredSettings.self, word: word)
        if let newest = records.max(by: { $0.revision < $1.revision }) {
            return newest
        }
        let fresh = defaultSettings()
        context.insert(fresh)
        return fresh
    }
}
