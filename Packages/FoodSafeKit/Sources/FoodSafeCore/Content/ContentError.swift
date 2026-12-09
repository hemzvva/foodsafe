/// The only error type of Core (C-11).
public enum ContentError: Error, Equatable, Sendable {
    case unreadable(String)
    case badId(String)
    case badIngredient(String)
    case badLine(String)
    case badRecipe(String)
    case badStep(String)
    case badArtId(String)
    case badCluster(String)
    case badFactor(String)
    case missingFactor(String)
    case badTimer(String)

    /// The case name, as the event log writes it (B-26).
    public var code: String {
        switch self {
        case .unreadable:
            return "unreadable"
        case .badId:
            return "badId"
        case .badIngredient:
            return "badIngredient"
        case .badLine:
            return "badLine"
        case .badRecipe:
            return "badRecipe"
        case .badStep:
            return "badStep"
        case .badArtId:
            return "badArtId"
        case .badCluster:
            return "badCluster"
        case .badFactor:
            return "badFactor"
        case .missingFactor:
            return "missingFactor"
        case .badTimer:
            return "badTimer"
        }
    }
}
