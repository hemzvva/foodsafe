/// The one place that trims a query and limits a text by Unicode scalars (C-5).
enum TextSupport {
    /// Removes the given scalars from both ends and nothing else.
    static func trimmed(_ text: String, scalars: [Unicode.Scalar]) -> String {
        let unwanted = Set(scalars)
        let view = Array(text.unicodeScalars)
        var start = 0
        var end = view.count
        while start < end, unwanted.contains(view[start]) {
            start += 1
        }
        while end > start, unwanted.contains(view[end - 1]) {
            end -= 1
        }
        return String(String.UnicodeScalarView(view[start..<end]))
    }

    /// Keeps the first `count` scalars.
    static func cut(_ text: String, scalars count: Int) -> String {
        let view = Array(text.unicodeScalars)
        let kept = min(max(count, 0), view.count)
        return String(String.UnicodeScalarView(view[0..<kept]))
    }

    static func scalarCount(_ text: String) -> Int {
        text.unicodeScalars.count
    }
}
