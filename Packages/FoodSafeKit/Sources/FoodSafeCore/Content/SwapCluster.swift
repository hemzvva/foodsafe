/// Ingredients that may stand in for each other, in authored order (CORE-API §3).
public struct SwapCluster: Sendable, Equatable {
    public let id: String
    public let memberIds: [String]
    public let reasons: [String]

    public init(id: String, memberIds: [String], reasons: [String]) {
        self.id = id
        self.memberIds = memberIds
        self.reasons = reasons
    }
}
