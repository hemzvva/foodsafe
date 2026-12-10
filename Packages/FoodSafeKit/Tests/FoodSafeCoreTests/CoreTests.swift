import Foundation
import Testing
@testable import FoodSafeCore

// MARK: - Policy

struct PolicyTests {
    @Test("T-09 every constant of Policy equals its row of the policy table")
    func policyTable() {
        #expect(Policy.expiringSoonCardMaxDays == 1)
        #expect(Policy.alertMaxDays == 2)
        #expect(Policy.soonBadgeMaxDays == 3)
        #expect(Policy.kMissing == 1)
        #expect(Policy.digestDays == 14)
        #expect(Policy.defaultReminderMinute == 1080)
        #expect(Policy.timerExtendSeconds == 60)
        #expect(Policy.sessionIdleSeconds == 21600)
        #expect(Policy.alarmSyncToleranceSeconds == 1)
        #expect(Policy.reportAttachmentMaxBytes == 262144)
        #expect(Policy.reportEventLines == 40)
        #expect(Policy.reportNoteMax == 500)
        #expect(Policy.reportFactMax == 60)
        #expect(Policy.logMaxLines == 200)
        #expect(Policy.eventDetailMax == 64)
        #expect(Policy.queryTrim == [" ", "\t", "\n", "\r"])
    }
}

// MARK: - CalendarDay

struct CalendarDayTests {
    @Test("T-09 the day numbers of CORE-API §6")
    func dayNumbers() throws {
        let table: [(String, Int)] = [
            ("0001-01-01", -719162), ("1900-03-01", -25508), ("1969-12-31", -1), ("1970-01-01", 0),
            ("2000-02-29", 11016), ("2000-03-01", 11017), ("2024-02-29", 19782), ("2026-04-18", 20561),
            ("2100-03-01", 47541), ("9999-12-31", 2932896),
        ]
        for (iso, number) in table {
            let day = try #require(CalendarDay(iso: iso), "\(iso)")
            #expect(day.dayNumber == number, "\(iso): got dayNumber \(day.dayNumber), want \(number)")
            #expect(CalendarDay(dayNumber: number).iso == iso, "\(iso) round trip: got \(CalendarDay(dayNumber: number).iso)")
        }
    }

    @Test("T-09 the dates that CalendarDay refuses")
    func refusedDates() {
        let refused = [
            "2026-02-29", "2100-02-29", "2026-13-01", "2026-00-10", "2026-4-18", "2026/04/18",
            "20260418", " 2026-04-18", "0000-01-01", "2026-04-18 ", "٢٠٢٦-٠٤-١٨",
        ]
        for text in refused {
            #expect(CalendarDay(iso: text) == nil, "\(text)")
        }
    }

    @Test("T-09 adding days across a month, a leap day and a century")
    func addingDays() throws {
        #expect(try #require(CalendarDay(iso: "2026-12-31")).adding(days: 1).iso == "2027-01-01")
        #expect(try #require(CalendarDay(iso: "2024-02-28")).adding(days: 1).iso == "2024-02-29")
        #expect(try #require(CalendarDay(iso: "2100-02-28")).adding(days: 1).iso == "2100-03-01")
        #expect(CalendarDay(dayNumber: 0).adding(days: Int.max).dayNumber == CalendarDay.last.dayNumber)
        #expect(CalendarDay(dayNumber: 0).adding(days: Int.min).dayNumber == CalendarDay.first.dayNumber)
        #expect(CalendarDay.first.iso == "0001-01-01")
        #expect(CalendarDay.last.iso == "9999-12-31")
    }
}

// MARK: - DecimalSupport

struct DecimalTests {
    @Test("T-09 parseDecimal accepts digits and up to six decimals")
    func parseAccepts() {
        for text in ["0", "12", "0.5", "7.250000", "500", "0.000001"] {
            #expect(DecimalSupport.parseDecimal(text) != nil, "\(text)")
        }
    }

