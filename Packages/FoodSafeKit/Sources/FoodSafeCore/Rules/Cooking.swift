import Foundation

/// One deduction of a cook, proposed from a recipe line (B-16).
public struct Proposal: Sendable, Equatable {
    public let lineIndex: Int
    public let ingredientId: String
    public let kind: ProposalKind
    public let amount: Decimal
    public let unit: MeasureUnit
    public let stock: Decimal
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

/// One row that left the stock in a cook (B-16); Data adds the instant when it stores it.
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

/// The rows after a cook and the events it made (B-16).
public struct CookResult: Sendable, Equatable {
    public let rows: [Row]
    public let events: [OutcomeEvent]

    public init(rows: [Row], events: [OutcomeEvent]) {
        self.rows = rows
        self.events = events
    }
}

/// B-16: proposing the deductions of a cook and applying them.
public enum Cooking {
    /// B-16: one proposal per line that has stock to take from, in the recipe's line order.
    public static func propose(
        recipe: Recipe,
        servings: Int,
        swaps: [String: String],
        rows: [Row],
        content: ContentBundle,
        today: CalendarDay
    ) -> [Proposal] {
        var proposals: [Proposal] = []
        for (index, line) in recipe.lines.enumerated() {
            let ingredientId: String
            let amount: Decimal
            let unit: MeasureUnit
            if let substituteId = swaps[line.ingredientId] {
                guard let substitute = Substitution.amount(
                    of: line,
                    servings: servings,
                    base: recipe.baseServings,
                    substituteId: substituteId,
                    content: content
                ) else {
                    continue
                }
                ingredientId = substituteId
                amount = substitute.amount
                unit = substitute.unit
            } else {
                ingredientId = line.ingredientId
                amount = Amounts.scaled(line.amount, servings: servings, base: recipe.baseServings)
                unit = line.unit
            }
            let lineAmount = Amounts.displayed(amount, unit: unit)
            let stockRows = ordered(Availability.rows(of: ingredientId, in: rows, today: today))
            guard let first = stockRows.first else {
                continue
            }
            if stockRows.contains(where: { !Amounts.isComparable($0.unit, unit) }) {
                proposals.append(
                    Proposal(
                        lineIndex: index,
                        ingredientId: ingredientId,
                        kind: .presence,
                        amount: 0,
                        unit: unit,
                        stock: 0,
                        rowId: first.id
                    )
                )
                continue
            }
            var stock = Decimal(0)
            for row in stockRows {
                stock += Amounts.convert(row.quantity, from: row.unit, to: unit) ?? 0
            }
            proposals.append(
                Proposal(
                    lineIndex: index,
                    ingredientId: ingredientId,
                    kind: .amount,
                    amount: min(lineAmount, stock),
                    unit: unit,
                    stock: stock,
                    rowId: nil
                )
            )
        }
        return proposals
    }

    /// B-16: apply the proposals in order; rows keep the order they were given, a shrunk row is replaced in place and an emptied row is removed.
    public static func apply(
        _ proposals: [Proposal],
        presenceOn: Set<String>,
        to rows: [Row],
        today: CalendarDay
    ) -> CookResult {
        var resultRows = rows
        var events: [OutcomeEvent] = []

        func remove(at index: Int) {
            let row = resultRows[index]
            events.append(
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
            )
            resultRows.remove(at: index)
        }

        for proposal in proposals {
            if proposal.kind == .presence {
                if let rowId = proposal.rowId, presenceOn.contains(rowId),
                    let index = resultRows.firstIndex(where: { $0.id == rowId })
                {
                    remove(at: index)
                }
                continue
            }
            var remaining = proposal.amount
            let order = ordered(Availability.rows(of: proposal.ingredientId, in: resultRows, today: today))
            for row in order {
                if remaining <= 0 {
                    break
                }
                guard let index = resultRows.firstIndex(where: { $0.id == row.id }),
                    let remainingInRowUnit = Amounts.convert(remaining, from: proposal.unit, to: row.unit)
                else {
                    continue
                }
                let current = resultRows[index]
                let take = min(remainingInRowUnit, current.quantity)
                let newQuantity = DecimalSupport.roundHalfUp(current.quantity - take, scale: 2)
                if let taken = Amounts.convert(take, from: current.unit, to: proposal.unit) {
                    remaining -= taken
                }
                if newQuantity == 0 {
                    remove(at: index)
                } else {
                    resultRows[index] = Row(
                        id: current.id,
                        ingredientId: current.ingredientId,
                        name: current.name,
                        quantity: newQuantity,
                        startingQuantity: current.startingQuantity,
                        unit: current.unit,
                        zone: current.zone,
                        expiry: current.expiry,
                        addedAt: current.addedAt,
                        isEstimate: current.isEstimate
                    )
                }
            }
        }
        return CookResult(rows: resultRows, events: events)
    }

    /// B-16: `You have 450 g` for one proposal, over the rows it can take from.
    public static func stockLine(for proposal: Proposal, rows: [Row], today: CalendarDay) -> String {
        if proposal.kind == .amount {
            return "You have " + Amounts.amountText(proposal.stock, unit: proposal.unit)
        }
        let usable = rows.filter { Expiry.daysLeft(expiry: $0.expiry, today: today) >= 0 }
        return AddPicker.youHave(rows: usable, ingredientId: proposal.ingredientId) ?? ""
    }

    /// B-16: the order a cook takes rows in: expiry, instant added, id.
    private static func ordered(_ rows: [Row]) -> [Row] {
        rows.sorted { first, second in
            if first.expiry != second.expiry {
                return first.expiry < second.expiry
            }
            if first.addedAt != second.addedAt {
                return first.addedAt < second.addedAt
            }
            return SortKey(verbatim: first.id) < SortKey(verbatim: second.id)
        }
    }
}
