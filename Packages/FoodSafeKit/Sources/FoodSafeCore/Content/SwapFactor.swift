import Foundation

/// The content's conversion between two unit kinds for two cluster members (B-10).
public struct SwapFactor: Sendable, Equatable {
    public let fromId: String
    public let fromUnit: MeasureUnit
    public let toId: String
    public let toUnit: MeasureUnit
    public let amountPerFromUnit: Decimal

    public init(
        fromId: String,
        fromUnit: MeasureUnit,
        toId: String,
        toUnit: MeasureUnit,
        amountPerFromUnit: Decimal
    ) {
        self.fromId = fromId
        self.fromUnit = fromUnit
        self.toId = toId
        self.toUnit = toUnit
        self.amountPerFromUnit = amountPerFromUnit
    }
}
