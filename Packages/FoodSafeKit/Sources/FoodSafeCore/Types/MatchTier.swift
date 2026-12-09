/// The tier of a recipe against the stock; `nil` for a recipe in no tier (B-08).
public enum MatchTier: String, CaseIterable, Sendable {
    case readyNow
    case almostReady
    case smartSwap
}
