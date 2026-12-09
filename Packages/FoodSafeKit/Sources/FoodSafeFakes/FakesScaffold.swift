#if DEBUG
/// The fakes of the Services seams, empty until card T-02 adds the first one.
/// Wrapped in `#if DEBUG` so a Release build holds none of it
/// (`03-ENGINEERING/ARCHITECTURE.md` §7).
public enum FakesScaffold {
    /// The name of the layer, for the smoke test of card T-00.
    public static let layerName = "FoodSafeFakes"
}
#endif
