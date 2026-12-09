/// The kind of a unit: two units compare only within one kind (B-06).
public enum UnitKind: String, CaseIterable, Sendable {
    case mass
    case volume
    case piece
    case clove
}
