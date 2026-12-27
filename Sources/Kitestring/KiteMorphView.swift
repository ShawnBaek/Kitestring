#if os(iOS)
import ObjectiveC
import UIKit

/// Turns one view into another, element by element. Subviews with the same `kiteID`
/// change position, size, corner radius, colours and font together; the rest fade.
///
///     mini.titleLabel.kiteID = "title"
///     full.titleLabel.kiteID = "title"
///
///     let morph = KiteMorphView(from: mini, to: full)
///     morph.open()              // animate
///     morph.progress = 0.4      // or follow a finger
///     morph.travel = 500        // or let it handle the drag
///
/// Both views fill the bounds. Give every visible element an ID, also those that
/// exist on one side only.
public final class KiteMorphView: UIView {
    public let from: UIView
    public let to: UIView
    /// Timing per `kiteID`. Elements without one use the whole transition.
    public var timing: [AnyHashable: KiteTiming] = [:]
    /// Points the finger moves up to open completely. `nil` turns dragging off.
    public var travel: CGFloat? {
        didSet { pan.isEnabled = travel != nil }
    }
    /// Spring, haptics and drag state behind `progress`.
    public let driver = KiteProgress()

    public var progress: Double = 0 {
        didSet { render() }
    }

    private let stage = UIView()
    private let pan = UIPanGestureRecognizer()
    private var elements: [Element] = []

