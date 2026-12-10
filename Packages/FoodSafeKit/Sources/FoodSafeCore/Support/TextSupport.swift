/// A total order on text by Unicode scalar value (`CORE-API.md` C-7).
public struct SortKey: Sendable, Hashable, Comparable {
    public let scalars: [UInt32]

    /// The scalars of the lower-cased text, for names and titles.
    public init(lowercasing text: String) {
        scalars = text.lowercased().unicodeScalars.map(\.value)
    }

    /// The scalars of the text as it is, for ids.
    public init(verbatim text: String) {
        scalars = text.unicodeScalars.map(\.value)
    }

    public static func < (lhs: SortKey, rhs: SortKey) -> Bool {
        let shared = min(lhs.scalars.count, rhs.scalars.count)
        var index = 0
        while index < shared {
            if lhs.scalars[index] != rhs.scalars[index] {
                return lhs.scalars[index] < rhs.scalars[index]
            }
            index += 1
        }
        return lhs.scalars.count < rhs.scalars.count
    }
}

/// Text handling on Unicode scalars, never on grapheme clusters (`CORE-API.md` C-5).
enum TextSupport {
    static func scalarCount(_ text: String) -> Int {
        text.unicodeScalars.count
    }

    /// Removes the scalars of `set` from both ends.
    static func trimmed(_ text: String, scalars set: [Unicode.Scalar]) -> String {
        let scalars = Array(text.unicodeScalars)
        var start = 0
        var end = scalars.count
        while start < end && set.contains(scalars[start]) { start += 1 }
        while end > start && set.contains(scalars[end - 1]) { end -= 1 }
        return String(String.UnicodeScalarView(scalars[start..<end]))
    }

    /// The first `count` scalars.
    static func cut(_ text: String, scalars count: Int) -> String {
        let all = Array(text.unicodeScalars)
        guard all.count > count else { return text }
        return String(String.UnicodeScalarView(all[0..<max(0, count)]))
    }
}
