#if DEBUG
/// The fakes of every system seam, used by the debug wiring only.
///
/// `03-ENGINEERING/ARCHITECTURE.md` §7: this file is wrapped in `#if DEBUG`
/// from its first line to its last, so a Release build contains none of it.
/// The real fakes arrive with card T-02.
enum FakesScaffold {
    /// The name of the module, for the debug wiring.
    static let moduleName = "FoodSafeFakes"
}
#endif
