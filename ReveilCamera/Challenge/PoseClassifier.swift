import CoreGraphics
import Foundation

/// Arm position on a single frame.
nonisolated enum ArmPosition: Sendable, Equatable {
    case down, up
    /// Hysteresis zone between DOWN and UP: does not change the state.
    case between
}

/// What we read from a frame, before any counting logic.
nonisolated enum FrameReading: Sendable, Equatable {
    /// No person detected.
    case noPerson
    /// Missing shoulders, wrists or nose: frame ignored.
    case incomplete
    /// Hips/knees not visible or body not upright: "Get up".
    case notStanding
    case arms(ArmPosition)
}

/// Turns a `PoseFrame` into a `FrameReading` following the spec in docs/PLAN.md §3.
nonisolated struct PoseClassifier: Sendable {
    var config: ChallengeConfig = .standard

    func read(_ frame: PoseFrame) -> FrameReading {
        if frame.joints.isEmpty { return .noPerson }

        // `guard let`: unwraps the optionals, or exits the function if any is nil.
        guard let leftShoulder = frame[.leftShoulder], let rightShoulder = frame[.rightShoulder],
              let leftWrist = frame[.leftWrist], let rightWrist = frame[.rightWrist],
              let nose = frame[.nose]
        else { return .incomplete }

        // Scale L = distance between the shoulders.
        let scale = hypot(leftShoulder.x - rightShoulder.x, leftShoulder.y - rightShoulder.y)
        guard scale > 0 else { return .incomplete }

        guard isStanding(frame, scale: scale) else { return .notStanding }

        let downMargin = config.downMarginRatio * scale
        let isDown = leftWrist.y < leftShoulder.y - downMargin
            && rightWrist.y < rightShoulder.y - downMargin

        let upLimit = nose.y + config.upMarginRatio * scale
        let isUp = leftWrist.y > upLimit && rightWrist.y > upLimit

        if isDown { return .arms(.down) }
        if isUp { return .arms(.up) }
        return .arms(.between)
    }

    /// Hips and knees visible, and shoulders > hips > knees (vertically).
    private func isStanding(_ frame: PoseFrame, scale: CGFloat) -> Bool {
        guard let leftShoulder = frame[.leftShoulder], let rightShoulder = frame[.rightShoulder],
              let leftHip = frame[.leftHip], let rightHip = frame[.rightHip],
              let leftKnee = frame[.leftKnee], let rightKnee = frame[.rightKnee]
        else { return false }

        let shoulderY = (leftShoulder.y + rightShoulder.y) / 2
        let hipY = (leftHip.y + rightHip.y) / 2
        let kneeY = (leftKnee.y + rightKnee.y) / 2

        return shoulderY > hipY && hipY - kneeY > config.minHipKneeGapRatio * scale
    }
}
