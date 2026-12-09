/// What a recipe line shows on a suggestion (B-08).
public enum ShownState: String, CaseIterable, Sendable {
    case have
    case swap
    case missing
    case missingOptional
}
