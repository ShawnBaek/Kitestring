#if os(iOS)
import UIKit

extension Haptic {
    /// Plays the haptic right away.
    @MainActor
    public func play() {
        switch style {
        case .success: Generators.notification.notificationOccurred(.success)
        case .warning: Generators.notification.notificationOccurred(.warning)
        case .error: Generators.notification.notificationOccurred(.error)
        default: Generators.impact(style).impactOccurred(intensity: intensity)
        }
    }

    /// Wakes the hardware, so a haptic that follows soon comes without delay.
    @MainActor
    public func prepare() {
        switch style {
        case .success, .warning, .error: Generators.notification.prepare()
        default: Generators.impact(style).prepare()
        }
    }
}

/// Made once. Creating a generator takes time that a moving frame does not have.
@MainActor
private enum Generators {
    static let notification = UINotificationFeedbackGenerator()
    private static var impacts: [Haptic.Style: UIImpactFeedbackGenerator] = [:]

    static func impact(_ style: Haptic.Style) -> UIImpactFeedbackGenerator {
        if let generator = impacts[style] { return generator }
        let feel: UIImpactFeedbackGenerator.FeedbackStyle = switch style {
        case .medium: .medium
        case .heavy: .heavy
        case .soft: .soft
        case .rigid: .rigid
        default: .light
        }
        let generator = UIImpactFeedbackGenerator(style: feel)
        impacts[style] = generator
        return generator
    }
}
#endif
