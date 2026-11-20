import SwiftUI

/// Draws the detected skeleton on top of the camera preview.
struct SkeletonOverlay: View {
    let frame: PoseFrame?

    private static let bones: [(Joint, Joint)] = [
        (.leftShoulder, .rightShoulder),
        (.leftShoulder, .leftElbow), (.leftElbow, .leftWrist),
        (.rightShoulder, .rightElbow), (.rightElbow, .rightWrist),
        (.leftShoulder, .leftHip), (.rightShoulder, .rightHip),
        (.leftHip, .rightHip),
        (.leftHip, .leftKnee), (.leftKnee, .leftAnkle),
        (.rightHip, .rightKnee), (.rightKnee, .rightAnkle),
    ]

    var body: some View {
        // `Canvas`: a free-form drawing area, like a 2D graphics context.
        Canvas { context, size in
            guard let frame, frame.imageSize.width > 0 else { return }
            let toView = { (p: CGPoint) in
                Self.viewPoint(p, imageSize: frame.imageSize, viewSize: size)
            }

            var bonesPath = Path()
            for (a, b) in Self.bones {
                if let pa = frame[a], let pb = frame[b] {
                    bonesPath.move(to: toView(pa))
                    bonesPath.addLine(to: toView(pb))
                }
            }
            context.stroke(bonesPath, with: .color(.green), lineWidth: 4)

            for point in frame.joints.values {
                let c = toView(point)
                let dot = Path(ellipseIn: CGRect(x: c.x - 6, y: c.y - 6, width: 12, height: 12))
                context.fill(dot, with: .color(.yellow))
            }
        }
        .allowsHitTesting(false)
    }

    /// Converts a Vision point (0…1, origin at bottom left) into a screen point,
    /// using the same aspect-fill framing as the camera preview.
    nonisolated static func viewPoint(_ p: CGPoint, imageSize: CGSize, viewSize: CGSize) -> CGPoint {
        let scale = max(viewSize.width / imageSize.width, viewSize.height / imageSize.height)
        let drawnWidth = imageSize.width * scale
        let drawnHeight = imageSize.height * scale
        let offsetX = (viewSize.width - drawnWidth) / 2
        let offsetY = (viewSize.height - drawnHeight) / 2
        return CGPoint(x: offsetX + p.x * drawnWidth,
                       y: offsetY + (1 - p.y) * drawnHeight)
    }
}
