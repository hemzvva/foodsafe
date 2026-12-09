/// Why a row left the stock by hand (B-18, DATA-MODEL §6).
public enum RemovalKind: String, Sendable, CaseIterable {
    case usedUp
    case thrownAway
    case delete
}

/// A removed row and the outcome it wrote, kept for Undo (DATA-MODEL §3).
public struct Removal: Sendable, Equatable {
    public let record: StockRecord
    public let outcomeId: String?

    public init(record: StockRecord, outcomeId: String?) {
        self.record = record
        self.outcomeId = outcomeId
    }
}
