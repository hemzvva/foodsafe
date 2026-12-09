import Foundation
import FoodSafeCore

/// What a person enters for a new or edited row, before Data cleans and checks it (DATA-MODEL §3).
public struct RowDraft: Sendable, Equatable {
    public var ingredientId: String?
    public var name: String
    public var quantity: Decimal
    public var unit: MeasureUnit
    public var zone: StorageZone
    public var expiry: CalendarDay
    public var isEstimate: Bool
    public var notes: String

    public init(
        ingredientId: String?,
        name: String,
        quantity: Decimal,
        unit: MeasureUnit,
        zone: StorageZone,
        expiry: CalendarDay,
        isEstimate: Bool,
        notes: String
    ) {
        self.ingredientId = ingredientId
        self.name = name
        self.quantity = quantity
        self.unit = unit
        self.zone = zone
        self.expiry = expiry
        self.isEstimate = isEstimate
        self.notes = notes
    }

    /// The draft of a picker row from a catalog ingredient, through `StarterList.row` so the defaults of B-19 have one source.
    public static func catalogDefaults(_ ingredient: Ingredient, today: CalendarDay) -> RowDraft {
        let row = StarterList.row(for: ingredient, today: today, id: "", addedAt: 0)
        return RowDraft(
            ingredientId: row.ingredientId,
            name: row.name,
            quantity: row.quantity,
            unit: row.unit,
            zone: row.zone,
            expiry: row.expiry,
            isEstimate: row.isEstimate,
            notes: ""
        )
    }
}
