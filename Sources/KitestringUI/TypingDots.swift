#if os(iOS)
import SwiftUI

/// The bouncing dots of a chat partner who is typing.
///
///     TypingDots()
///     TypingDots(.standard.with(\.count, 4).with(\.color, .blue))
public struct TypingDots: View {
    public struct Style: Adjustable {
        public var count = 3
        public var size: CGFloat = 8
        public var spacing: CGFloat = 5
        public var color: Color = .secondary
        /// What each dot looks like.
        public var shape = AnyShape(Circle())
        /// How high each dot jumps, in points.
        public var height: CGFloat = 6
        /// Opacity of a resting dot. It reaches 1 at the top.
        public var restingOpacity = 0.45
        /// Seconds from one wave to the next.
        public var period = 1.2
        /// Seconds each dot waits for the one before it.
        public var delay = 0.15
        /// Read by VoiceOver.
        public var label = "Typing"

        public init() {}
        public static var standard: Style { Style() }

        /// How far a dot is up, from 0 to 1. Each hop takes half the period.
        func lift(of dot: Int, at time: Double) -> Double {
            let period = max(period, 0.1)
            var phase = (time - Double(dot) * delay).truncatingRemainder(dividingBy: period) / period
            if phase < 0 { phase += 1 }
            guard phase < 0.5 else { return 0 }
            let wave = sin(phase * 2 * .pi)
            return wave * wave
        }
    }

    private let style: Style
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(_ style: Style = .standard) {
        self.style = style
    }

    public var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 60)) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            HStack(spacing: style.spacing) {
                ForEach(0..<max(style.count, 0), id: \.self) { dot in
                    let lift = style.lift(of: dot, at: time)
                    style.shape
                        .fill(style.color)
                        .frame(width: style.size, height: style.size)
                        .opacity(style.restingOpacity + (1 - style.restingOpacity) * lift)
                        // Centred on the middle of the jump.
                        .offset(y: reduceMotion ? 0 : style.height * (0.5 - lift))
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: style.label))
    }
}
#endif
