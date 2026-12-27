/// Turns a raw value (scroll offset, drag distance, ...) into progress between 0 and 1.
///
///     let p = normalized(scrollY, from: 0, to: 120)
///     header.alpha = 1 - p
///
/// `from` may be larger than `to`, so values that shrink work as well.
/// The result always stays within 0...1. If `from` equals `to`, it is 0 before
/// that point and 1 from it onwards.
public func normalized<Value: BinaryFloatingPoint>(
    _ value: Value,
    from start: Value,
    to end: Value,
    curve: Curve = .linear
) -> Value {
    guard start != end else { return value < end ? 0 : 1 }
    let progress = min(max((value - start) / (end - start), 0), 1)
    return Value(curve(Double(progress)))
}
