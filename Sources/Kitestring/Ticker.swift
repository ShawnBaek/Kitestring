#if os(iOS)
import UIKit

/// Calls back on every frame until released. All tickers share one display link,
/// as Apple recommends, and the link only exists while something moves.
@MainActor
package final class Ticker {
    fileprivate let tick: @MainActor (Double) -> Void

    package init(_ tick: @escaping @MainActor (Double) -> Void) {
        self.tick = tick
        FrameClock.shared.add(self)
    }
}

@MainActor
private final class FrameClock: NSObject {
    static let shared = FrameClock()

    private struct Entry { weak var ticker: Ticker? }
    private var entries: [Entry] = []
    private var link: CADisplayLink?
    private var last: CFTimeInterval?

    func add(_ ticker: Ticker) {
        entries.append(Entry(ticker: ticker))
        guard link == nil else { return }
        let link = CADisplayLink(target: self, selector: #selector(step))
        // Apple's range for high-impact motion such as presenting a sheet.
        // Displays limited to 60 Hz run at 60.
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 80, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    @objc private func step(_ link: CADisplayLink) {
        // Aim for the moment this frame is shown, at any refresh rate.
        let time = link.targetTimestamp - (last ?? link.timestamp)
        last = link.targetTimestamp
        // A long hitch should pause the motion rather than skip it.
        let step = min(max(time, 0), 1.0 / 15)
        for entry in entries { entry.ticker?.tick(step) }

        entries.removeAll { $0.ticker == nil }
        if entries.isEmpty {
            link.invalidate()
            self.link = nil
            last = nil
        }
    }
}
#endif
