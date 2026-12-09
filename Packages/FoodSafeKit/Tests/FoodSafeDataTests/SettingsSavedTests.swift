import Foundation
import SwiftData
import Testing
@testable import FoodSafeCore
@testable import FoodSafeData

@Suite("T-11 settings and saved recipes")
@MainActor
struct SettingsSavedTests {
    @Test("§10.9 a new store holds the defaults; the minute is kept when the switch goes off; 1440 throws; the first launch reports nothing")
    func settings() throws {
        let recorder = EventRecorder()
        let store = try openTestStore(content: testContent(), recorder: recorder, ids: CountingIds())
        #expect(recorder.lines.isEmpty)

        let fresh = mustSettings(store)
        #expect(fresh.reminderEnabled == false)
        #expect(fresh.reminderMinute == 1080)
        #expect(fresh.welcomeDone == false)
        #expect(fresh.starterDone == false)

        try store.setReminder(enabled: true, minute: 600)
        #expect(mustSettings(store).reminderEnabled == true)
        #expect(mustSettings(store).reminderMinute == 600)

        try store.setReminder(enabled: false, minute: 600)
        #expect(mustSettings(store).reminderEnabled == false)
        #expect(mustSettings(store).reminderMinute == 600)

        #expect(throws: WriteError.invalid("minute")) {
            try store.setReminder(enabled: true, minute: 1440)
        }
        #expect(mustSettings(store).reminderMinute == 600)

        try store.setWelcomeDone()
        #expect(mustSettings(store).welcomeDone == true)
    }

    @Test("§10.10 saving twice leaves one record; removing removes it")
    func savedRecipes() throws {
        let recorder = EventRecorder()
        let store = try openTestStore(content: testContent(), recorder: recorder, ids: CountingIds())

        try store.setSaved("tomato-pasta", true, at: 100)
        try store.setSaved("tomato-pasta", true, at: 200)
        #expect(mustSaved(store) == ["tomato-pasta"])
        #expect(storedSaved(store).count == 1)

        try store.setSaved("tomato-pasta", false, at: 300)
        #expect(mustSaved(store).isEmpty)
        #expect(storedSaved(store).isEmpty)

        #expect(throws: WriteError.invalid("recipe")) {
            try store.setSaved("Bad ID!", true, at: 400)
        }
    }
}
