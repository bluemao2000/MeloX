import Foundation

/// iOS 16 stand-in for the subset of SwiftUI's `Spring` (iOS 17) that the
/// lyric renderers use: analytic damped-harmonic-oscillator sampling.
///
/// `value(target:initialVelocity:time:)` starts from 0 and moves toward
/// `target`, matching SwiftUI's semantics. Named distinctly from `Spring`
/// so it cannot collide with a global compatibility shim for other call
/// sites.
struct LyricSpringSolver: Equatable, Sendable {
    let mass: Double
    let stiffness: Double
    let damping: Double

    init(
        mass: Double = 1,
        stiffness: Double,
        damping: Double,
        allowOverDamping: Bool = false
    ) {
        self.mass = mass.isFinite && mass > 0 ? mass : 1
        self.stiffness = stiffness.isFinite && stiffness > 0
            ? stiffness
            : 1
        let resolvedDamping = damping.isFinite && damping >= 0
            ? damping
            : 0
        if allowOverDamping {
            self.damping = resolvedDamping
        } else {
            // SwiftUI clamps to critical damping unless over-damping is
            // explicitly allowed.
            let critical = 2 * (self.mass * self.stiffness).squareRoot()
            self.damping = min(resolvedDamping, critical)
        }
    }

    init(duration: Double, bounce: Double = 0) {
        let resolvedDuration = duration.isFinite && duration > 0
            ? duration
            : 0.5
        let resolvedBounce = bounce.isFinite
            ? min(max(bounce, -1), 1)
            : 0
        let omega = 2 * Double.pi / resolvedDuration
        self.init(
            mass: 1,
            stiffness: omega * omega,
            damping: 2 * omega * (1 - resolvedBounce),
            allowOverDamping: true
        )
    }

    static func snappy(duration: Double = 0.5) -> LyricSpringSolver {
        LyricSpringSolver(duration: duration, bounce: 0)
    }

    private var omega: Double {
        (stiffness / mass).squareRoot()
    }

    private var zeta: Double {
        damping / (2 * (mass * stiffness).squareRoot())
    }

    /// Displacement from 0 toward `target` after `time` seconds, given an
    /// initial velocity in value-units per second.
    func value(
        target: Double,
        initialVelocity: Double,
        time: Double
    ) -> Double {
        guard time > 0, time.isFinite else { return 0 }
        // Solve for x(t) with x(0) = -target in target-relative
        // coordinates, then shift back.
        let x0 = -target
        let v0 = initialVelocity.isFinite ? initialVelocity : 0
        let w = omega
        let z = zeta
        let relative: Double
        if z < 1 {
            let dampedOmega = w * (1 - z * z).squareRoot()
            let decay = exp(-z * w * time)
            let a = x0
            let b = (v0 + z * w * x0) / dampedOmega
            relative = decay
                * (a * cos(dampedOmega * time)
                    + b * sin(dampedOmega * time))
        } else if z == 1 {
            let decay = exp(-w * time)
            relative = decay * (x0 + (v0 + w * x0) * time)
        } else {
            let root = w * (z * z - 1).squareRoot()
            let r1 = -z * w + root
            let r2 = -z * w - root
            let a = (v0 - r2 * x0) / (r1 - r2)
            let b = x0 - a
            relative = a * exp(r1 * time) + b * exp(r2 * time)
        }
        let result = target + relative
        return result.isFinite ? result : target
    }

    func velocity(
        target: Double,
        initialVelocity: Double,
        time: Double
    ) -> Double {
        guard time > 0, time.isFinite else {
            return initialVelocity.isFinite ? initialVelocity : 0
        }
        let x0 = -target
        let v0 = initialVelocity.isFinite ? initialVelocity : 0
        let w = omega
        let z = zeta
        let result: Double
        if z < 1 {
            let dampedOmega = w * (1 - z * z).squareRoot()
            let decay = exp(-z * w * time)
            let a = x0
            let b = (v0 + z * w * x0) / dampedOmega
            result = decay
                * ((b * dampedOmega - z * w * a)
                    * cos(dampedOmega * time)
                    - (a * dampedOmega + z * w * b)
                    * sin(dampedOmega * time))
        } else if z == 1 {
            let decay = exp(-w * time)
            result = decay * (v0 - w * (v0 + w * x0) * time)
        } else {
            let root = w * (z * z - 1).squareRoot()
            let r1 = -z * w + root
            let r2 = -z * w - root
            let a = (v0 - r2 * x0) / (r1 - r2)
            let b = x0 - a
            result = a * r1 * exp(r1 * time)
                + b * r2 * exp(r2 * time)
        }
        return result.isFinite ? result : 0
    }

    /// Approximate time until the spring stays within `epsilon` of the
    /// target. Scans the analytic solution; used only for animation
    /// bookkeeping durations, so a coarse step is fine.
    func settlingDuration(
        target: Double,
        initialVelocity: Double,
        epsilon: Double = 0.001
    ) -> Double {
        let tolerance = max(abs(epsilon), 1e-6)
        let step = 1.0 / 240.0
        let limit = 30.0
        var lastOutside = 0.0
        var time = step
        while time <= limit {
            let offset = abs(
                value(
                    target: target,
                    initialVelocity: initialVelocity,
                    time: time
                ) - target
            )
            if offset > tolerance {
                lastOutside = time
            } else if time - lastOutside > 1 {
                // A full quiet second past the last excursion: settled.
                break
            }
            time += step
        }
        return lastOutside + step
    }
}
