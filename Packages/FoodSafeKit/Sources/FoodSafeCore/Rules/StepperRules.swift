import Foundation

/// B-24: the plus and minus controls of an amount.
public enum StepperRules {
    /// B-24: one step up.
    public static func up(_ value: Decimal, unit: MeasureUnit) -> Decimal {
        switch unit {
        case .g, .ml:
            return value + (value >= 10 ? Decimal(10) : Decimal(1))
        case .l:
            return twoDecimals(value + DecimalSupport.ratio(1, 10))
        case .pcs, .cloves:
            return twoDecimals(value + DecimalSupport.ratio(1, 2))
        }
    }

    /// B-24: one step down; nil where there is no step down.
    public static func down(_ value: Decimal, unit: MeasureUnit) -> Decimal? {
        switch unit {
        case .g, .ml:
            if value > 10 { return value - 10 }
            return value > 1 ? value - 1 : nil
        case .l:
            let smallest = DecimalSupport.ratio(1, 10)
            let result = twoDecimals(value - smallest)
            return result >= smallest ? result : nil
        case .pcs, .cloves:
            let smallest = DecimalSupport.ratio(1, 2)
            let result = twoDecimals(value - smallest)
            return result >= smallest ? result : nil
        }
    }

    /// Two decimals, half up.
    static func twoDecimals(_ value: Decimal) -> Decimal {
        DecimalSupport.roundHalfUp(value, scale: 2)
    }
}
