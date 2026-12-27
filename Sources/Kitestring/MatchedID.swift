#if os(iOS)
import ObjectiveC
import UIKit

extension UIView {
    /// Pairs this view with the one that has the same ID on the other screen of a
    /// `present(_:kite:)`, or on the other side of a `KiteMorphView`.
    public var matchedID: AnyHashable? {
        get { objc_getAssociatedObject(self, &kiteIDKey) as? AnyHashable }
        set { objc_setAssociatedObject(self, &kiteIDKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
    }
}

@MainActor private var kiteIDKey: UInt8 = 0
#endif
