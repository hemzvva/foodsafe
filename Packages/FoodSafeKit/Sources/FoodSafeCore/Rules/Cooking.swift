import Foundation

/// B-16: cook and deduct.
public struct Proposal: Sendable, Equatable {
    public let lineIndex: Int
    /// The ingredient that is taken: the line's own or the member chosen in its place.
    public let ingredientId: String
    public let kind: ProposalKind
    /// In `unit`; 0 for a presence proposal.
    public let amount: Decimal
    public let unit: MeasureUnit
    /// In `unit`; 0 for a presence proposal.
    public let stock: Decimal
    /// Presence proposals only: the row that expires first.
    public let rowId: String?

    public init(
        lineIndex: Int,
        ingredientId: String,
        kind: ProposalKind,
        amount: Decimal,
        unit: MeasureUnit,
        stock: Decimal,
        rowId: String?
    ) {
        self.lineIndex = lineIndex
        self.ingredientId = ingredientId
        self.kind = kind
        self.amount = amount
        self.unit = unit
        self.stock = stock
        self.rowId = rowId
    }
}

/// B-18: one row that left the stock while cooking.
public struct OutcomeEvent: Sendable, Equatable {
    public let outcome: Outcome
    public let source: OutcomeSource
    public let ingredientId: String?
    public let name: String
    public let quantity: Decimal
    public let unit: MeasureUnit
    public let zone: StorageZone
    public let daysLeftAtEvent: Int

    public init(
        outcome: Outcome,
        source: OutcomeSource,
        ingredientId: String?,
        name: String,
        quantity: Decimal,
        unit: MeasureUnit,
        zone: StorageZone,
        daysLeftAtEvent: Int
    ) {
        self.outcome = outcome
        self.source = source
        self.ingredientId = ingredientId
        self.name = name
        self.quantity = quantity
        self.unit = unit
        self.zone = zone
        self.daysLeftAtEvent = daysLeftAtEvent
    }
}

/// The rows after a cook, and the events it wrote.
public struct CookResult: Sendable, Equatable {
    public let rows: [Row]
    public let events: [OutcomeEvent]

    public init(rows: [Row], events: [OutcomeEvent]) {
        self.rows = rows
        self.events = events
    }
}

/// B-16.
public enum Cooking {
    /// B-16: at most one proposal for each line of the recipe, in the recipe's order.
    public static func propose(
        recipe: Recipe,
        servings: Int,
        swaps: [String: String],
        rows: [Row],
        content: ContentBundle,
        today: CalendarDay
    ) -> [Proposal] {
        var result = [Proposal]()
        for (index, line) in recipe.lines.enumerated() {
            let scaledAmount = Amounts.scaled(line.amount, servings: servings, base: recipe.baseServings)
            let ingredientId: String
            let amount: Decimal
            let unit: MeasureUnit
            if let substituteId = swaps[line.ingredientId] {
                guard let quantity = Substitution.amount(
                    of: scaledLine(line, amount: scaledAmount), servings: 1, base: 1,
                    substituteId: substituteId, content: content
                ) else { continue }
                ingredientId = substituteId
                amount = quantity.amount
                unit = quantity.unit
            } else {
                ingredientId = line.ingredientId
                amount = scaledAmount
                unit = line.unit
            }
            let written = Amounts.displayed(amount, unit: unit)
            let matching = Availability.rows(of: ingredientId, in: rows, today: today).sorted { left, right in
                if left.expiry != right.expiry { return left.expiry < right.expiry }
                if left.addedAt != right.addedAt { return left.addedAt < right.addedAt }
                return SortKey(verbatim: left.id) < SortKey(verbatim: right.id)
            }
            guard !matching.isEmpty else { continue }
            if matching.contains(where: { $0.unit.kind != unit.kind }) {
                result.append(
                    Proposal(
                        lineIndex: index, ingredientId: ingredientId, kind: .presence,
                        amount: 0, unit: unit, stock: 0, rowId: matching[0].id
                    )
                )
                continue
            }
            var stock = Decimal(0)
            for row in matching {
                stock += Amounts.convert(row.quantity, from: row.unit, to: unit) ?? Decimal(0)
            }
            result.append(
                Proposal(
                    lineIndex: index, ingredientId: ingredientId, kind: .amount,
                    amount: min(written, stock), unit: unit, stock: stock, rowId: nil
                )
            )
        }
        return result
    }

    /// B-16: what the person has under a proposal of S-16.
    public static func stockLine(for proposal: Proposal, rows: [Row], today: CalendarDay) -> String {
        if proposal.kind == .amount {
            return "You have " + Amounts.amountText(proposal.stock, unit: proposal.unit)
        }
        let available = rows.filter { Expiry.daysLeft(expiry: $0.expiry, today: today) >= 0 }
        return AddPicker.youHave(rows: available, ingredientId: proposal.ingredientId) ?? ""
    }

    /// B-16: takes the amounts from the rows in order; an emptied row leaves one event.
    public static func apply(
        _ proposals: [Proposal],
        presenceOn: Set<String>,
        to rows: [Row],
        today: CalendarDay
    ) -> CookResult {
        var current = rows
        var events = [OutcomeEvent]()
        for proposal in proposals {
            if proposal.kind == .presence {
                guard let rowId = proposal.rowId, presenceOn.contains(rowId) else { continue }
                guard let index = current.firstIndex(where: { $0.id == rowId }) else { continue }
                events.append(event(for: current[index], today: today))
                current.remove(at: index)
                continue
            }
            var remaining = proposal.amount
            let order = Availability.rows(of: proposal.ingredientId, in: current, today: today).sorted { left, right in
                if left.expiry != right.expiry { return left.expiry < right.expiry }
                if left.addedAt != right.addedAt { return left.addedAt < right.addedAt }
                return SortKey(verbatim: left.id) < SortKey(verbatim: right.id)
            }
            for row in order {
                guard remaining > 0 else { break }
                guard let inRowUnit = Amounts.convert(remaining, from: proposal.unit, to: row.unit) else { continue }
                let take = min(inRowUnit, row.quantity)
                let newQuantity = DecimalSupport.twoDecimals(row.quantity - take)
                remaining -= Amounts.convert(take, from: row.unit, to: proposal.unit) ?? Decimal(0)
                guard let index = current.firstIndex(where: { $0.id == row.id }) else { continue }
                if newQuantity == 0 {
                    events.append(event(for: current[index], today: today))
                    current.remove(at: index)
                } else {
                    let old = current[index]
                    current[index] = Row(
                        id: old.id, ingredientId: old.ingredientId, name: old.name,
                        quantity: newQuantity, startingQuantity: old.startingQuantity,
                        unit: old.unit, zone: old.zone, expiry: old.expiry, addedAt: old.addedAt,
                        isEstimate: old.isEstimate
                    )
                }
            }
        }
        return CookResult(rows: current, events: events)
    }

    static func scaledLine(_ line: RecipeLine, amount: Decimal) -> RecipeLine {
        RecipeLine(ingredientId: line.ingredientId, amount: amount, unit: line.unit, isOptional: line.isOptional)
    }

    static func event(for row: Row, today: CalendarDay) -> OutcomeEvent {
        OutcomeEvent(
            outcome: .used,
            source: .cook,
            ingredientId: row.ingredientId,
            name: row.name,
            quantity: row.quantity,
            unit: row.unit,
            zone: row.zone,
            daysLeftAtEvent: Expiry.daysLeft(expiry: row.expiry, today: today)
        )
    }
}
