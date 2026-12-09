/// The scalar order that every total order of Core ends with (C-7).
public struct SortKey: Sendable, Hashable, Comparable {
    private let scalars: [Unicode.Scalar]

    /// The scalars of the lower-cased text, for names and titles.
    public init(lowercasing text: String) {
        scalars = Array(text.lowercased().unicodeScalars)
    }

    /// The scalars of the text as written, for ids.
    public init(verbatim text: String) {
        scalars = Array(text.unicodeScalars)
    }

    public static func < (lhs: SortKey, rhs: SortKey) -> Bool {
        lhs.scalars.lexicographicallyPrecedes(rhs.scalars)
    }
}
