import Foundation
@testable import FoodSafeCore

/// One vector of `rules-vectors.json`.
struct Vector: Sendable {
    let rule: String
    let name: String
    let input: JSONValue
    let expected: JSONValue
    let fileToday: CalendarDay

    var label: String { "\(rule) \(name)" }

    func day(_ key: String) throws -> CalendarDay {
        try day(key, in: input)
    }

    func day(_ key: String, in value: JSONValue) throws -> CalendarDay {
        guard let raw = try value.optionalString(key) else { return fileToday }
        guard let day = CalendarDay(iso: raw) else { throw VectorError.wrongType("day", .string(raw)) }
        return day
    }

    /// The `today` of the vector, or the date of the file.
    var today: CalendarDay {
        get throws { try day("today") }
    }

    func recipe(in content: ContentBundle) throws -> Recipe {
        let recipeId = try input.required("recipeId").string()
        guard let recipe = content.recipe(recipeId) else { throw VectorError.missingKey("recipe \(recipeId)") }
        return recipe
    }

    /// The content of the vector: its own when it has one, else `c1.json`.
    /// An inline content is parsed without the invariants (`TESTING.md` §3.2):
    /// two of them break I-10 on purpose, to test a member without a factor.
    func content() throws -> ContentBundle {
        if let inline = input["content"] {
            return try Fixtures.bundle(from: inline, validating: false)
        }
        return try Fixtures.c1
    }

    /// The content of the vector, parsed without the invariants (the two inline contents that break I-10 on purpose).
    func parsedContent() throws -> ContentBundle {
        if let inline = input["content"] {
            return try Fixtures.bundle(from: inline, validating: false)
        }
        return try Fixtures.c1
    }

    /// The rows of the vector: its own when it has them, else the rows of its kitchen.
    func rows() throws -> [Row] {
        if let inline = input["rows"] {
            return try Fixtures.rows(from: inline, today: fileToday, content: try content())
        }
        let kitchen = try input.optionalString("kitchen") ?? "EMPTY"
        return try Fixtures.kitchen(kitchen, content: try content())
    }
}

/// The fixture files of `03-ENGINEERING/fixtures/`, copied into the test bundle byte for byte.
enum Fixtures {
    /// Every vector of the file, by rule id.
    static let vectors: [String: [Vector]] = loadVectors()

    static func vectors(of rule: String) throws -> [Vector] {
        vectors[rule] ?? []
    }

    private static func loadVectors() -> [String: [Vector]] {
        guard let data = try? Data(contentsOf: root().appending(path: "rules-vectors.json")),
              let file = try? JSONDecoder().decode(VectorFile.self, from: data),
              file.schema == 1,
              let today = CalendarDay(iso: file.today)
        else { return [:] }
        var result = [String: [Vector]]()
        for (rule, list) in file.rules {
            result[rule] = list.map { entry in
                Vector(rule: rule, name: entry.name, input: entry.input, expected: entry.expected, fileToday: today)
            }
        }
        return result
    }

