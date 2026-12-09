import Foundation

/// The one decimal parser and the one rounding of Core (CORE-API §2.4).
public enum DecimalSupport {
    /// Reads digits, or digits, a point and one to six digits (C-4).
    public static func parseDecimal(_ text: String) -> Decimal? {
        let scalars = Array(text.unicodeScalars)
        guard !scalars.isEmpty else {
            return nil
        }

        var index = 0
        while index < scalars.count, isDigit(scalars[index]) {
            index += 1
        }
        guard index > 0 else {
            return nil
        }

        if index < scalars.count {
            guard scalars[index] == "." else {
                return nil
            }
            index += 1
            let fractionStart = index
            while index < scalars.count, isDigit(scalars[index]) {
                index += 1
            }
            let fractionCount = index - fractionStart
            guard (1...6).contains(fractionCount) else {
                return nil
            }
        }

        guard index == scalars.count else {
            return nil
        }
        return Decimal(string: text, locale: Locale(identifier: "en_US_POSIX"))
    }

    /// Half up on a value of 0 or more; a scale outside 0...6 is clamped (C-3).
    public static func roundHalfUp(_ value: Decimal, scale: Int) -> Decimal {
        let clampedScale = min(max(scale, 0), 6)
        var number = value
        var rounded = Decimal()
        NSDecimalRound(&rounded, &number, clampedScale, .plain)
        return rounded
    }

    /// The rounded value times 10 to the scale, as an `Int`, or `nil` beyond ±10^15.
    public static func scaledInt(_ value: Decimal, scale: Int) -> Int? {
        let clampedScale = min(max(scale, 0), 6)
        let scaled = roundHalfUp(value, scale: clampedScale) * powerOfTen(clampedScale)
        let limit = Decimal(1_000_000_000_000_000)
        guard scaled <= limit, scaled >= -limit else {
            return nil
        }
        return Int(NSDecimalNumber(decimal: scaled).int64Value)
    }

    /// An exact ratio; 0 when the denominator is 0.
    public static func ratio(_ numerator: Int, _ denominator: Int) -> Decimal {
        guard denominator != 0 else {
            return 0
        }
        return Decimal(numerator) / Decimal(denominator)
    }

    private static func isDigit(_ scalar: Unicode.Scalar) -> Bool {
        scalar.value >= 48 && scalar.value <= 57
    }

    private static func powerOfTen(_ exponent: Int) -> Decimal {
        var result = Decimal(1)
        for _ in 0..<exponent {
            result *= 10
        }
        return result
    }
}
