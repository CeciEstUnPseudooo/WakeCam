import SwiftUI

/// Challenge screen: camera + skeleton + "n / 10" counter.
struct ChallengeView: View {
    /// `@State`: the view owns this model and keeps it across redraws.
    @State private var model = ChallengeViewModel()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            switch model.cameraState {
            case .starting, .running:
                CameraPreview(session: model.camera.session).ignoresSafeArea()
                SkeletonOverlay(frame: model.lastFrame).ignoresSafeArea()
                hud
            case .denied:
                message("Camera access denied.\nEnable it in Settings › Privacy & Security › Camera.")
            case .unavailable:
                message("Camera unavailable.\n(The simulator has no camera: test on an iPhone.)")
            }
        }
        // `.task` starts async work when the view appears and cancels it when it disappears.
        .task { await model.run() }
        .onDisappear { model.stop() }
    }

    private var hud: some View {
        VStack(spacing: 16) {
            Text("\(model.counter.count) / \(model.counter.config.targetReps)")
                .font(.system(size: 72, weight: .bold, design: .rounded))
                .monospacedDigit()

            Spacer()

            Text(statusText)
                .font(.title2.bold())
                .multilineTextAlignment(.center)

            if model.counter.isCompleted {
                Button("Restart") { model.restart() }
                    .buttonStyle(.borderedProminent)
            } else {
                armIndicator
            }
        }
        .foregroundStyle(.white)
        .shadow(radius: 4)
        .padding()
    }

    private var armIndicator: some View {
        HStack(spacing: 12) {
            pill("DOWN", active: model.counter.position == .down)
            pill("UP", active: model.counter.position == .up)
        }
    }

    private func pill(_ title: String, active: Bool) -> some View {
        Text(title)
            .font(.headline)
            .padding(.horizontal, 24)
            .padding(.vertical, 10)
            .background(active ? Color.green : Color.white.opacity(0.2), in: Capsule())
    }

    private func message(_ text: String) -> some View {
        Text(text)
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .padding()
    }

    private var statusText: String {
        switch model.counter.status {
        case .waitingForPerson: "Stand 2–3 m away, whole body visible"
        case .paused(.notStanding): "Get up!"
        case .paused(.outOfFrame): "Step back into the frame"
        case .completed: "Well done, challenge complete!"
        case .active:
            switch model.counter.position {
            case .down: "Hands above your head!"
            case .up: "Bring your hands down"
            case .between, nil: "Start with your arms down"
            }
        }
    }
}

#Preview {
    ChallengeView()
}