    @Test("T-09 parseDecimal refuses every other shape")
    func parseRefuses() {
        for text in ["", ".5", "5.", "1e3", "-1", "+1", "1,5", "12abc", " 1", "1.1234567", "١٢"] {
            #expect(DecimalSupport.parseDecimal(text) == nil, "\(text)")
        }
    }

    @Test("T-09 roundHalfUp and scaledInt")
    func rounding() {
        #expect(DecimalSupport.roundHalfUp(Decimal(5) / Decimal(2), scale: 0) == 3)
        #expect(DecimalSupport.roundHalfUp(Decimal(1) / Decimal(8), scale: 2) == Decimal(13) / Decimal(100))
        #expect(DecimalSupport.roundHalfUp(Decimal(12499) / Decimal(100000), scale: 2) == Decimal(12) / Decimal(100))
        #expect(DecimalSupport.scaledInt(Decimal(1_000_000_000_000_001), scale: 0) == nil)
        #expect(DecimalSupport.scaledInt(Decimal(1000), scale: 0) == 1000)
        #expect(DecimalSupport.ratio(1, 2) == Decimal(1) / Decimal(2))
        #expect(DecimalSupport.ratio(1, 0) == 0)
    }
}

// MARK: - Content

struct ContentTests {
    @Test("T-09 c1.json decodes with every invariant")
    func c1Decodes() throws {
        let content = try Fixtures.c1
        #expect(content.ingredients.count == 21)
        #expect(content.recipes.count == 4)
        #expect(content.clusters.count == 1)
        #expect(content.recipe("tomato-pasta")?.lines.count == 7)
        #expect(content.clusterMembers(of: "chicken") == ["chicken", "lentil"])
        #expect(content.recipe("missing") == nil)
        #expect(content.ingredient("missing") == nil)
    }

    @Test("T-09 each invariant of §3.1 gives its error when c1.json is changed in one place")
    func invariants() throws {
        for (label, change, expected) in changes {
            var raw = try Fixtures.c1JSON()
            change(&raw)
            let data = try JSONSerialization.data(withJSONObject: raw, options: [.sortedKeys])
            do {
                _ = try ContentBundle.decode(data)
                Issue.record("\(label): no error")
            } catch let error {
                #expect(error.code == expected, "\(label): \(error.code)")
            }
        }
    }

    @Test("T-09 text that is not JSON, a missing field and a bad decimal are unreadable")
    func unreadable() {
        for data in [Data("not json".utf8), Data("{}".utf8), Data("{\"catalog\":[]}".utf8)] {
            do {
                _ = try ContentBundle.decode(data)
                Issue.record("no error")
            } catch let error {
                #expect(error.code == "unreadable")
            }
        }
    }

    @Test("T-09 the two inline contents without factors fail decode and load with parse")
    func inlineContents() throws {
        var withFactors = 0
        var withoutFactors = 0
        for (rule, list) in Fixtures.vectors {
            _ = rule
            for vector in list {
                guard let inline = vector.input["content"] else { continue }
                let data = try JSONEncoder().encode(inline)
                let parsed = try ContentBundle.parse(data)
                do {
                    _ = try ContentBundle.decode(data)
                    withFactors += 1
                    #expect(!parsed.ingredients.isEmpty)
                } catch let error {
                    #expect(error.code == "missingFactor")
                    withoutFactors += 1
                }
            }
        }
        #expect(withFactors > 0, "an inline content with factors")
        #expect(withoutFactors > 0, "an inline content without factors")
    }

    @Test("T-09 an unknown key is ignored by the decoder")
    func unknownKey() throws {
        var raw = try Fixtures.c1JSON()
        raw["surprise"] = 1
        let data = try JSONSerialization.data(withJSONObject: raw, options: [])
        let decoded = try? ContentBundle.decode(data)
        #expect(decoded != nil)
    }

