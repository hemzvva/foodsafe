import Testing
import UIKit

/// T-00: the app bundle carries the content, the art and the five fonts, and
/// asks for no permission other than the cooking alarm (`TESTING.md` §5).
@Suite("T-00 App bundle")
struct AppBundleTests {
    @Test("T-00 the content file is in the bundle")
    func contentIsBundled() throws {
        let url = try #require(Bundle.main.url(forResource: "content", withExtension: "json"))
        #expect(try Data(contentsOf: url).isEmpty == false)
    }

    @Test("T-00 the art folders are in the bundle")
    func artIsBundled() {
        #expect(Bundle.main.url(forResource: "cat-dairy", withExtension: "png", subdirectory: "art/categories") != nil)
        #expect(Bundle.main.url(forResource: "dish-tofu-stir-fry", withExtension: "jpg", subdirectory: "art/dishes") != nil)
    }

    @Test("T-00 the five fonts are in the bundle and registered")
    func fontsAreRegistered() {
        let names = [
            "CaveatBrush-Regular",
            "Kalam-Bold",
            "Kalam-Light",
            "Kalam-Regular",
            "PatrickHand-Regular"
        ]
        for name in names {
            #expect(Bundle.main.url(forResource: name, withExtension: "ttf", subdirectory: "fonts") != nil, "\(name) is not in the bundle")
            #expect(UIFont(name: name, size: 17) != nil, "\(name) is not registered")
        }
    }

    @Test("T-00 the alarm usage description is the only one")
    func usageDescriptions() throws {
        let info = try #require(Bundle.main.infoDictionary)
        let usageKeys = info.keys.filter { $0.hasSuffix("UsageDescription") }.sorted()
        #expect(usageKeys == ["NSAlarmKitUsageDescription"])
        let alarmText = try #require(info["NSAlarmKitUsageDescription"] as? String)
        #expect(alarmText.isEmpty == false)
    }
}
