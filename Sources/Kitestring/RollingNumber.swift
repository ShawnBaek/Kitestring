#if os(iOS)
import SwiftUI

/// A number whose digits roll when it changes.
///
///     RollingNumber(likes)
///     RollingNumber(price, format: .currency(code: "USD"))
public struct RollingNumber<Format: FormatStyle>: View
where Format.FormatInput: Equatable, Format.FormatOutput == String {
    private let value: Format.FormatInput
    private let format: Format
    private let duration: Double
    private let bounce: Double

    public init(_ value: Format.FormatInput, format: Format, duration: Double = 0.4, bounce: Double = 0.1) {
        self.value = value
        self.format = format
        self.duration = duration
        self.bounce = bounce
    }

    public var body: some View {
        Text(value, format: format)
            .monospacedDigit()
            .contentTransition(.numericText())
            .animation(.spring(duration: duration, bounce: bounce), value: value)
    }
}

extension RollingNumber where Format == IntegerFormatStyle<Int> {
    public init(_ value: Int, duration: Double = 0.4, bounce: Double = 0.1) {
        self.init(value, format: .number, duration: duration, bounce: bounce)
    }
}
#endif
