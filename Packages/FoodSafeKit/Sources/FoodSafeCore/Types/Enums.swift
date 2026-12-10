import Foundation

/// The closed list of units (`CORE-API.md` §2.3). The raw value is the text the vectors and the stored data use.
public enum MeasureUnit: String, CaseIterable, Sendable {
    case g
    case ml
    case l = "L"
    case pcs
    case cloves

    /// B-06: the kind of the unit. Two units are comparable when their kinds are equal.
    public var kind: UnitKind {
        switch self {
        case .g: .mass
        case .ml, .l: .volume
        case .pcs: .piece
        case .cloves: .clove
        }
    }

    /// B-06: how many of the base unit one of this unit is.
    public var toBase: Decimal {
        switch self {
        case .l: Decimal(1000)
        default: Decimal(1)
        }
    }
}

/// B-06: what a unit measures.
public enum UnitKind: String, CaseIterable, Sendable {
    case mass
    case volume
    case piece
    case clove
}

/// Where a row is kept.
public enum StorageZone: String, CaseIterable, Sendable {
    case pantry
    case fridge
    case freezer
}

/// The closed list of ingredient categories.
public enum IngredientCategory: String, CaseIterable, Sendable {
    case vegetables
    case fruits
    case dairy
    case grains
    case proteins
    case others
}

/// B-03: the badge of an inventory row.
public enum Badge: String, CaseIterable, Sendable {
    case expired = "Expired"
    case soon = "Soon"
}

/// B-11: the state of a row against its starting quantity.
public enum StockState: String, CaseIterable, Sendable {
    case almostEmpty = "Almost Empty"
    case lowStock = "Low Stock"
}

/// B-08, B-09: the tier of a recipe; a recipe in no tier has `nil`.
public enum MatchTier: String, CaseIterable, Sendable {
    case readyNow
    case almostReady
    case smartSwap
}

/// What the screen shows beside a line of a recipe.
public enum ShownState: String, CaseIterable, Sendable {
    case have
    case swap
    case missing
    case missingOptional
}

/// B-18: why a row left the stock.
public enum Outcome: String, CaseIterable, Sendable {
    case used
    case thrownAway
}

/// B-18: what took the row out.
public enum OutcomeSource: String, CaseIterable, Sendable {
    case cook
    case manual
}

/// B-22: the three states of a system permission.
public enum PermissionState: String, CaseIterable, Sendable {
    case authorized
    case denied
    case notDetermined
}

/// B-16: how a proposal takes from the stock.
public enum ProposalKind: String, CaseIterable, Sendable {
    case amount
    case presence
}
