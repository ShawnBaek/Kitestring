/// The part of a transition in which one element moves.
///
///     KiteTiming(from: 0.3, to: 1, curve: .easeOut)   // starts late
public struct KiteTiming: Sendable {
    public var from: Double
    public var to: Double
    public var curve: Curve

    public init(from: Double = 0, to: Double = 1, curve: Curve = .linear) {
        self.from = from
        self.to = to
        self.curve = curve
    }

    /// One after another: item 0 starts first, each next one a little later.
    public static func step(_ index: Int, from: Double = 0.2, by gap: Double = 0.08) -> KiteTiming {
        let start = min(from + Double(index) * gap, 0.7)
        return KiteTiming(from: start, to: min(start + 0.4, 1), curve: .easeOut)
    }

    package func callAsFunction(_ progress: Double) -> Double {
        // The full range keeps a spring's overshoot.
        if from == 0, to == 1, progress < 0 || progress > 1 { return progress }
        return normalized(progress, from: from, to: to, curve: curve)
    }
}

package func mix<Value: BinaryFloatingPoint>(_ a: Value, _ b: Value, _ t: Double) -> Value {
    a + (b - a) * Value(t)
}
