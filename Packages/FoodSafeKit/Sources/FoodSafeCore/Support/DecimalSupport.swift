import Foundation

/// The one place a decimal is parsed, rounded or turned into an integer (`CORE-API.md` C-3 to C-5).
public enum DecimalSupport {
    /// The largest magnitude `scaledInt` returns.
    static let scaledIntLimit: Int = 1_000_000_000_000_000

    /// C-4: digits, or digits, a point and one to six digits. nil for every other shape.
    public static func parseDecimal(_ text: String) -> Decimal? {
        let scalars = Array(text.unicodeScalars)
        guard !scalars.isEmpty else { return nil }
        var integerDigits = 0
        var fractionDigits = 0
        var sawPoint = false
        for scalar in scalars {
            let value = scalar.value
            if value >= 48, value <= 57 {
                if sawPoint { fractionDigits += 1 } else { integerDigits += 1 }
                continue
            }
            if scalar == ".", !sawPoint, integerDigits > 0 {
                sawPoint = true
                continue
            }
            return nil
        }
        guard integerDigits > 0, fractionDigits <= 6, !sawPoint || fractionDigits >= 1 else { return nil }
        return Decimal(string: text, locale: Locale(identifier: "en_US_POSIX"))
    }

    /// C-3: half up, scale 0 to 6; a scale outside is clamped.
    public static func roundHalfUp(_ value: Decimal, scale: Int) -> Decimal {
        let clamped = min(max(scale, 0), 6)
        var scaled = value
        scaled *= powerOfTen(clamped)
        var raw = scaled
        var rounded = Decimal()
        NSDecimalRound(&rounded, &raw, 0, .plain)
        return rounded / powerOfTen(clamped)
    }

    /// The rounded value times 10^scale, as an Int; nil beyond ±10^15.
    public static func scaledInt(_ value: Decimal, scale: Int) -> Int? {
        let clamped = min(max(scale, 0), 6)
        let rounded = roundHalfUp(value, scale: clamped)
        var scaled = rounded
        scaled *= powerOfTen(clamped)
        var raw = scaled
        var whole = Decimal()
        NSDecimalRound(&whole, &raw, 0, .plain)
        let number = NSDecimalNumber(decimal: whole)
        let limit = NSDecimalNumber(value: scaledIntLimit)
        if number.compare(limit) == .orderedDescending { return nil }
        if number.compare(limit.multiplying(by: -1)) == .orderedAscending { return nil }
        return number.intValue
    }

    /// A ÷ B as a decimal; 0 when the denominator is 0.
    public static func ratio(_ numerator: Int, _ denominator: Int) -> Decimal {
        guard denominator != 0 else { return Decimal(0) }
        return Decimal(numerator) / Decimal(denominator)
    }

    /// A value rounded half up to two decimals, computed with integers so that no binary fraction enters (B-16).
    static func twoDecimals(_ value: Decimal) -> Decimal {
        let hundredths = scaledInt(value, scale: 2) ?? 0
        return Decimal(hundredths) / Decimal(100)
    }

    /// 10^exponent for a small non-negative exponent.
    static func powerOfTen(_ exponent: Int) -> Decimal {
        var result = Decimal(1)
        var index = 0
        while index < exponent {
            result *= 10
            index += 1
        }
        return result
    }

    /// The exact decimal text of a value of 0 or more with at most six decimals, trailing zeros dropped; nil otherwise.
    static func shortText(_ value: Decimal) -> String? {
        guard value >= 0 else { return nil }
        var scaled = value
        scaled *= powerOfTen(6)
        var raw = scaled
        var whole = Decimal()
        NSDecimalRound(&whole, &raw, 0, .plain)
        guard whole == scaled else { return nil }
        let number = NSDecimalNumber(decimal: whole)
        guard number.compare(NSDecimalNumber(value: Int64.max)) != .orderedDescending else { return nil }
        let magnitude = number.int64Value
        guard magnitude >= 0 else { return nil }
        var digits = String(magnitude)
        if digits.count <= 6 {
            digits = String(repeating: "0", count: 7 - digits.count) + digits
        }
        let split = digits.index(digits.endIndex, offsetBy: -6)
        var fraction = String(digits[split...])
        while fraction.hasSuffix("0") { fraction.removeLast() }
        let integerPart = String(digits[..<split])
        return fraction.isEmpty ? integerPart : integerPart + "." + fraction
    }
}
