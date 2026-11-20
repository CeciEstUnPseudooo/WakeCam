import CoreGraphics
import Testing
@testable import ReveilCamera

struct PoseClassifierTests {
    let classifier = PoseClassifier()

    @Test func armsDownUpAndBetween() {
        #expect(classifier.read(PoseFactory.armsDown) == .arms(.down))
        #expect(classifier.read(PoseFactory.armsUp) == .arms(.up))
        #expect(classifier.read(PoseFactory.armsBetween) == .arms(.between))
    }

    @Test func oneHandUpIsNotUp() {
        var frame = PoseFactory.armsUp
        frame.joints[.leftWrist] = CGPoint(x: 0.35, y: 0.45)
        #expect(classifier.read(frame) == .arms(.between))
    }

    @Test func emptyFrameMeansNoPerson() {
        #expect(classifier.read(PoseFrame(joints: [:], timestamp: 0)) == .noPerson)
    }

    @Test func missingWristIsIgnored() {
        var frame = PoseFactory.armsDown
        frame.joints[.rightWrist] = nil
        #expect(classifier.read(frame) == .incomplete)
    }

    @Test func missingKneesMeansNotStanding() {
        var frame = PoseFactory.armsUp
        frame.joints[.leftKnee] = nil
        #expect(classifier.read(frame) == .notStanding)
    }

    @Test func sittingMeansNotStanding() {
        // Knees at hip height: horizontal thighs.
        var frame = PoseFactory.armsUp
        frame.joints[.leftKnee] = CGPoint(x: 0.45, y: 0.39)
        frame.joints[.rightKnee] = CGPoint(x: 0.55, y: 0.39)
        #expect(classifier.read(frame) == .notStanding)
    }

    @Test func lyingMeansNotStanding() {
        // Lying down: hips at the same level as the shoulders.
        var frame = PoseFactory.armsDown
        frame.joints[.leftHip] = CGPoint(x: 0.3, y: 0.6)
        frame.joints[.rightHip] = CGPoint(x: 0.3, y: 0.62)
        #expect(classifier.read(frame) == .notStanding)
    }

    @Test func thresholdsScaleWithShoulderWidth() {
        // Same pose, person twice as close: everything is scaled by 2 around the center.
        let near = PoseFactory.armsUp.joints.mapValues {
            CGPoint(x: 0.5 + ($0.x - 0.5) * 2, y: 0.5 + ($0.y - 0.5) * 2)
        }
        #expect(classifier.read(PoseFrame(joints: near, timestamp: 0)) == .arms(.up))
    }
}
