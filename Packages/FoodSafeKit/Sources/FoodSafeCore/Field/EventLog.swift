import Foundation

/// B-26: the closed list of event codes, in the order of the table of `FIELD-QUALITY.md` §4.
public enum EventCode: String, CaseIterable, Sendable {
    case appLaunch = "app.launch"
    case appMemory = "app.memory"
    case storeOpenFail = "store.open.fail"
    case storeSaveFail = "store.save.fail"
    case contentLoadFail = "content.load.fail"
    case starterApply = "starter.apply"
    case cookStart = "cook.start"
    case cookFinish = "cook.finish"
    case cookDiscard = "cook.discard"
    case timerStart = "timer.start"
    case timerExtend = "timer.extend"
    case timerFinish = "timer.finish"
    case alarmAuth = "alarm.auth"
    case alarmSchedule = "alarm.schedule"
    case alarmCancel = "alarm.cancel"
    case digestAuth = "digest.auth"
    case digestSchedule = "digest.schedule"
    case diagReceived = "diag.received"
    case reportOpen = "report.open"
    case reportMail = "report.mail"
    case stateInvalid = "state.invalid"
}

/// B-26: the text of one line of the log. Reading the file and writing it belong to Services.
public enum EventLog {
    /// B-26: epoch seconds as `2026-04-18T09:21:07Z`; `unknown` outside 0 to 253402300799.
    public static func utcText(epoch: Int) -> String {
        guard epoch >= 0, epoch <= 253_402_300_799 else { return "unknown" }
        let dayNumber = epoch / 86_400
        let secondOfDay = epoch % 86_400
        let day = CalendarDay(dayNumber: dayNumber)
        let hour = secondOfDay / 3600
        let minute = (secondOfDay % 3600) / 60
        let second = secondOfDay % 60
        return "\(day.iso)T\(Timers.twoDigits(hour)):\(Timers.twoDigits(minute)):\(Timers.twoDigits(second))Z"
    }

    /// B-26: letters, digits and `. _ : = -` are kept, every other scalar becomes `-`, at most 64 scalars.
    public static func detailText(_ raw: String) -> String {
        var result = ""
        var count = 0
        for scalar in raw.unicodeScalars {
            guard count < Policy.eventDetailMax else { break }
            if isAllowedDetail(scalar) {
                result.unicodeScalars.append(scalar)
            } else {
                result.append("-")
            }
            count += 1
        }
        return result
    }

    /// B-26: `instant code detail`; nothing for a code outside the closed list.
    public static func line(epoch: Int, code: EventCode, detail: String) -> String {
        let cleaned = detailText(detail)
        let head = "\(utcText(epoch: epoch)) \(code.rawValue)"
        return cleaned.isEmpty ? head : head + " " + cleaned
    }

    /// B-26: the newest `newest` lines.
    public static func keep(_ lines: [String], newest: Int = Policy.logMaxLines) -> [String] {
        guard lines.count > newest else { return lines }
        return Array(lines.suffix(newest))
    }

    static func isAllowedDetail(_ scalar: Unicode.Scalar) -> Bool {
        let value = scalar.value
        if value >= 48 && value <= 57 { return true }
        if value >= 65 && value <= 90 { return true }
        if value >= 97 && value <= 122 { return true }
        switch scalar {
        case ".", "_", ":", "=", "-": return true
        default: return false
        }
    }
}
