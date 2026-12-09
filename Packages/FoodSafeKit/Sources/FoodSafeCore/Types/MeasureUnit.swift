import Foundation

/// A unit of an amount, with its kind and its factor to the base unit (B-06).
public enum MeasureUnit: String, CaseIterable, Sendable {
    case g
    case ml
    case l = "L"
    case pcs
    case cloves

    /// The kind that decides which units compare (B-06).
    public var kind: UnitKind {
        switch self {
        case .g:
            return .mass
        case .ml, .l:
            return .volume
        case .pcs:
            return .piece
        case .cloves:
            return .clove
        }
    }

    /// The quantity of this unit in the base unit of its kind.
    public var toBase: Decimal {
        switch self {
        case .l:
            return Decimal(1000)
        case .g, .ml, .pcs, .cloves:
            return Decimal(1)
        }
    }
}
