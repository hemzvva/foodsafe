import FoodSafeCore

/// One stock row with its note, as Data returns it (DATA-MODEL §3).
public struct StockRecord: Sendable, Equatable, Identifiable {
    public let row: Row
    public let notes: String

    public init(row: Row, notes: String) {
        self.row = row
        self.notes = notes
    }

    public var id: String {
        row.id
    }
}
