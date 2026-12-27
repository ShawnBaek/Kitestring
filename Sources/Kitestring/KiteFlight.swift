#if os(iOS)
import UIKit

/// A picture on its way between two places, such as a list and the card that opens over it.
/// Both real views stay out of sight while it flies.
@MainActor
final class KiteFlight {
    let picture = UIImageView()
    private weak var source: UIImageView?
    private weak var target: UIImageView?
    private var isFlying = false

    init(from source: UIImageView, to target: UIImageView) {
        self.source = source
        self.target = target
        picture.image = target.image
        picture.contentMode = target.contentMode
        picture.clipsToBounds = true
        picture.layer.cornerCurve = target.layer.cornerCurve
        picture.isAccessibilityElement = false
    }

    /// One flight for every picture on the page whose `matchedID` is also on the screen below it.
    static func pairs(from screen: UIView, to page: UIView) -> [KiteFlight] {
        let targets = page.kitePictures
        guard !targets.isEmpty, !UIAccessibility.isReduceMotionEnabled else { return [] }
        let sources = Dictionary(
            screen.kitePictures.filter { $0.window != nil && !$0.isHidden && !$0.bounds.isEmpty }.map { ($0.matchedID, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        return targets.compactMap { target in sources[target.matchedID].map { KiteFlight(from: $0, to: target) } }
    }

    /// 0 is at the source, 1 at the target.
    /// - Parameter lead: Points to stay away from where the target is now. See `KiteLead`.
    func render(_ progress: Double, lead: CGVector = .zero, in container: UIView) {
        guard let source, let target, progress < 0.999 else { return land() }
        if !isFlying {
            isFlying = true
            container.addSubview(picture)
            source.alpha = 0
            target.alpha = 0
        }
        let a = source.convert(source.bounds, to: container)
        let b = target.convert(target.bounds, to: container).offsetBy(dx: lead.dx, dy: lead.dy)
        picture.frame = CGRect(
            x: mix(a.minX, b.minX, progress), y: mix(a.minY, b.minY, progress),
            width: max(mix(a.width, b.width, progress), 0), height: max(mix(a.height, b.height, progress), 0)
        )
        picture.layer.cornerRadius = mix(source.layer.cornerRadius, target.layer.cornerRadius, progress)
    }

    /// The real views take over again.
    func land() {
        guard isFlying else { return }
        isFlying = false
        picture.removeFromSuperview()
        source?.alpha = 1
        target?.alpha = 1
    }
}

/// Where a flight is heading while the card it belongs to is moving too.
///
/// A card that arrives is met at its final place, so the picture takes the shortest way.
/// A card held by a finger is followed.
struct KiteLead {
    private var aim = CGVector.zero
    private var isHeld = false
    private var error = CGVector.zero
    private var heldAt = 0.0

    /// How far from its final place the picture heads, while the card itself is `card` away from there.
    func offset(card: CGVector, progress: Double) -> CGVector {
        if isHeld {
            // What was left between the two when the finger came goes away over the rest of the flight.
            let left = heldAt < 1 ? min(max((1 - progress) / (1 - heldAt), 0), 1) : 0
            return CGVector(dx: card.dx + error.dx * left, dy: card.dy + error.dy * left)
        }
        // On the last bit it joins the card, which may still swing a little.
        let join = normalized(progress, from: 0.96, to: 1)
        return CGVector(dx: mix(aim.dx, card.dx, join), dy: mix(aim.dy, card.dy, join))
    }

    mutating func hold(card: CGVector, progress: Double) {
        let now = offset(card: card, progress: progress)
        error = CGVector(dx: now.dx - card.dx, dy: now.dy - card.dy)
        heldAt = progress
        isHeld = true
    }

    /// The card leaves. The picture goes its own way from here.
    mutating func release(card: CGVector, progress: Double) {
        aim = offset(card: card, progress: progress)
        isHeld = false
    }
}

private extension UIView {
    var kitePictures: [UIImageView] {
        ((self as? UIImageView).map { $0.matchedID == nil ? [] : [$0] } ?? []) + subviews.flatMap(\.kitePictures)
    }
}
#endif
