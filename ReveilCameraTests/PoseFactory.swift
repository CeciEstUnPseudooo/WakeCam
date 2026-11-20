import CoreGraphics
@testable import ReveilCamera

/// Builds simulated poses for the tests.
///
/// Standing person: shoulders at y = 0.6 (L = 0.2), nose at 0.7, hips at 0.4, knees at 0.2.
/// → DOWN if wrists < 0.58; UP if wrists > 0.8.
enum PoseFactory {
    static func standing(wristsY: CGFloat, time: Double = 0) -> PoseFrame {
        PoseFrame(joints: [
            .nose: CGPoint(x: 0.5, y: 0.7),
            .leftShoulder: CGPoint(x: 0.4, y: 0.6),
            .rightShoulder: CGPoint(x: 0.6, y: 0.6),
            .leftWrist: CGPoint(x: 0.35, y: wristsY),
            .rightWrist: CGPoint(x: 0.65, y: wristsY),
            .leftHip: CGPoint(x: 0.45, y: 0.4),
            .rightHip: CGPoint(x: 0.55, y: 0.4),
            .leftKnee: CGPoint(x: 0.45, y: 0.2),
            .rightKnee: CGPoint(x: 0.55, y: 0.2),
        ], timestamp: time)
    }

    static let armsDown = standing(wristsY: 0.45)
    static let armsUp = standing(wristsY: 0.9)
    static let armsBetween = standing(wristsY: 0.7)
}
