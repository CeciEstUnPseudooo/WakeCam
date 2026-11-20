import Testing
@testable import ReveilCamera

/// Simulates a 30 fps camera feed.
private struct Feeder {
    var counter = RepCounter()
    var time = 0.0
    let frameDuration = 1.0 / 30

    mutating func feed(_ reading: FrameReading, frames: Int = 1) {
        for _ in 0..<frames {
            counter.process(reading, at: time)
            time += frameDuration
        }
    }

    /// A "normal" rep: 0.5 s up, 0.5 s down.
    mutating func doRep() {
        feed(.arms(.up), frames: 15)
        feed(.arms(.down), frames: 15)
    }
}

struct RepCounterTests {
    @Test func countsOneRep() {
        var f = Feeder()
        f.feed(.arms(.down), frames: 10)
        #expect(f.counter.position == .down)
        f.doRep()
        #expect(f.counter.count == 1)
        #expect(f.counter.status == .active)
    }

    @Test func stateNeedsThreeConsecutiveFrames() {
        var f = Feeder()
        f.feed(.arms(.down), frames: 10)
        f.feed(.arms(.up), frames: 2)
        #expect(f.counter.position == .down)
        f.feed(.arms(.up), frames: 1)
        #expect(f.counter.position == .up)
    }

    @Test func glitchFramesDoNotCount() {
        var f = Feeder()
        f.feed(.arms(.down), frames: 10)
        for _ in 0..<5 {
            f.feed(.arms(.up), frames: 2)
            f.feed(.arms(.between), frames: 1)
        }
        f.feed(.arms(.down), frames: 10)
        #expect(f.counter.count == 0)
    }

    @Test func betweenZoneKeepsState() {
        var f = Feeder()
        f.feed(.arms(.down), frames: 10)
        f.feed(.arms(.up), frames: 10)
        f.feed(.arms(.between), frames: 30)
        #expect(f.counter.position == .up)
        f.feed(.arms(.down), frames: 10)
        #expect(f.counter.count == 1)
    }

    @Test func mustStartWithArmsDown() {
        var f = Feeder()
        f.feed(.arms(.up), frames: 10)
        f.feed(.arms(.down), frames: 10)
        #expect(f.counter.count == 0)
        f.doRep()
        #expect(f.counter.count == 1)
    }

    @Test func tooFastRepIsIgnored() {
        var f = Feeder()
        f.feed(.arms(.down), frames: 10)
        // 3 frames up then 3 down ≈ 0.2 s < 0.4 s.
        f.feed(.arms(.up), frames: 3)
        f.feed(.arms(.down), frames: 3)
        #expect(f.counter.count == 0)
        #expect(f.counter.position == .down)
    }

    @Test func tenRepsCompleteTheChallenge() {
        var f = Feeder()
        f.feed(.arms(.down), frames: 10)
        for _ in 0..<10 { f.doRep() }
        #expect(f.counter.count == 10)
        #expect(f.counter.isCompleted)
        f.doRep()
        #expect(f.counter.count == 10)
    }

    @Test func notStandingPausesAndKeepsCount() {
        var f = Feeder()
        f.feed(.arms(.down), frames: 10)
        f.doRep()
        f.feed(.notStanding, frames: 5)
        #expect(f.counter.status == .paused(.notStanding))
        #expect(f.counter.count == 1)

        // When coming back, going straight UP isn't enough: arms must go DOWN first.
        f.feed(.arms(.up), frames: 10)
        f.feed(.arms(.down), frames: 10)
        #expect(f.counter.count == 1)
        f.doRep()
        #expect(f.counter.count == 2)
    }

    @Test func shortAbsenceDoesNotPause() {
        var f = Feeder()
        f.feed(.arms(.down), frames: 10)
        f.feed(.noPerson, frames: 30) // 1 s
        #expect(f.counter.status == .active)
    }

    @Test func longAbsencePausesAndKeepsCount() {
        var f = Feeder()
        f.feed(.arms(.down), frames: 10)
        f.doRep()
        f.feed(.noPerson, frames: 90) // 3 s
        #expect(f.counter.status == .paused(.outOfFrame))
        #expect(f.counter.count == 1)
        f.feed(.arms(.down), frames: 10)
        #expect(f.counter.status == .active)
    }

    @Test func noOneSeenYetStaysWaiting() {
        var f = Feeder()
        f.feed(.noPerson, frames: 300)
        #expect(f.counter.status == .waitingForPerson)
    }

    @Test func classifierAndCounterTogether() {
        let classifier = PoseClassifier()
        var counter = RepCounter()
        var time = 0.0
        for _ in 0..<3 {
            for frame in Array(repeating: PoseFactory.armsDown, count: 15)
                + Array(repeating: PoseFactory.armsBetween, count: 5)
                + Array(repeating: PoseFactory.armsUp, count: 15)
                + Array(repeating: PoseFactory.armsBetween, count: 5) {
                counter.process(classifier.read(frame), at: time)
                time += 1.0 / 30
            }
        }
        for _ in 0..<15 {
            counter.process(classifier.read(PoseFactory.armsDown), at: time)
            time += 1.0 / 30
        }
        #expect(counter.count == 3)
    }
}
