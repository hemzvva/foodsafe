/// The channel a build came from (B-25).
public enum ReportChannel: String, Sendable, CaseIterable {
    case appstore
    case testflight
    case development
}

/// Which saved diagnostic files a report attaches (B-25).
public enum AttachmentState: String, Sendable {
    case none
    case included
    case tooLarge = "too-large"
}

/// The outcome of choosing the attachments of a report (B-25).
public struct AttachmentPlan: Sendable, Equatable {
    public let state: AttachmentState
    public let files: Int
    public let bytes: Int

    public init(state: AttachmentState, files: Int, bytes: Int) {
        self.state = state
        self.files = files
        self.bytes = bytes
    }
}

/// Everything a problem report states (B-25, `FIELD-QUALITY.md` §3.3); a field that is `nil` reads `unknown`, except where B-25 gives it a word of its own.
public struct ReportRecord: Sendable, Equatable {
    public var appVersion: String?
    public var build: String?
    public var channel: ReportChannel?
    public var deviceModel: String?
    public var osVersion: String?
    public var osBuild: String?
    public var calendar: String?
    public var tzOffsetMinutes: Int?
    public var notifications: PermissionState?
    public var alarms: PermissionState?
    public var reminderMinute: Int?
    public var textSize: String?
    public var reduceMotion: Bool?
    public var lowPower: Bool?
    public var freeMB: Int?
    public var items: Int?
    public var diagnosticSizes: [Int]
    public var eventLines: [String]
    public var note: String?

    public init() {
        appVersion = nil
        build = nil
        channel = nil
        deviceModel = nil
        osVersion = nil
        osBuild = nil
        calendar = nil
        tzOffsetMinutes = nil
        notifications = nil
        alarms = nil
        reminderMinute = nil
        textSize = nil
        reduceMotion = nil
        lowPower = nil
        freeMB = nil
        items = nil
        diagnosticSizes = []
        eventLines = []
        note = nil
    }
}
