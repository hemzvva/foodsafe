import Foundation
import Testing
@testable import FoodSafeCore

@Suite("T-09 DecimalSupport")
struct DecimalSupportTests {
    @Test("parseDecimal accepts digits and at most six decimals")
    func parseAccepts() {
        #expect(DecimalSupport.parseDecimal("0") == 0)
        #expect(DecimalSupport.parseDecimal("12") == 12)
        #expect(DecimalSupport.parseDecimal("0.5") == DecimalSupport.ratio(1, 2))
        #expect(DecimalSupport.parseDecimal("7.250000") == DecimalSupport.ratio(725, 100))
    }

    @Test("parseDecimal refuses every shape outside C-4")
    func parseRefuses() {
        let texts = [
            "", ".5", "5.", "1e3", "-1", "+1", "1,5", "12abc", " 1", "1 ",
            "1.1234567", "1.٢"
        ]
        for text in texts {
            #expect(DecimalSupport.parseDecimal(text) == nil, "\(text)")
        }
    }

    @Test("roundHalfUp sends a tie up")
    func roundHalfUp() {
        #expect(DecimalSupport.roundHalfUp(DecimalSupport.ratio(5, 2), scale: 0) == 3)
        #expect(DecimalSupport.roundHalfUp(DecimalSupport.ratio(1, 8), scale: 2) == DecimalSupport.ratio(13, 100))
        #expect(DecimalSupport.roundHalfUp(DecimalSupport.ratio(12499, 100000), scale: 2) == DecimalSupport.ratio(12, 100))
    }

    @Test("scaledInt rounds, scales and refuses beyond 10^15")
    func scaledInt() {
        #expect(DecimalSupport.scaledInt(DecimalSupport.ratio(1, 8), scale: 2) == 13)
        #expect(DecimalSupport.scaledInt(Decimal(1_000_000_000_000_000), scale: 0) == 1_000_000_000_000_000)
        #expect(DecimalSupport.scaledInt(Decimal(1_000_000_000_000_001), scale: 0) == nil)
        #expect(DecimalSupport.scaledInt(Decimal(-1_000_000_000_000_001), scale: 0) == nil)
    }

    @Test("ratio is exact and reads 0 over 0")
    func ratio() {
        #expect(DecimalSupport.ratio(1, 2) == DecimalSupport.ratio(50, 100))
        #expect(DecimalSupport.ratio(1, 0) == 0)
    }
}
