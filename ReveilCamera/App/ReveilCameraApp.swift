import SwiftUI

/// App entry point (`@main`). For step 2, it opens the challenge screen directly.
@main
struct ReveilCameraApp: App {
    var body: some Scene {
        WindowGroup {
            ChallengeView()
        }
    }
}