    private var changes: [(String, (inout [String: Any]) -> Void, String)] {
        func catalogChange(_ index: Int, _ key: String, _ value: Any) -> (inout [String: Any]) -> Void {
            { raw in
                var items = Self.catalog(&raw)
                items[index][key] = value
                raw["catalog"] = items
            }
        }
        func recipeChange(_ index: Int, _ key: String, _ value: Any) -> (inout [String: Any]) -> Void {
            { raw in
                var items = Self.recipe(&raw)
                items[index][key] = value
                raw["recipes"] = items
            }
        }
        func lineChange(_ index: Int, _ key: String, _ value: Any) -> (inout [String: Any]) -> Void {
            { raw in
                var recipes = Self.recipe(&raw)
                var lines = recipes[0]["ingredients"] as? [[String: Any]] ?? []
                lines[index][key] = value
                recipes[0]["ingredients"] = lines
                raw["recipes"] = recipes
            }
        }
        func stepChange(_ index: Int, _ key: String, _ value: Any) -> (inout [String: Any]) -> Void {
            { raw in
                var recipes = Self.recipe(&raw)
                var steps = recipes[0]["steps"] as? [[String: Any]] ?? []
                steps[index][key] = value
                recipes[0]["steps"] = steps
                raw["recipes"] = recipes
            }
        }
        return [
            ("I-01 an id with a capital", catalogChange(0, "id", "Tomato"), "badId"),
            ("I-01 two ingredients with one id", catalogChange(1, "id", "tomato"), "badId"),
            ("I-02 an empty name", catalogChange(0, "name", "  "), "badIngredient"),
            ("I-02 a shelf life of 0", catalogChange(0, "typicalShelfDays", 0), "badIngredient"),
            ("I-02 a default quantity of 0", catalogChange(0, "defaultQuantity", "0"), "badIngredient"),
            ("I-02 three decimals", catalogChange(0, "defaultQuantity", "1.234"), "badIngredient"),
            ("I-02 a cluster that does not exist", catalogChange(0, "clusterId", "nowhere"), "badIngredient"),
            ("I-03 a line of an unknown ingredient", lineChange(0, "ingredientId", "nowhere"), "badLine"),
            ("I-03 an amount of 0", lineChange(0, "amount", "0"), "badLine"),
            ("I-03 two lines of one ingredient", lineChange(1, "ingredientId", "pasta"), "badLine"),
            ("I-04 a base of 0", recipeChange(0, "baseServings", 0), "badRecipe"),
            ("I-04 no step", recipeChange(0, "steps", [Any]()), "badRecipe"),
            ("I-05 an empty instruction", stepChange(0, "instruction", " "), "badStep"),
            ("I-05 a timed step of 0 seconds", stepChange(1, "timerSeconds", 0), "badStep"),
            ("I-19 a timer of an hour and a second", stepChange(1, "timerSeconds", 3601), "badTimer"),
            ("I-06 an art id without a dot", recipeChange(0, "heroArtId", "recipe"), "badArtId"),
            ("I-07 a cluster of one member", { raw in
                var clusters = raw["swapClusters"] as? [[String: Any]] ?? []
                clusters[0]["memberIds"] = ["chicken"]
                raw["swapClusters"] = clusters
            }, "badCluster"),
            ("I-09 a factor that joins a member to itself", { raw in
                raw["swapFactors"] = [["fromId": "chicken", "fromUnit": "g", "toId": "chicken", "toUnit": "g", "toAmountPerFromUnit": "1"]]
            }, "badFactor"),
        ]
    }

    private static func catalog(_ raw: inout [String: Any]) -> [[String: Any]] {
        raw["catalog"] as? [[String: Any]] ?? []
    }

    private static func recipe(_ raw: inout [String: Any]) -> [[String: Any]] {
        raw["recipes"] as? [[String: Any]] ?? []
    }

    private static func recipeLine(_ raw: inout [String: Any]) -> [[String: Any]] {
        recipe(&raw)[0]["ingredients"] as? [[String: Any]] ?? []
    }

    private static func step(_ raw: inout [String: Any]) -> [[String: Any]] {
        recipe(&raw)[0]["steps"] as? [[String: Any]] ?? []
    }
}
