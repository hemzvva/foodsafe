/// Whether a cook proposal takes an amount or the presence of a row (B-16).
public enum ProposalKind: String, CaseIterable, Sendable {
    case amount
    case presence
}
