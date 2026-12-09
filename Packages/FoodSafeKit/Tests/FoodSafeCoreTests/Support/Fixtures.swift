import Foundation
import Testing
@testable import FoodSafeCore

/// One case of `rules-vectors.json` (TESTING §3.1).
struct Vector: Sendable {
    let rule: String
    let name: String
    let input: JSONValue
    let expected: JSONValue
    let fileToday: CalendarDay

    var label: String {
        "\(rule) \(name)"
    }

    /// A day of `input`, or the file's fixed day when the vector has none.
    func day(_ key: String) throws -> CalendarDay {
        guard let value = input[key] else {
            return fileToday
        }
        return try Fixtures.day(value)
    }

    /// The vector's inline content, or `c1.json` when it has none.
    func content() throws -> ContentBundle {
        try Fixtures.content(input["content"])
    }

    /// The rows of the named kitchen.
    func kitchenRows(_ content: ContentBundle) throws -> [Row] {
        guard let value = input["kitchen"] else {
            throw VectorError("\(label): no kitchen")
        }
        return try Fixtures.kitchen(named: value.string(), content: content)
    }

    /// An inline list of rows under `key`.
    func rows(_ key: String = "rows", content: ContentBundle) throws -> [Row] {
        guard let value = input[key] else {
            throw VectorError("\(label): no \(key)")
        }
        return try value.array().map { try Fixtures.row($0, content: content) }
    }
}

extension Vector: CustomTestStringConvertible {
    var testDescription: String {
        label
    }
}

/// Loads the kit fixtures from the test bundle (CORE-API §5).
enum Fixtures {
    static let fixedToday = "2026-04-18"

    static func data(_ name: String) throws -> Data {
        guard let url = Bundle.module.url(forResource: name, withExtension: "json") else {
            throw VectorError("\(name).json is not in the test bundle")
        }
        return try Data(contentsOf: url)
    }

    static func day(_ value: JSONValue) throws -> CalendarDay {
        let text = try value.string()
        guard let day = CalendarDay(iso: text) else {
            throw VectorError("not a day: \(text)")
        }
        return day
    }

    static func vectorsFile() throws -> VectorsFile {
        try JSONDecoder().decode(VectorsFile.self, from: data("rules-vectors"))
    }

    static func schema() throws -> Int {
        try vectorsFile().schema
    }

    static func fileToday() throws -> CalendarDay {
        try day(.string(try vectorsFile().today))
    }

    static func ruleIds() throws -> Set<String> {
        Set(try vectorsFile().rules.keys)
    }

    static func vectors(of rule: String) throws -> [Vector] {
        let file = try vectorsFile()
        let today = try day(.string(file.today))
        guard let records = file.rules[rule] else {
            throw VectorError("no vectors for \(rule)")
        }
        return records.map { record in
            Vector(
                rule: rule,
                name: record.name,
                input: record.input,
                expected: record.expected,
                fileToday: today
            )
        }
    }

    static func content(_ inline: JSONValue?) throws -> ContentBundle {
        if let inline {
            return try ContentBundle.parse(try JSONEncoder().encode(inline))
        }
        return try ContentBundle.decode(try data("c1"))
    }

    static func kitchen(named name: String, content: ContentBundle) throws -> [Row] {
        // The B-17 vector `empty kitchen` names EMPTY, which the oracle builds
        // as an empty list and the fixture therefore does not write.
        if name == "EMPTY" {
            return []
        }
        let file = try JSONDecoder().decode(KitchensFile.self, from: data("kitchens"))
        guard let records = file.kitchens[name] else {
            throw VectorError("no kitchen \(name)")
        }
        return try records.map { try row($0, content: content) }
    }

    static func row(_ value: JSONValue, content: ContentBundle) throws -> Row {
        let record = try JSONDecoder().decode(RowRecord.self, from: JSONEncoder().encode(value))
        return try row(record, content: content)
    }

    private static func row(_ record: RowRecord, content: ContentBundle) throws -> Row {
        guard let expiry = CalendarDay(iso: record.expiryDate) else {
            throw VectorError("not a day: \(record.expiryDate)")
        }
        guard let quantity = DecimalSupport.parseDecimal(record.quantity) else {
            throw VectorError("not a decimal: \(record.quantity)")
        }
        guard let starting = DecimalSupport.parseDecimal(record.startingQuantity) else {
            throw VectorError("not a decimal: \(record.startingQuantity)")
        }
        guard let unit = MeasureUnit(rawValue: record.unit) else {
            throw VectorError("not a unit: \(record.unit)")
        }
        guard let zone = StorageZone(rawValue: record.zone) else {
            throw VectorError("not a zone: \(record.zone)")
        }
        let name: String
        if let ingredientId = record.ingredientId {
            guard let ingredient = content.ingredient(ingredientId) else {
                throw VectorError("no catalog ingredient \(ingredientId)")
            }
            name = ingredient.name
        } else if let customName = record.customName {
            name = customName
        } else {
            throw VectorError("a row with no ingredient and no customName")
        }
        return Row(
            id: record.id,
            ingredientId: record.ingredientId,
            name: name,
            quantity: quantity,
            startingQuantity: starting,
            unit: unit,
            zone: zone,
            expiry: expiry,
            addedAt: try epoch(from: record.addedAt),
            isEstimate: record.expiryIsEstimate
        )
    }

    /// Epoch seconds of `YYYY-MM-DDTHH:MM:SSZ`, by integer arithmetic only (TESTING §3.2).
    static func epoch(from text: String) throws -> Int {
        let scalars = Array(text.unicodeScalars)
        guard scalars.count >= 19 else {
            throw VectorError("not an instant: \(text)")
        }
        let dayText = String(String.UnicodeScalarView(scalars[0..<10]))
        guard let day = CalendarDay(iso: dayText) else {
            throw VectorError("not a day: \(dayText)")
        }
        guard scalars[10].value == 84 else {
            throw VectorError("not an instant: \(text)")
        }
        func twoDigits(_ start: Int) throws -> Int {
            let first = scalars[start].value
            let second = scalars[start + 1].value
            guard first >= 48, first <= 57, second >= 48, second <= 57 else {
                throw VectorError("not an instant: \(text)")
            }
            return Int(first - 48) * 10 + Int(second - 48)
        }
        let hour = try twoDigits(11)
        guard scalars[13].value == 58 else {
            throw VectorError("not an instant: \(text)")
        }
        let minute = try twoDigits(14)
        guard scalars[16].value == 58 else {
            throw VectorError("not an instant: \(text)")
        }
        let second = try twoDigits(17)
        return day.dayNumber * 86400 + hour * 3600 + minute * 60 + second
    }
}

struct VectorsFile: Decodable {
    let schema: Int
    let today: String
    let rules: [String: [VectorRecord]]
}

struct VectorRecord: Decodable {
    let name: String
    let input: JSONValue
    let expected: JSONValue
}

private struct KitchensFile: Decodable {
    let kitchens: [String: [RowRecord]]
}

private struct RowRecord: Decodable {
    let id: String
    let ingredientId: String?
    let customName: String?
    let quantity: String
    let startingQuantity: String
    let unit: String
    let zone: String
    let expiryDate: String
    let expiryIsEstimate: Bool
    let addedAt: String
}
