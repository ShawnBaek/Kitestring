#if os(iOS)
import ObjectiveC
import UIKit

extension UIScrollView {
    /// Lets a cell arrive with a motion the first time its place is shown.
    /// Cells that come together follow one after the other.
    ///
    ///     override func collectionView(
    ///         _ collectionView: UICollectionView, willDisplay cell: UICollectionViewCell, forItemAt indexPath: IndexPath
    ///     ) {
    ///         collectionView.show(cell, at: indexPath)
    ///     }
    ///
    /// The same for `UITableView`. Moves the cell's `contentView`, because the list itself
    /// controls the cell. Cells that fly past in a fast scroll are simply there.
    public func show(_ cell: UIView, at indexPath: IndexPath, _ appear: Kite = .rise, gap: Double = 0.04) {
        let content = (cell as? UICollectionViewCell)?.contentView ?? (cell as? UITableViewCell)?.contentView ?? cell
        let arrivals = objc_getAssociatedObject(self, &CellArrivals.key) as? CellArrivals ?? CellArrivals()
        objc_setAssociatedObject(self, &CellArrivals.key, arrivals, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        // The cell may have been in the middle of another arrival when it was reused.
        content.kiteSettle()
        if let turn = arrivals.turn(for: indexPath, at: CACurrentMediaTime(), offset: contentOffset) {
            content.isHidden = true
            content.show(appear, after: Double(turn) * gap)
        }
    }

    /// Lets every cell arrive again, such as after loading other content.
    public func resetShownCells() {
        objc_setAssociatedObject(self, &CellArrivals.key, nil, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }
}

/// Decides which cells arrive, and in which order.
final class CellArrivals {
    static var key: UInt8 = 0
    private var seen = Set<IndexPath>()
    private var last: (time: Double, offset: CGPoint)?
    private var turn = 0
    private var isFast = false

    /// The place in the row of cells that arrive together. `nil` if the cell should just be there.
    func turn(for indexPath: IndexPath, at time: Double, offset: CGPoint) -> Int? {
        defer { seen.insert(indexPath) }
        if let last, time - last.time < 0.03 {
            turn += 1
        } else {
            turn = 0
            // In points per second, since the cells before these.
            isFast = last.map { hypot(offset.x - $0.offset.x, offset.y - $0.offset.y) / (time - $0.time) > 2500 } ?? false
            last = (time, offset)
        }
        return seen.contains(indexPath) || isFast ? nil : min(turn, 12)
    }
}

// MARK: - Press

extension UICollectionViewCell {
    /// Lets the cell give a little under the finger. Call it once, when the cell is made.
    ///
    /// The system still decides what counts as a press, so scrolling does not set it off.
    public func shrinkOnPress(scale: Double = 0.96, haptic: Haptic? = nil) {
        let observation = observe(\.isHighlighted, options: [.new, .old]) { [weak self] _, change in
            MainActor.assumeIsolated {
                guard let isPressed = change.newValue, isPressed != change.oldValue else { return }
                if isPressed { haptic?.play() }
                self?.press(isPressed, scale)
            }
        }
        objc_setAssociatedObject(self, &pressKey, observation, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }
}

extension UIControl {
    /// Lets a button give a little under the finger. Call it once.
    ///
    /// Changes `transform`, so do not use it on a control that also uses `kite`.
    public func shrinkOnPress(scale: Double = 0.96, haptic: Haptic? = nil) {
        addAction(UIAction(identifier: .init("kitestring.down")) { [weak self] _ in
            haptic?.play()
            self?.press(true, scale)
        }, for: [.touchDown, .touchDragEnter])
        addAction(UIAction(identifier: .init("kitestring.up")) { [weak self] _ in
            self?.press(false, scale)
        }, for: [.touchUpInside, .touchUpOutside, .touchDragExit, .touchCancel])
    }
}

private var pressKey: UInt8 = 0

extension UIView {
    fileprivate func press(_ isPressed: Bool, _ scale: Double) {
        let transform = isPressed && !UIAccessibility.isReduceMotionEnabled
            ? CGAffineTransform(scaleX: scale, y: scale) : .identity
        UIView.animate(pace: isPressed ? .breeze : .gust) { self.transform = transform }
    }
}
#endif
