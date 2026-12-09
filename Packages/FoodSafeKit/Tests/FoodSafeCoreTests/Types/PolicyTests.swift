import Testing
@testable import FoodSafeCore

/// Every constant of `Policy` against its row of the policy table, by literal.
@Suite("T-09 Policy")
struct PolicyTests {
    @Test("Policy expiringSoonCardMaxDays is 1")
    func expiringSoonCardMaxDays() {
        #expect(Policy.expiringSoonCardMaxDays == 1)
    }

    @Test("Policy alertMaxDays is 2")
    func alertMaxDays() {
        #expect(Policy.alertMaxDays == 2)
    }

    @Test("Policy soonBadgeMaxDays is 3")
    func soonBadgeMaxDays() {
        #expect(Policy.soonBadgeMaxDays == 3)
    }

    @Test("Policy kMissing is 1")
    func kMissing() {
        #expect(Policy.kMissing == 1)
    }

    @Test("Policy queryTrim is space, tab, line feed and carriage return")
    func queryTrim() {
        #expect(Policy.queryTrim == [" ", "\t", "\n", "\r"])
    }

    @Test("Policy digestDays is 14")
    func digestDays() {
        #expect(Policy.digestDays == 14)
    }

    @Test("Policy defaultReminderMinute is 1080")
    func defaultReminderMinute() {
        #expect(Policy.defaultReminderMinute == 1080)
    }

    @Test("Policy timerExtendSeconds is 60")
    func timerExtendSeconds() {
        #expect(Policy.timerExtendSeconds == 60)
    }

    @Test("Policy sessionIdleSeconds is 21600")
    func sessionIdleSeconds() {
        #expect(Policy.sessionIdleSeconds == 21600)
    }

    @Test("Policy alarmSyncToleranceSeconds is 1")
    func alarmSyncToleranceSeconds() {
        #expect(Policy.alarmSyncToleranceSeconds == 1)
    }

    @Test("Policy reportAttachmentMaxBytes is 262144")
    func reportAttachmentMaxBytes() {
        #expect(Policy.reportAttachmentMaxBytes == 262144)
    }

    @Test("Policy reportEventLines is 40")
    func reportEventLines() {
        #expect(Policy.reportEventLines == 40)
    }

    @Test("Policy reportNoteMax is 500")
    func reportNoteMax() {
        #expect(Policy.reportNoteMax == 500)
    }

    @Test("Policy reportFactMax is 60")
    func reportFactMax() {
        #expect(Policy.reportFactMax == 60)
    }

    @Test("Policy logMaxLines is 200")
    func logMaxLines() {
        #expect(Policy.logMaxLines == 200)
    }

    @Test("Policy eventDetailMax is 64")
    func eventDetailMax() {
        #expect(Policy.eventDetailMax == 64)
    }
}
