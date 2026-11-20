import Observation

/// Connects the camera to the challenge logic and exposes the state to the screen.
///
/// `@Observable`: SwiftUI automatically redraws the views that read a property
/// when it changes. The class runs on the main thread (the project's default isolation).
@Observable
final class ChallengeViewModel {
    enum CameraState {
        case starting, running, denied, unavailable
    }

    private(set) var counter = RepCounter()
    private(set) var lastFrame: PoseFrame?
    private(set) var cameraState: CameraState = .starting

    let camera = CameraController()
    private let classifier = PoseClassifier()

    /// Starts the camera, then processes poses until the task is cancelled.
    func run() async {
        guard await CameraController.requestAccess() else {
            cameraState = .denied
            return
        }
        do {
            try await camera.start()
        } catch {
            cameraState = .unavailable
            return
        }
        cameraState = .running

        for await frame in camera.frames {
            lastFrame = frame
            counter.process(classifier.read(frame), at: frame.timestamp)
        }
    }

    func stop() {
        camera.stop()
    }

    func restart() {
        counter = RepCounter()
    }
}
