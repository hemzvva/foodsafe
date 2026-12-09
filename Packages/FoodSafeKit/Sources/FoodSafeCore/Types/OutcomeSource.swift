/// What removed a row: a confirmed cook or a manual action (B-18).
public enum OutcomeSource: String, CaseIterable, Sendable {
    case cook
    case manual
}
