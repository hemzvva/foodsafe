import Foundation

/// B-04, B-05, B-06: scaling a line, writing an amount, and the units.
public enum Amounts {
    /// B-04: the amount of a line for `servings` servings of a recipe for `base`. Multiplied first and divided last.
    public static func scaled(_ amount: Decimal, servings: Int, base: Int) -> Decimal {
        let divisor = max(base, 1)
        return amount * Decimal(max(servings, 0)) / Decimal(divisor)
    }

    /// B-06: two units are comparable when their kinds are equal.
    public static func isComparable(_ first: MeasureUnit, _ second: MeasureUnit) -> Bool {
        first.kind == second.kind
    }

    /// B-06: the quantity in another unit of the same kind; nil for two units of unlike kinds.
    public static func convert(_ quantity: Decimal, from: MeasureUnit, to: MeasureUnit) -> Decimal? {
        guard isComparable(from, to) else { return nil }
        return quantity * from.toBase / to.toBase
    }

    /// B-05: the number of an amount, without its unit.
    public static func numberText(_ value: Decimal, unit: MeasureUnit) -> String {
        let magnitude = max(value, Decimal(0))
        switch unit {
        case .g, .ml:
            if magnitude >= 10 {
                return String(DecimalSupport.scaledInt(magnitude, scale: 0) ?? 0)
            }
            let tenths = DecimalSupport.scaledInt(magnitude, scale: 1) ?? 0
            return trim(tenths, digits: 1)
        case .l:
            let hundredths = DecimalSupport.scaledInt(magnitude, scale: 2) ?? 0
            return trim(hundredths, digits: 2)
        case .pcs, .cloves:
            let nearestHalf = DecimalSupport.scaledInt(magnitude * 2, scale: 0) ?? 0
            let whole = nearestHalf / 2
            return nearestHalf % 2 == 0 ? String(whole) : "\(whole).5"
        }
    }

    /// B-05: the number and the unit joined by one space; exactly one clove is singular.
    public static func amountText(_ value: Decimal, unit: MeasureUnit) -> String {
        let number = numberText(value, unit: unit)
        if unit == .cloves && number == "1" { return number + " clove" }
        return number + " " + unit.rawValue
    }

    /// B-05: the number that the text states, as a number. B-07 and B-16 compare and deduct with it.
    public static func displayed(_ value: Decimal, unit: MeasureUnit) -> Decimal {
        let magnitude = max(value, Decimal(0))
        switch unit {
        case .g, .ml:
            if magnitude >= 10 { return DecimalSupport.roundHalfUp(magnitude, scale: 0) }
            return DecimalSupport.roundHalfUp(magnitude, scale: 1)
        case .l:
            return DecimalSupport.roundHalfUp(magnitude, scale: 2)
        case .pcs, .cloves:
            return DecimalSupport.roundHalfUp(magnitude, scale: 0) == 0 && magnitude < 0.25
                ? Decimal(0)
                : DecimalSupport.roundHalfUp(magnitude * 2, scale: 0) / 2
        }
    }

    /// The digits of a scaled integer with `digits` decimals, trailing zeros dropped.
    static func trim(_ scaled: Int, digits: Int) -> String {
        guard digits > 0 else { return String(scaled) }
        var divisor = 1
        var index = 0
        while index < digits {
            divisor *= 10
            index += 1
        }
        var magnitude = scaled
        var sign = ""
        if magnitude < 0 {
            sign = "-"
            magnitude = -magnitude
        }
        let whole = magnitude / divisor
        var fraction = String(magnitude % divisor)
        if fraction.count < digits {
            fraction = String(repeating: "0", count: digits - fraction.count) + fraction
        }
        while fraction.hasSuffix("0") { fraction.removeLast() }
        return fraction.isEmpty ? sign + String(whole) : sign + String(whole) + "." + fraction
    }
}