    /// `c1.json` as a mutable JSON object, for the invariant tests.
    static func c1JSON() throws -> [String: Any] {
        let data = try Data(contentsOf: try root().appending(path: "c1.json"))
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw VectorError.missingKey("c1.json as an object")
        }
        return object
    }

    /// `c1.json`, read with `ContentBundle.decode`.
    static var c1: ContentBundle {
        get throws {
            let data = try Data(contentsOf: try root().appending(path: "c1.json"))
            return try ContentBundle.decode(data)
        }
    }

    /// The kitchens of `kitchens.json`, built once.
    static var kitchens: [String: [Row]] {
        get throws {
            let content = try c1
            let data = try Data(contentsOf: try root().appending(path: "kitchens.json"))
            let file = try JSONDecoder().decode(KitchenFile.self, from: data)
            let today = CalendarDay(iso: file.today) ?? .first
            var result = [String: [Row]]()
            for (name, entries) in file.kitchens {
                result[name] = try entries.map { try row(from: $0, today: today, content: content) }
            }
            return result
        }
    }

    static func kitchen(_ name: String, content: ContentBundle) throws -> [Row] {
        guard name != "EMPTY" else { return [] }
        let all = try kitchens
        guard let rows = all[name] else { throw VectorError.missingKey("kitchen \(name)") }
        return rows
    }

    /// Builds rows from a JSON list of stored rows (`TESTING.md` §3.2).
    static func rows(from value: JSONValue, today: CalendarDay, content: ContentBundle) throws -> [Row] {
        var result = [Row]()
        for entry in try value.array() {
            result.append(try row(from: entry, today: today, content: content))
        }
        return result
    }

    static func row(from entry: JSONValue, today: CalendarDay, content: ContentBundle) throws -> Row {
        let id = try entry.required("id").string()
        let ingredientId = try entry.optionalString("ingredientId")
        var name = try entry.optionalString("customName") ?? ""
        if let ingredientId, let ingredient = content.ingredient(ingredientId) {
            name = ingredient.name
        }
        guard let quantity = DecimalSupport.parseDecimal(try entry.required("quantity").string()) else {
            throw VectorError.missingKey("quantity")
        }
        guard let starting = DecimalSupport.parseDecimal(try entry.required("startingQuantity").string()) else {
            throw VectorError.missingKey("startingQuantity")
        }
        guard let unit = MeasureUnit(rawValue: try entry.required("unit").string()) else {
            throw VectorError.missingKey("unit")
        }
        guard let zone = StorageZone(rawValue: try entry.required("zone").string()) else {
            throw VectorError.missingKey("zone")
        }
        let expiryText = try entry.required("expiryDate").string()
        guard let expiry = CalendarDay(iso: expiryText) else { throw VectorError.missingKey("expiryDate") }
        let estimateValue = entry["expiryIsEstimate"]
        let isEstimate = (try? estimateValue?.bool()) ?? false
        let addedAt = try epochSeconds(of: try entry.required("addedAt").string())
        return Row(
            id: id,
            ingredientId: ingredientId,
            name: name,
            quantity: quantity,
            startingQuantity: starting,
            unit: unit,
            zone: zone,
            expiry: expiry,
            addedAt: addedAt,
            isEstimate: isEstimate
        )
    }

    /// A UTC instant such as `2026-04-10T08:01:00Z`, by integer arithmetic on the day number (`TESTING.md` §3.2).
    static func epochSeconds(of text: String) throws -> Int {
        let characters = Array(text)
        guard characters.count >= 10 else { throw VectorError.missingKey("instant") }
        let dayText = String(characters[0..<10])
        guard let day = CalendarDay(iso: dayText) else { throw VectorError.missingKey("instant") }
        var seconds = day.dayNumber * 86400
        if characters.count >= 19, characters[10] == "T" {
            let hour = digits(characters, 11, 13)
            let minute = digits(characters, 14, 16)
            let second = digits(characters, 17, 19)
            guard let hour, let minute, let second else { throw VectorError.missingKey("instant") }
            seconds += hour * 3600 + minute * 60 + second
        }
        return seconds
    }

    static func digits(_ characters: [Character], _ start: Int, _ end: Int) -> Int? {
        var value = 0
        var index = start
        while index < end {
            guard index < characters.count, let digit = characters[index].wholeNumberValue else { return nil }
            value = value * 10 + digit
            index += 1
        }
        return value
    }

    /// Builds a content from its JSON, through `decode` when the invariants must hold and through `parse` otherwise.
    static func bundle(from value: JSONValue, validating: Bool) throws -> ContentBundle {
        let encoder = JSONEncoder()
        let data: Data
        do {
            data = try encoder.encode(value)
        } catch {
            throw VectorError.missingKey("content")
        }
        do {
            return validating ? try ContentBundle.decode(data) : try ContentBundle.parse(data)
        } catch let error {
            throw VectorError.missingKey("content \(error.code) at \(error.place)")
        }
    }

    static func root() throws -> URL {
        guard let url = Bundle.module.url(forResource: "Fixtures", withExtension: nil) else {
            throw VectorError.missingKey("the Fixtures folder of the test bundle")
        }
        return url
    }

    private struct VectorFile: Decodable {
        let schema: Int
        let today: String
        let rules: [String: [Entry]]

        struct Entry: Decodable {
            let name: String
            let input: JSONValue
            let expected: JSONValue
        }
    }

    private struct KitchenFile: Decodable {
        let today: String
        let kitchens: [String: [JSONValue]]
    }
}
