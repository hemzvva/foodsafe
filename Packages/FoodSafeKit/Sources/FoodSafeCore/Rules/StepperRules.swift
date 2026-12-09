import Foundation

/// B-24: the amounts of the stepper.
public enum StepperRules {
    /// B-24: the next amount above.
    public static func up(_ value: Decimal, unit: MeasureUnit) -> Decimal {
        switch unit {
        case .g, .ml:
            return value + (value >= 10 ? 10 : 1)
        case .l:
            return DecimalSupport.roundHalfUp(value + Decimal(1) / Decimal(10), scale: 2)
        case .pcs, .cloves:
            return DecimalSupport.roundHalfUp(value + Decimal(1) / Decimal(2), scale: 2)
        }
    }

    /// B-24: the next amount below, or `nil` when there is no lower amount.
    public static func down(_ value: Decimal, unit: MeasureUnit) -> Decimal? {
        switch unit {
        case .g, .ml:
            if value > 10 {
                return value - 10
            }
            return value > 1 ? value - 1 : nil
        case .l:
            let smallest = Decimal(1) / Decimal(10)
            let next = DecimalSupport.roundHalfUp(value - smallest, scale: 2)
            return next >= smallest ? next : nil
        case .pcs, .cloves:
            let smallest = Decimal(1) / Decimal(2)
            let next = DecimalSupport.roundHalfUp(value - smallest, scale: 2)
            return next >= smallest ? next : nil
        }
    }
}
