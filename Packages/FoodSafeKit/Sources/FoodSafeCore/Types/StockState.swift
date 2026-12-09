/// The state of a row whose quantity has fallen (B-11).
public enum StockState: String, CaseIterable, Sendable {
    case almostEmpty = "Almost Empty"
    case lowStock = "Low Stock"
}
