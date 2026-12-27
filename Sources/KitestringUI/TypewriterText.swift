#if os(iOS)
import SwiftUI

/// Text that appears letter by letter. Appended text continues from where it was,
/// so it also suits replies that arrive in pieces.
///
///     TypewriterText("Hello there")
public struct TypewriterText: View {
    public struct Style: Adjustable {
        public var charactersPerSecond = 40.0
        /// How many letters fade in at the same time. 0 shows them at once.
        public var softness = 4
        /// Color of the letters. Set it here when it is not `.primary`, so that fading letters have it too.
        public var color: Color = .primary
        /// Seconds to wait before the first letter.
        public var delay = 0.0

        public init() {}
        public static var standard: Style { Style() }
    }

    private let text: String
    private let style: Style
    private let onFinish: (() -> Void)?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var typist = Typist()

    public init(_ text: String, style: Style = .standard, onFinish: (() -> Void)? = nil) {
        self.text = text
        self.style = style
        self.onFinish = onFinish
    }

    public var body: some View {
        // The whole text is laid out from the start, so nothing around it jumps.
        Text(attributed).foregroundColor(style.color)
            .accessibilityLabel(Text(verbatim: text))
            .onAppear { type(text) }
            .onChange(of: text) { type($0) }
            .onDisappear { typist.stop() }
    }

    private var attributed: AttributedString {
        if reduceMotion { return AttributedString(text) }
        let head = text.hasPrefix(typist.text) ? typist.head : 0
        let solid = max(head - max(style.softness, 0), 0)
        var result = AttributedString(String(text.prefix(solid)))
        for (index, letter) in text.dropFirst(solid).prefix(max(style.softness, 0)).enumerated() {
            var part = AttributedString(String(letter))
            let opacity = Double(head - solid - index) / Double(style.softness + 1)
            part.foregroundColor = style.color.opacity(min(max(opacity, 0), 1))
            result += part
        }
        var rest = AttributedString(String(text.dropFirst(solid + max(style.softness, 0))))
        rest.foregroundColor = .clear
        return result + rest
    }

    private func type(_ text: String) {
        typist.type(text, style: style, animated: !reduceMotion, onFinish: onFinish)
    }
}

@MainActor
private final class Typist: ObservableObject {
    /// Letters revealed so far, including those still fading in.
    @Published private(set) var head = 0
    private(set) var text = ""
    private var ticker: Ticker?
    private var elapsed = 0.0

    func type(_ next: String, style: TypewriterText.Style, animated: Bool, onFinish: (() -> Void)?) {
        guard next != text || ticker == nil && head == 0 else { return }
        // Appended text resumes at the last letter; other text starts over.
        let start = next.hasPrefix(text) ? min(head, next.count) : 0
        text = next
        head = start
        elapsed = start == 0 ? -style.delay : 0
        let end = next.count + max(style.softness, 0)
        guard animated, end > start else { return finish(at: end, onFinish) }

        let speed = max(style.charactersPerSecond, 1)
        ticker = Ticker { [weak self] time in
            guard let self else { return }
            elapsed += time
            let head = min(start + Int(max(elapsed, 0) * speed), end)
            // Only redraw when a letter changes.
            if head != self.head { self.head = head }
            if head == end { finish(at: end, onFinish) }
        }
    }

    func stop() { ticker = nil }

    private func finish(at end: Int, _ onFinish: (() -> Void)?) {
        ticker = nil
        head = end
        onFinish?()
    }
}
#endif
