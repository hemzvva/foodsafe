import Foundation
import Testing
@testable import FoodSafeCore

@Suite("T-09 inline content")
struct InlineContentTests {
    @Test("the five inline contents: three decode, two throw missingFactor, all parse")
    func inlineContents() throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        var seen = Set<String>()
        var contents: [Data] = []
        for rule in ["B-08", "B-09"] {
            for vector in try Fixtures.vectors(of: rule) {
                guard let inline = vector.input["content"] else {
                    continue
                }
                let data = try encoder.encode(inline)
                if seen.insert(data.base64EncodedString()).inserted {
                    contents.append(data)
                }
            }
        }
        #expect(contents.count == 5)

        var decoded = 0
        var missingFactor = 0
        for data in contents {
            _ = try ContentBundle.parse(data)
            do {
                _ = try ContentBundle.decode(data)
                decoded += 1
            } catch {
                guard case .missingFactor = error else {
                    Issue.record("an inline content failed with \(error)")
                    continue
                }
                missingFactor += 1
            }
        }
        #expect(decoded == 3)
        #expect(missingFactor == 2)
    }
}