    public init(from: UIView, to: UIView) {
        self.from = from
        self.to = to
        super.init(frame: .zero)
        for view in [from, to, stage] {
            view.frame = bounds
            view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            view.translatesAutoresizingMaskIntoConstraints = true
            addSubview(view)
        }
        stage.isUserInteractionEnabled = false
        pan.isEnabled = false
        pan.addTarget(self, action: #selector(panned))
        addGestureRecognizer(pan)
        driver.onChange = { [weak self] in self?.progress = $0 }
        render()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    public func open(_ open: Bool = true, animated: Bool = true) {
        driver.open(open, animated: animated)
    }

    public override func layoutSubviews() {
        super.layoutSubviews()
        clearStage()
        render()
    }

    @objc private func panned() {
        guard let travel, travel != 0 else { return }
        switch pan.state {
        case .began:
            pan.setTranslation(.zero, in: self)
            driver.beginDrag()
        case .changed:
            driver.drag(by: -pan.translation(in: self).y / travel)
        case .ended:
            driver.endDrag(velocity: -pan.velocity(in: self).y / travel)
        case .cancelled, .failed:
            driver.endDrag(velocity: 0)
        default:
            break
        }
    }

    private func clearStage() {
        elements = []
        stage.subviews.forEach { $0.removeFromSuperview() }
    }

    private func render() {
        if UIAccessibility.isReduceMotionEnabled {
            // Cross-fade in place.
            clearStage()
            from.isHidden = progress >= 1
            to.isHidden = progress <= 0
            from.alpha = 1 - min(max(progress, 0), 1)
            to.alpha = min(max(progress, 0), 1)
            return
        }
        from.alpha = 1
        to.alpha = 1
        let isResting = progress == 0 || progress == 1
        from.isHidden = progress != 0
        to.isHidden = progress != 1
        if isResting { return clearStage() }
        if elements.isEmpty { buildStage() }
        for element in elements { element.render(progress) }
    }

    /// Copies every element into one flat layer, so that a moving card does not
    /// drag the elements inside it along.
    private func buildStage() {
        for view in [from, to] {
            view.isHidden = false
            view.layoutIfNeeded()
        }
        let (a, b) = (from.kiteElements, to.kiteElements)
        for (id, view) in a {
            let partner = b.first { $0.id == id }?.view
            elements.append(Element(from: view, to: partner, in: self, timing: timing[id] ?? KiteTiming()))
        }
        for (id, view) in b where !a.contains(where: { $0.id == id }) {
            elements.append(Element(from: nil, to: view, in: self, timing: timing[id] ?? KiteTiming()))
        }
        elements.forEach { stage.addSubview($0.box) }
        from.isHidden = true
        to.isHidden = true
    }
}

extension UIView {
    /// Pairs this view with the one that has the same ID on the other side of a `KiteMorphView`.
    public var kiteID: AnyHashable? {
        get { objc_getAssociatedObject(self, &kiteIDKey) as? AnyHashable }
        set { objc_setAssociatedObject(self, &kiteIDKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
    }

    /// Tagged views from back to front.
    fileprivate var kiteElements: [(id: AnyHashable, view: UIView)] {
        (kiteID.map { [($0, self)] } ?? []) + subviews.flatMap(\.kiteElements)
    }
}

@MainActor private var kiteIDKey: UInt8 = 0

/// One moving element: a box with interpolated styling, and the content on top of it.
@MainActor
private final class Element {
    let box = UIView()
    private let from: Look?
    private let to: Look?
    private let timing: KiteTiming
    private var label: UILabel?
    private var pictures: [(view: UIImageView, look: Look, isTo: Bool)] = []
    private let traits: UITraitCollection

    init(from: UIView?, to: UIView?, in space: UIView, timing: KiteTiming) {
        self.from = from.map { Look($0, in: space) }
        self.to = to.map { Look($0, in: space) }
        self.timing = timing
        traits = space.traitCollection
        box.layer.cornerCurve = .continuous

        if let a = from as? UILabel, let b = to as? UILabel, a.text == b.text {
            // The same text changes its real font size, weight and colour.
            let label = UILabel()
            label.text = b.text
            label.textAlignment = b.textAlignment
            label.numberOfLines = b.numberOfLines
            label.lineBreakMode = b.lineBreakMode
            box.addSubview(label)
            self.label = label
        } else {
            for (view, look, isTo) in [(from, self.from, false), (to, self.to, true)] {
                guard let view, let look else { continue }
                let picture = UIImageView(image: view.kitePicture())
                pictures.append((picture, look, isTo))
                box.addSubview(picture)
            }
        }
    }

    func render(_ progress: Double) {
        let t = timing(progress)
        guard let a = from ?? to, let b = to ?? from else { return }
        let rect = CGRect(
            x: mix(a.frame.minX, b.frame.minX, t), y: mix(a.frame.minY, b.frame.minY, t),
            width: max(mix(a.frame.width, b.frame.width, t), 0),
            height: max(mix(a.frame.height, b.frame.height, t), 0)
        )
        box.frame = rect
        box.backgroundColor = mix(a.background, b.background, t, in: traits)
        box.layer.cornerRadius = max(mix(a.radius, b.radius, t), 0)
        box.layer.borderWidth = max(mix(a.borderWidth, b.borderWidth, t), 0)
        box.layer.borderColor = mix(a.borderColor, b.borderColor, t, in: traits).cgColor
        box.layer.shadowColor = mix(a.shadowColor, b.shadowColor, t, in: traits).cgColor
        box.layer.shadowOpacity = Float(mix(Double(a.shadowOpacity), Double(b.shadowOpacity), t))
        box.layer.shadowRadius = max(mix(a.shadowRadius, b.shadowRadius, t), 0)
        box.layer.shadowOffset = CGSize(
            width: mix(a.shadowOffset.width, b.shadowOffset.width, t),
            height: mix(a.shadowOffset.height, b.shadowOffset.height, t)
        )
        if box.layer.shadowOpacity > 0 {
            // Saves an offscreen pass per frame.
            box.layer.shadowPath = UIBezierPath(
                roundedRect: box.bounds, cornerRadius: box.layer.cornerRadius
            ).cgPath
        }
        if from == nil { box.alpha = pull(t, from: 0.5, to: 1) }
        if to == nil { box.alpha = 1 - pull(t, from: 0, to: 0.5) }

        if let label, let small = a.font, let large = b.font {
            label.frame = box.bounds
            label.font = mix(small, large, t)
            label.textColor = mix(a.textColor, b.textColor, t, in: traits)
        }
        for (view, look, isTo) in pictures {
            if look.isImage {
                view.frame = box.bounds
                view.contentMode = look.contentMode
                view.layer.cornerRadius = box.layer.cornerRadius
                view.layer.cornerCurve = .continuous
                view.clipsToBounds = true
            } else {
                let scale = look.frame.height > 0 ? rect.height / look.frame.height : 1
                let width = look.frame.width * scale
                view.frame = CGRect(x: (rect.width - width) / 2, y: 0, width: width, height: rect.height)
            }
            guard from != nil, to != nil else { continue }
            if look.isImage {
                view.alpha = isTo ? min(max(t, 0), 1) : 1
            } else {
                view.alpha = isTo ? pull(t, from: 0, to: 0.7) : 1 - pull(t, from: 0.3, to: 1)
            }
        }
    }
}

/// Everything about a view that can change on the way.
@MainActor
private struct Look {
    let frame: CGRect
    let background: UIColor
    let radius, borderWidth, shadowRadius: CGFloat
    let borderColor, shadowColor, textColor: UIColor
    let shadowOpacity: Float
    let shadowOffset: CGSize
    let font: UIFont?
    let isImage: Bool
    let contentMode: UIView.ContentMode

    init(_ view: UIView, in space: UIView) {
        frame = view.convert(view.bounds, to: space)
        background = view.backgroundColor ?? .clear
        radius = view.layer.cornerRadius
        borderWidth = view.layer.borderWidth
        borderColor = view.layer.borderColor.map { UIColor(cgColor: $0) } ?? .clear
        shadowColor = view.layer.shadowColor.map { UIColor(cgColor: $0) } ?? .black
        shadowRadius = view.layer.shadowRadius
        shadowOpacity = view.layer.shadowOpacity
        shadowOffset = view.layer.shadowOffset
        let label = view as? UILabel
        font = label?.font
        textColor = label?.textColor ?? .clear
        isImage = (view as? UIImageView)?.image != nil
        contentMode = view.contentMode
    }
}

@MainActor
private extension UIView {
    /// This view's own content, without its background or the tagged views inside it.
    func kitePicture() -> UIImage? {
        if let image = (self as? UIImageView)?.image { return image }
        guard bounds.width > 0, bounds.height > 0 else { return nil }
        let inner = subviews.flatMap(\.kiteElements).map(\.view).filter { !$0.isHidden }
        let (color, radius, border, shadow) =
            (backgroundColor, layer.cornerRadius, layer.borderWidth, layer.shadowOpacity)
        inner.forEach { $0.isHidden = true }
        backgroundColor = .clear
        layer.borderWidth = 0
        layer.shadowOpacity = 0
        defer {
            inner.forEach { $0.isHidden = false }
            backgroundColor = color
            layer.cornerRadius = radius
            layer.borderWidth = border
            layer.shadowOpacity = shadow
        }
        return UIGraphicsImageRenderer(bounds: bounds).image { layer.render(in: $0.cgContext) }
    }
}

/// System fonts also change weight; other fonts change size.
private func mix(_ a: UIFont, _ b: UIFont, _ t: Double) -> UIFont {
    let size = max(mix(a.pointSize, b.pointSize, t), 1)
    func weight(_ font: UIFont) -> CGFloat? {
        guard font.fontName.hasPrefix(".SFUI") else { return nil }
        let traits = font.fontDescriptor.object(forKey: .traits) as? [UIFontDescriptor.TraitKey: Any]
        return traits?[.weight] as? CGFloat
    }
    if let from = weight(a), let to = weight(b), from != to {
        return .systemFont(ofSize: size, weight: UIFont.Weight(mix(from, to, min(max(t, 0), 1))))
    }
    return b.withSize(size)
}
#endif
