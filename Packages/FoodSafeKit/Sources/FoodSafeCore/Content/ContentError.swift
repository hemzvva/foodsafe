/// The only error of Core (`CORE-API.md` §3.1). Each case names where the content broke an invariant.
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

    /// The name of the case, as the field log writes it (B-26).
    public var code: String {
        switch self {
        case .unreadable: "unreadable"
        case .badId: "badId"
        case .badIngredient: "badIngredient"
        case .badLine: "badLine"
        case .badRecipe: "badRecipe"
        case .badStep: "badStep"
        case .badArtId: "badArtId"
        case .badCluster: "badCluster"
        case .badFactor: "badFactor"
        case .missingFactor: "missingFactor"
        case .badTimer: "badTimer"
        }
    }

    /// The place the error came from, for a test message; never logged.
    public var place: String {
        switch self {
        case .unreadable(let place), .badId(let place), .badIngredient(let place), .badLine(let place),
             .badRecipe(let place), .badStep(let place), .badArtId(let place), .badCluster(let place),
             .badFactor(let place), .missingFactor(let place), .badTimer(let place):
            place
        }
    }
}
