/// The one cleaning of a stored text (DATA-MODEL §5).
public enum FieldText {
    /// Replaces control scalars with spaces, trims spaces from both ends, keeps whole characters while their scalars stay within `max`, then trims spaces from the end again. Idempotent; spaces inside a text are not collapsed.
    public static func clean(_ text: String, max: Int) -> String {
        let replaced = String(String.UnicodeScalarView(text.unicodeScalars.map { scalar in
            (scalar.value <= 0x1F || (0x7F...0x9F).contains(scalar.value)) ? " " : scalar
        }))
        var trimmed = replaced
        while trimmed.hasPrefix(" ") {
            trimmed.removeFirst()
        }
        while trimmed.hasSuffix(" ") {
            trimmed.removeLast()
        }
        var result = ""
        var scalarCount = 0
        for character in trimmed {
            let count = character.unicodeScalars.count
            guard scalarCount + count <= max else {
                break
            }
            result.append(character)
            scalarCount += count
        }
        while result.hasSuffix(" ") {
            result.removeLast()
        }
        return result
    }
}
