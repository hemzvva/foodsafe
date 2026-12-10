import Foundation
import FoodSafeCore

/// The seams of `DATA-MODEL.md` §6: the event sink, the id maker and the commit.
public typealias EventSink = @Sendable (EventCode, String) -> Void
public typealias IdMaker = @Sendable () -> String

/// The error a failed save is reported with, as its domain and code.
struct StoreFailure {
    let domain: String
    let code: Int

    init(_ error: Error) {
        let nsError = error as NSError
        domain = nsError.domain
        code = nsError.code
    }
}

/// The checks of `DATA-MODEL.md` §4: I-11 to I-18.
enum StoreValidation {
    /// I-11: a lower-case UUID, `8-4-4-4-12` hexadecimal digits.
    static func isUUID(_ text: String) -> Bool {
        let scalars = Array(text.unicodeScalars)
        guard scalars.count == 36 else { return false }
        for (index, scalar) in scalars.enumerated() {
            if index == 8 || index == 13 || index == 18 || index == 23 {
                guard scalar == "-" else { return false }
                continue
            }
            let value = scalar.value
            let isDigit = value >= 48 && value <= 57
            let isLowerHex = value >= 97 && value <= 102
            guard isDigit || isLowerHex else { return false }
        }
        return true
    }

    /// I-01's shape, for an ingredient or a recipe id.
    static func isContentId(_ text: String) -> Bool {
        let scalars = Array(text.unicodeScalars)
        guard let first = scalars.first, first.value >= 97, first.value <= 122, scalars.count <= 40 else { return false }
        for scalar in scalars.dropFirst() {
            let value = scalar.value
            let isLower = value >= 97 && value <= 122
            let isDigit = value >= 48 && value <= 57
            if !isLower && !isDigit && scalar != "-" { return false }
        }
        return true
    }

    static func hasControlScalar(_ text: String) -> Bool {
        text.unicodeScalars.contains { scalar in
            let value = scalar.value
            return (value >= 0 && value <= 0x1F) || (value >= 0x7F && value <= 0x9F)
        }
    }

    static func isText(_ text: String, max: Int) -> Bool {
        let count = text.unicodeScalars.count
        return count >= 1 && count <= max && !hasControlScalar(text)
    }

    /// I-11, I-12 and I-13 for a stored row.
    static func rowIsValid(_ record: StoredRow) -> Bool {
        guard isUUID(record.id) else { return false }
        guard isText(record.name, max: StoreLimits.maxNameScalars) else { return false }
        guard record.notes.unicodeScalars.count <= StoreLimits.maxNoteScalars, !hasControlScalar(record.notes) else { return false }
        if let ingredientId = record.ingredientId, !isContentId(ingredientId) { return false }
        guard record.quantityHundredths >= 1,
              record.quantityHundredths <= record.startingHundredths,
              record.startingHundredths <= StoreLimits.maxQuantityHundredths
        else { return false }
        guard MeasureUnit(rawValue: record.unitRaw) != nil, StorageZone(rawValue: record.zoneRaw) != nil else { return false }
        guard record.expiryDay >= -719_162, record.expiryDay <= 2_932_896 else { return false }
        guard record.addedAt >= 0, record.addedAt <= 253_402_300_799 else { return false }
        return true
    }

    /// I-15 for a stored outcome.
    static func outcomeIsValid(_ record: StoredOutcome) -> Bool {
        guard isUUID(record.id) else { return false }
        guard Outcome(rawValue: record.outcomeRaw) != nil, OutcomeSource(rawValue: record.sourceRaw) != nil else { return false }
        guard isText(record.name, max: StoreLimits.maxNameScalars) else { return false }
        guard record.quantityHundredths >= 1, record.quantityHundredths <= StoreLimits.maxQuantityHundredths else { return false }
        guard MeasureUnit(rawValue: record.unitRaw) != nil, StorageZone(rawValue: record.zoneRaw) != nil else { return false }
        guard record.daysLeftAtEvent >= -3_652_058, record.daysLeftAtEvent <= 3_652_058 else { return false }
        guard record.instant >= 0, record.instant <= 253_402_300_799 else { return false }
        guard record.dayNumber >= -719_162, record.dayNumber <= 2_932_896 else { return false }
        return true
    }

    /// I-18 for a settings record.
    static func settingsIsValid(_ record: StoredSettings) -> Bool {
        (0...1439).contains(record.reminderMinute) && record.revision >= 0
    }

    /// The swaps text of §2: `ingredientId=memberId` pairs joined by `;`, sorted by ingredient id.
    static func swapsText(_ swaps: [String: String]) -> String {
        swaps.keys.sorted().compactMap { key in
            guard let value = swaps[key] else { return nil }
            return "\(key)=\(value)"
        }.joined(separator: ";")
    }

    /// The decoder of the swaps text; nil when it is not the shape of §2 or names an ingredient twice.
    static func swaps(from text: String) -> [String: String]? {
        guard !text.isEmpty else { return [:] }
        var result = [String: String]()
        for pair in text.split(separator: ";", omittingEmptySubsequences: false) {
            let parts = pair.split(separator: "=", omittingEmptySubsequences: false)
            guard parts.count == 2 else { return nil }
            let key = String(parts[0])
            let value = String(parts[1])
            guard isContentId(key), isContentId(value), result[key] == nil else { return nil }
            result[key] = value
        }
        return result
    }
}
