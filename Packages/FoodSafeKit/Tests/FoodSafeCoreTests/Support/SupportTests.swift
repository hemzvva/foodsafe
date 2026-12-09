import Testing
@testable import FoodSafeCore

@Suite("T-09 Support order and text")
struct SupportTests {
    @Test("SortKey lowercases names and keeps a prefix first")
    func sortKeyLowercasing() {
        #expect(SortKey(lowercasing: "Apple") < SortKey(lowercasing: "banana"))
        #expect(SortKey(lowercasing: "apple") < SortKey(lowercasing: "apples"))
        #expect(!(SortKey(lowercasing: "apple") < SortKey(lowercasing: "apple")))
    }

    @Test("SortKey verbatim compares scalar values")
    func sortKeyVerbatim() {
        #expect(SortKey(verbatim: "A") < SortKey(verbatim: "a"))
        #expect(SortKey(verbatim: "a") < SortKey(verbatim: "b"))
    }

    @Test("TextSupport trims only the four query scalars")
    func trimming() {
        #expect(TextSupport.trimmed(" \tMilk\n\r", scalars: Policy.queryTrim) == "Milk")
        #expect(TextSupport.trimmed("\u{00A0}Milk\u{00A0}", scalars: Policy.queryTrim) == "\u{00A0}Milk\u{00A0}")
    }

    @Test("TextSupport counts and cuts Unicode scalars")
    func scalars() {
        #expect(TextSupport.cut("Milk", scalars: 2) == "Mi")
        #expect(TextSupport.cut("Milk", scalars: 0) == "")
        #expect(TextSupport.cut("Milk", scalars: 9) == "Milk")
        #expect(TextSupport.scalarCount("é") == 1)
        #expect(TextSupport.scalarCount("e\u{0301}") == 2)
    }
}
