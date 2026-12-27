import Kitestring
import SwiftUI
import UIKit

/// Logs frame times while the app runs. Turn it on with the launch argument `-FrameMeter YES`.
@MainActor
final class FrameMeter: NSObject {
    static let shared = FrameMeter()
    private var link: CADisplayLink?
    private var observer: CFRunLoopObserver?
    private var last: CFTimeInterval?
    private var woke = CACurrentMediaTime()
    private var gaps: [Double] = []
    private var work: [Double] = []
    private var cpu: [Double] = []
    private var wokeCPU: UInt64 = 0
    /// What the app is doing, for the log.
    var moment = "start"
    /// How far the transition was when a frame took too long.
    var progress = 0.0

    func startIfAsked() {
        guard UserDefaults.standard.bool(forKey: "FrameMeter"), link == nil else { return }
        let link = CADisplayLink(target: self, selector: #selector(step))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 80, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        self.link = link
        // Main thread time per frame, from waking up to going back to sleep, layout and commit included.
        let activities = CFRunLoopActivity.afterWaiting.rawValue | CFRunLoopActivity.beforeWaiting.rawValue
        observer = CFRunLoopObserverCreateWithHandler(nil, activities, true, CFIndex.max) { [weak self] _, activity in
            MainActor.assumeIsolated {
                guard let self else { return }
                if activity == .afterWaiting {
                    self.woke = CACurrentMediaTime()
                    self.wokeCPU = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
                } else {
                    // CPU time leaves out waiting, so a busy computer does not distort it.
                    let used = Double(clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - self.wokeCPU) / 1e6
                    self.cpu.append(used)
                    // More than a whole frame at 120 Hz.
                    if used > 8.3 { NSLog("FrameMeter slow turn: %.1f ms cpu, %@ at %.2f", used, self.moment, self.progress) }
                    self.work.append((CACurrentMediaTime() - self.woke) * 1000)
                }
            }
        }
        CFRunLoopAddObserver(CFRunLoopGetMain(), observer, .commonModes)
    }

    @objc private func step(_ link: CADisplayLink) {
        if let last { gaps.append((link.timestamp - last) * 1000) }
        last = link.timestamp
        guard gaps.count >= 60 else { return }
        let (sorted, cpus) = (work.sorted(), cpu.sorted())
        let frame = link.duration * 1000
        let late = gaps.filter { $0 > frame * 1.5 }.count
        NSLog(
            "FrameMeter %3.0f Hz | late %d/%d | main thread ms: median %.2f, p95 %.2f, max %.2f | cpu ms: p95 %.2f, max %.2f",
            1000 / frame, late, gaps.count, sorted[sorted.count / 2], sorted[sorted.count * 95 / 100], sorted.last ?? 0,
            cpus[cpus.count * 95 / 100], cpus.last ?? 0
        )
        gaps = []
        work = []
        cpu = []
    }
}

/// Tells the meter how far the transition around it is.
struct ProgressProbe: View {
    @Environment(\.kiteProgress) private var progress

    var body: some View {
        let _ = FrameMeter.shared.progress = progress
        Color.clear.frame(width: 0, height: 0)
    }
}

/// Opens and closes a screen by itself, so that runs can be compared: `-Rehearse stays`.
@MainActor
enum Rehearsal {
    /// `-Cold YES` opens the first page without preparing it, to compare.
    static var isCold: Bool { UserDefaults.standard.bool(forKey: "Cold") }
    static var name: String? { UserDefaults.standard.string(forKey: "Rehearse") }

    /// `-Slow YES` stretches the motion, to catch it halfway by hand.
    static var motion: Kite {
        UserDefaults.standard.bool(forKey: "Slow") ? .rise.with(\.duration, 5) : .rise
    }

    /// `-Pause 0.12` changes direction long before the motion has ended.
    static func run(_ steps: [(String, () -> Void)], rounds: Int = 4, pause: Double = 0.9) async {
        let asked = UserDefaults.standard.double(forKey: "Pause")
        let pause = asked > 0 ? asked : pause
        let askedRounds = UserDefaults.standard.integer(forKey: "Rounds")
        let rounds = askedRounds > 0 ? askedRounds : rounds
        try? await Task.sleep(for: .seconds(2))
        for round in 1...rounds {
            for (name, action) in steps {
                FrameMeter.shared.moment = "\(name) \(round)"
                action()
                try? await Task.sleep(for: .seconds(pause))
            }
        }
        FrameMeter.shared.moment = "done"
        NSLog("FrameMeter rehearsal done")
    }
}
