import Foundation

/// B-04 to B-06: scaling a recipe amount, writing it and converting units.
public enum Amounts {
    /// B-04: the amount for a number of servings, multiplied first and divided last.
    public static func scaled(_ amount: Decimal, servings: Int, base: Int) -> Decimal {
        amount * Decimal(servings) / Decimal(max(base, 1))
    }

    /// B-05: the number as the person reads it, without its unit.
    public static func numberText(_ value: Decimal, unit: MeasureUnit) -> String {
        let quantity = max(value, 0)
        switch unit {
        case .g, .ml:
            if quantity >= 10 {
                return String(integer(quantity))
            }
            return trimmed(DecimalSupport.scaledInt(quantity, scale: 1) ?? 0, digits: 1)
        case .l:
            return trimmed(DecimalSupport.scaledInt(quantity, scale: 2) ?? 0, digits: 2)
        case .pcs, .cloves:
            let halves = DecimalSupport.scaledInt(quantity * 2, scale: 0) ?? 0
            let whole = halves / 2
            return halves % 2 == 1 ? "\(whole).5" : String(whole)
        }
    }

    /// B-05: the number and its unit as one text.
    public static func amountText(_ value: Decimal, unit: MeasureUnit) -> String {
        let number = numberText(value, unit: unit)
        let word = unit == .cloves && number == "1" ? "clove" : unit.rawValue
        return "\(number) \(word)"
    }

    /// B-05: the numeric value that the person reads.
    public static func displayed(_ value: Decimal, unit: MeasureUnit) -> Decimal {
        let quantity = max(value, 0)
        switch unit {
        case .g, .ml:
            if quantity >= 10 {
                return Decimal(integer(quantity))
            }
            return Decimal(DecimalSupport.scaledInt(quantity, scale: 1) ?? 0) / 10
        case .l:
            return Decimal(DecimalSupport.scaledInt(quantity, scale: 2) ?? 0) / 100
        case .pcs, .cloves:
            return Decimal(DecimalSupport.scaledInt(quantity * 2, scale: 0) ?? 0) / 2
        }
    }

    /// B-06: two units compare only when they have one kind.
    public static func isComparable(_ first: MeasureUnit, _ second: MeasureUnit) -> Bool {
        first.kind == second.kind
    }

    /// B-06: a quantity in another unit of the same kind, or `nil` across kinds.
    public static func convert(_ quantity: Decimal, from: MeasureUnit, to: MeasureUnit) -> Decimal? {
        guard isComparable(from, to) else {
            return nil
        }
        return quantity * from.toBase / to.toBase
    }

    private static func integer(_ value: Decimal) -> Int {
        DecimalSupport.scaledInt(value, scale: 0) ?? 0
    }

    private static func trimmed(_ scaled: Int, digits: Int) -> String {
        guard digits > 0 else {
            return String(scaled)
        }
        var power = 1
        for _ in 0..<digits {
            power *= 10
        }
        let whole = scaled / power
        var fraction = String(scaled % power)
        while fraction.count < digits {
            fraction = "0" + fraction
        }
        var text = "\(whole).\(fraction)"
        while text.hasSuffix("0") {
            text.removeLast()
        }
        if text.hasSuffix(".") {
            text.removeLast()
        }
        return text
    }
}
