/// The limits of the stored data (DATA-MODEL §5); a test lists the same numbers as literals.
public enum StoreLimits {
    /// I-14: at most this many rows are stored.
    public static let maxRows = 500
    /// I-11, I-15: a name has at most this many scalars.
    public static let maxNameScalars = 60
    /// I-11: a note has at most this many scalars.
    public static let maxNoteScalars = 200
    /// I-12, I-15: a quantity has at most this many hundredths (99,999.99).
    public static let maxQuantityHundredths = 9_999_999
    /// I-16: a session serves at most this many people.
    public static let maxServings = 12
    /// I-17: a timer's `endsAt` may differ from `startedAt + duration` by at most this much.
    public static let timerSumTolerance = 0.001
}
