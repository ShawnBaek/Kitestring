/// Shapes progress between 0 and 1.
public struct Curve: Sendable {
    private let shape: @Sendable (Double) -> Double

    /// `shape` receives progress in 0...1 and should map 0 to 0 and 1 to 1.
    public init(_ shape: @escaping @Sendable (Double) -> Double) {
        self.shape = shape
    }

    public func callAsFunction(_ progress: Double) -> Double {
        shape(progress)
    }

    /// Follows the finger exactly.
    public static let linear = Curve { $0 }
    /// Starts slowly, then catches up.
    public static let easeIn = Curve { $0 * $0 }
    /// Reacts right away, then settles.
    public static let easeOut = Curve { 1 - (1 - $0) * (1 - $0) }
    /// Soft at both ends.
    public static let easeInOut = Curve { $0 * $0 * (3 - 2 * $0) }
}
