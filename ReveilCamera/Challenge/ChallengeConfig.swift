import Foundation

/// All challenge constants, grouped in one place.
///
/// `nonisolated`: by default the project isolates all code to the main thread
/// (`MainActor`). These pure-logic types must be usable from any thread
/// (camera, tests), so we opt them out of that isolation.
nonisolated struct ChallengeConfig: Sendable {
    /// Number of reps needed to complete the challenge.
    var targetReps = 10
    /// Minimum Vision confidence to keep a body joint.
    var minJointConfidence: Float = 0.5
    /// DOWN: wrist below `y_shoulder − downMarginRatio · L`.
    var downMarginRatio = 0.10
    /// UP: wrist above `y_nose + upMarginRatio · L`.
    var upMarginRatio = 0.50
    /// Minimum vertical hip → knee gap (in multiples of L) to count as "standing".
    /// When sitting, the thighs are horizontal and this gap drops toward 0.
    var minHipKneeGapRatio = 0.50
    /// Number of consecutive frames needed to confirm a state change.
    var framesToConfirm = 3
    /// Minimum duration of a rep (seconds).
    var minRepDuration: TimeInterval = 0.4
    /// Tolerated absence before pausing as "out of frame" (seconds).
    var outOfFrameGrace: TimeInterval = 2.0

    static let standard = ChallengeConfig()
}
