import Foundation

/// State machine that counts DOWN → UP → DOWN reps.
///
/// Pure logic: give it a frame reading and its timestamp, and it updates the count.
/// It's a `struct` (value type): methods that modify it are marked `mutating`.
nonisolated struct RepCounter: Sendable {
    enum Status: Sendable, Equatable {
        /// No one has been seen yet.
        case waitingForPerson
        case active
        case paused(PauseReason)
        case completed
    }

    enum PauseReason: Sendable, Equatable {
        case notStanding
        case outOfFrame
    }

    let config: ChallengeConfig

    /// `private(set)`: readable from outside, writable only here.
    private(set) var count = 0
    private(set) var status: Status = .waitingForPerson
    /// Confirmed arm position (after N consecutive frames). `nil` = unknown.
    private(set) var position: ArmPosition?

    private var candidate: ArmPosition?
    private var candidateStreak = 0
    /// Last time the arms were seen DOWN (start of the current rep).
    private var lastDownTime: TimeInterval?
    /// Last time a person was visible.
    private var lastSeenTime: TimeInterval?

    init(config: ChallengeConfig = .standard) {
        self.config = config
    }

    var isCompleted: Bool { status == .completed }

    mutating func process(_ reading: FrameReading, at time: TimeInterval) {
        guard status != .completed else { return }

        switch reading {
        case .noPerson:
            resetStreak()
            if let lastSeenTime, time - lastSeenTime > config.outOfFrameGrace {
                pause(.outOfFrame)
            }
        case .incomplete:
            lastSeenTime = time
            resetStreak()
        case .notStanding:
            lastSeenTime = time
            pause(.notStanding)
        case .arms(let arms):
            lastSeenTime = time
            status = .active
            handle(arms, at: time)
        }
    }

    // MARK: - Private

    private mutating func handle(_ arms: ArmPosition, at time: TimeInterval) {
        // In-between zone: no state change, and the streak is broken.
        guard arms != .between else {
            resetStreak()
            return
        }

        if arms == position {
            resetStreak()
            if arms == .down { lastDownTime = time }
            return
        }

        if arms == candidate {
            candidateStreak += 1
        } else {
            candidate = arms
            candidateStreak = 1
        }

        if candidateStreak >= config.framesToConfirm {
            confirm(arms, at: time)
        }
    }

    private mutating func confirm(_ arms: ArmPosition, at time: TimeInterval) {
        let previous = position
        position = arms
        resetStreak()

        guard arms == .down else { return }

        // Back DOWN after UP: that's a rep, unless it was too fast.
        if previous == .up, let lastDownTime, time - lastDownTime >= config.minRepDuration {
            count += 1
            if count >= config.targetReps { status = .completed }
        }
        lastDownTime = time
    }

    /// Pause: the count is kept, but counting must restart from a confirmed DOWN position.
    private mutating func pause(_ reason: PauseReason) {
        status = .paused(reason)
        position = nil
        lastDownTime = nil
        resetStreak()
    }

    private mutating func resetStreak() {
        candidate = nil
        candidateStreak = 0
    }
}
