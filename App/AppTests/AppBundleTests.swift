import Foundation
import Testing

@Test("T-00 the app bundle loads inside its test host")
func appBundleLoads() {
    #expect(Bundle.main.bundleIdentifier != nil)
}
