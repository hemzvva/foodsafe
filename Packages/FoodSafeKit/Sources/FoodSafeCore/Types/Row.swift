import Foundation

/// One stock entry as the rules see it (`CORE-API.md` §2.5). The stored record holds more; no rule reads it.
public struct Row: Sendable, Equatable, Identifiable {
    public let id: String
    /// nil for a custom item.
    public let ingredientId: String?
    /// The catalog name of `ingredientId`, or the custom name.
    public let name: String
    public let quantity: Decimal
    public let startingQuantity: Decimal
    public let unit: MeasureUnit
    public let zone: StorageZone
    public let expiry: CalendarDay
    /// Epoch seconds, UTC; only the order of two rows uses it.
    public let addedAt: Int
    public let isEstimate: Bool

    public init(
        id: String,
        ingredientId: String?,
        name: String,
        quantity: Decimal,
        startingQuantity: Decimal,
        unit: MeasureUnit,
        zone: StorageZone,
        expiry: CalendarDay,
        addedAt: Int,
        isEstimate: Bool
    ) {
        self.id = id
        self.ingredientId = ingredientId
        self.name = name
        self.quantity = quantity
        self.startingQuantity = startingQuantity
        self.unit = unit
        self.zone = zone
        self.expiry = expiry
        self.addedAt = addedAt
        self.isEstimate = isEstimate
    }
}
