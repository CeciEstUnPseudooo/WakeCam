import CoreVideo
import Vision

/// Runs Vision on a camera frame and returns the body joints.
nonisolated struct PoseDetector: Sendable {
    var minConfidence: Float = ChallengeConfig.standard.minJointConfidence

    func detect(in pixelBuffer: CVPixelBuffer, timestamp: TimeInterval) -> PoseFrame {
        let imageSize = CGSize(width: CVPixelBufferGetWidth(pixelBuffer),
                               height: CVPixelBufferGetHeight(pixelBuffer))
        var frame = PoseFrame(joints: [:], timestamp: timestamp, imageSize: imageSize)

        // The frame is already upright (rotated by the camera), hence `.up`.
        let request = VNDetectHumanBodyPoseRequest()
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up)
        // `try?`: on error, we get nil instead of throwing.
        guard (try? handler.perform([request])) != nil,
              let observation = request.results?.first,
              let points = try? observation.recognizedPoints(.all)
        else { return frame }

        for joint in Joint.allCases {
            if let point = points[joint.visionName], point.confidence >= minConfidence {
                frame.joints[joint] = point.location
            }
        }
        return frame
    }
}

/// `extension`: adds code to an existing type, here the mapping to Vision joint names.
private nonisolated extension Joint {
    var visionName: VNHumanBodyPoseObservation.JointName {
        switch self {
        case .nose: .nose
        case .leftShoulder: .leftShoulder
        case .rightShoulder: .rightShoulder
        case .leftElbow: .leftElbow
        case .rightElbow: .rightElbow
        case .leftWrist: .leftWrist
        case .rightWrist: .rightWrist
        case .leftHip: .leftHip
        case .rightHip: .rightHip
        case .leftKnee: .leftKnee
        case .rightKnee: .rightKnee
        case .leftAnkle: .leftAnkle
        case .rightAnkle: .rightAnkle
        }
    }
}
