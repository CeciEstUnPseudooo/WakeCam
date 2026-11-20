import CoreGraphics
import Foundation

/// The body joints we care about.
nonisolated enum Joint: CaseIterable, Sendable {
    case nose
    case leftShoulder, rightShoulder
    case leftElbow, rightElbow
    case leftWrist, rightWrist
    case leftHip, rightHip
    case leftKnee, rightKnee
    case leftAnkle, rightAnkle
}

/// The result of pose detection on a camera frame.
///
/// Normalized coordinates (0…1), origin at bottom left, y pointing up (Vision convention).
/// Only reliable enough joints are present: a missing joint = not detected.
nonisolated struct PoseFrame: Sendable, Equatable {
    var joints: [Joint: CGPoint]
    /// Frame timestamp, in seconds.
    var timestamp: TimeInterval
    /// Size of the analyzed image, in pixels (used to draw the skeleton).
    var imageSize: CGSize = .zero

    /// `subscript` lets us write `frame[.nose]` instead of `frame.joints[.nose]`.
    subscript(joint: Joint) -> CGPoint? { joints[joint] }
}
