import AVFoundation

/// Manages the front camera and publishes one `PoseFrame` per analyzed frame.
///
/// Frames arrive on a dedicated dispatch queue (thread), off the main thread.
/// `@unchecked Sendable`: we promise the compiler that the object is thread-safe,
/// because all mutable state is only touched from `sessionQueue`.
nonisolated final class CameraController: NSObject, @unchecked Sendable {
    enum SetupError: Error {
        case noCamera
        case configurationFailed
    }

    let session = AVCaptureSession()
    /// Asynchronous stream of poses: read it with `for await frame in camera.frames`.
    let frames: AsyncStream<PoseFrame>

    private let continuation: AsyncStream<PoseFrame>.Continuation
    private let sessionQueue = DispatchQueue(label: "camera.session")
    private let videoQueue = DispatchQueue(label: "camera.video")
    private let detector = PoseDetector()
    private var isConfigured = false

    override init() {
        // Only keep the latest pose if the UI falls behind.
        (frames, continuation) = AsyncStream.makeStream(of: PoseFrame.self,
                                                        bufferingPolicy: .bufferingNewest(1))
        super.init()
    }

    /// Requests camera permission (shows the system prompt the first time).
    static func requestAccess() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: true
        case .notDetermined: await AVCaptureDevice.requestAccess(for: .video)
        default: false
        }
    }

    func start() async throws {
        try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, Error>) in
            sessionQueue.async {
                do {
                    if !self.isConfigured {
                        try self.configure()
                        self.isConfigured = true
                    }
                    if !self.session.isRunning { self.session.startRunning() }
                    done.resume()
                } catch {
                    done.resume(throwing: error)
                }
            }
        }
    }

    func stop() {
        sessionQueue.async {
            if self.session.isRunning { self.session.stopRunning() }
        }
    }

    private func configure() throws {
        session.beginConfiguration()
        // `defer`: runs when the function exits, even if an error is thrown.
        defer { session.commitConfiguration() }

        session.sessionPreset = .hd1280x720

        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front)
        else { throw SetupError.noCamera }
        let input = try AVCaptureDeviceInput(device: device)
        guard session.canAddInput(input) else { throw SetupError.configurationFailed }
        session.addInput(input)

        let output = AVCaptureVideoDataOutput()
        output.alwaysDiscardsLateVideoFrames = true
        output.setSampleBufferDelegate(self, queue: videoQueue)
        guard session.canAddOutput(output) else { throw SetupError.configurationFailed }
        session.addOutput(output)

        // Upright (portrait) and mirrored frames, like the front camera preview.
        if let connection = output.connection(with: .video) {
            if connection.isVideoRotationAngleSupported(90) { connection.videoRotationAngle = 90 }
            if connection.isVideoMirroringSupported {
                connection.automaticallyAdjustsVideoMirroring = false
                connection.isVideoMirrored = true
            }
        }
    }
}

extension CameraController: AVCaptureVideoDataOutputSampleBufferDelegate {
    /// Called by AVFoundation for every frame, on `videoQueue`.
    nonisolated func captureOutput(_ output: AVCaptureOutput,
                                   didOutput sampleBuffer: CMSampleBuffer,
                                   from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let time = CMSampleBufferGetPresentationTimeStamp(sampleBuffer).seconds
        continuation.yield(detector.detect(in: pixelBuffer, timestamp: time))
    }
}
