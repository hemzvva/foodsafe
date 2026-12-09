/// The swaps of a session as one stored text (DATA-MODEL §2): pairs `ingredientId=memberId` joined by `;`, sorted by ingredient id in scalar order, empty when there are none.
public enum SwapsText {
    /// The text of a swaps dictionary, sorted by ingredient id in scalar order.
    public static func encode(_ swaps: [String: String]) -> String {
        swaps.keys
            .sorted(by: scalarLess)
            .map { "\($0)=\(swaps[$0] ?? "")" }
            .joined(separator: ";")
    }

    /// The dictionary of a swaps text, or `nil` when the text is not of the shape of §2: a bad pair, an ingredient twice, or pairs out of order.
    public static func decode(_ text: String) -> [String: String]? {
        guard !text.isEmpty else {
            return [:]
        }
        var result: [String: String] = [:]
        var previous: String?
        for pair in text.split(separator: ";", omittingEmptySubsequences: false) {
            let parts = pair.split(separator: "=", omittingEmptySubsequences: false)
            guard parts.count == 2, !parts[0].isEmpty, !parts[1].isEmpty else {
                return nil
            }
            let ingredientId = String(parts[0])
            let memberId = String(parts[1])
            if let previous, !scalarLess(previous, ingredientId) {
                return nil
            }
            previous = ingredientId
            result[ingredientId] = memberId
        }
        return result
    }

    /// Whether the first text is below the second, scalar by scalar.
    static func scalarLess(_ first: String, _ second: String) -> Bool {
        let firstScalars = Array(first.unicodeScalars)
        let secondScalars = Array(second.unicodeScalars)
        for index in 0..<min(firstScalars.count, secondScalars.count) where firstScalars[index] != secondScalars[index] {
            return firstScalars[index].value < secondScalars[index].value
        }
        return firstScalars.count < secondScalars.count
    }
}
