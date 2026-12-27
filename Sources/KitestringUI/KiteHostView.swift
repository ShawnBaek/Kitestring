#if os(iOS)
import SwiftUI
import UIKit

/// Shows a text effect in UIKit. Set `effect` again to change it.
///
///     let likes = KiteHostView(RollingNumber(10))
///     likes.effect = RollingNumber(11)
public final class KiteHostView<Effect: View>: UIView {
    public var effect: Effect {
        didSet { content.configuration = Self.configuration(effect) }
    }

    private let content: UIView & UIContentView

    public init(_ effect: Effect) {
        self.effect = effect
        content = Self.configuration(effect).makeContentView()
        super.init(frame: .zero)
        content.backgroundColor = .clear
        content.translatesAutoresizingMaskIntoConstraints = false
        addSubview(content)
        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: topAnchor),
            content.bottomAnchor.constraint(equalTo: bottomAnchor),
            content.leadingAnchor.constraint(equalTo: leadingAnchor),
            content.trailingAnchor.constraint(equalTo: trailingAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    private static func configuration(_ effect: Effect) -> some UIContentConfiguration {
        UIHostingConfiguration { effect }.margins(.all, 0)
    }
}
#endif
