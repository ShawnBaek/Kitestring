import Foundation

/// A spring that can change target at any time and keeps its current velocity.
struct Spring: Equatable {
    var value: Double
    var target: Double
    var velocity: Double = 0
    var duration: Double = 0.5
    var bounce: Double = 0

    init(_ value: Double) {
        self.value = value
        target = value
    }

    /// Exact solution of the damped spring, so it is stable for any time step.
    mutating func advance(by time: Double) {
        let omega = 2 * Double.pi / max(duration, 0.01)
        let zeta = min(max(1 - bounce, 0.05), 1)
        let x = value - target
        if zeta < 1 {
            let omegaD = omega * (1 - zeta * zeta).squareRoot()
            let b = (velocity + zeta * omega * x) / omegaD
            let decay = exp(-zeta * omega * time)
            let (s, c) = (sin(omegaD * time), cos(omegaD * time))
            let next = decay * (x * c + b * s)
            velocity = -zeta * omega * next + decay * omegaD * (b * c - x * s)
            value = target + next
        } else {
            let b = velocity + omega * x
            let decay = exp(-omega * time)
            let next = (x + b * time) * decay
            velocity = b * decay - omega * next
            value = target + next
        }
    }

    /// Snaps to the target once the rest of the motion is too small to see.
    mutating func settle(within tolerance: Double) -> Bool {
        guard abs(value - target) < tolerance, abs(velocity) < tolerance * 10 else { return false }
        finish()
        return true
    }

    mutating func finish() {
        value = target
        velocity = 0
    }
}
