# ReveilCamera — iPhone alarm clock app

iOS alarm app: the alarm rings like a real alarm clock, and to stop it you have to get up
and do **10 reps** of the "hands below shoulders → hands above head" movement
in front of the front camera.

Detailed plan and detection spec: @docs/PLAN.md

## Developer context
- Nathan, engineering student (mechanical engineering), comfortable with Python and C++, **new to Swift / iOS**.
  → Briefly explain new Swift/SwiftUI concepts when they come up.
- Works on a Mac with Xcode.
- **Language**: reply to Nathan in French in the conversation, but write **all repository content in English**
  (code, comments, UI strings, docs, commit messages).
- **Commits**: authored by Nathan only — no `Co-Authored-By` trailer, no mention of Claude/AI.
- Test device: **iPhone 16 running iOS 26.6**.

## Stack
- Swift 6 + SwiftUI, minimum target **iOS 26.0**
- **AlarmKit** (system alarm, bypasses silent mode) + **App Intents** (`LiveActivityIntent`)
- **AVFoundation** (front camera) + **Vision** (`VNDetectHumanBodyPoseRequest`)
- No server, no third-party dependency unless clearly necessary.

## iOS constraints to keep in mind
- The alarm's Stop button is provided by the system and **cannot be removed**.
  Workaround: the `stopIntent` schedules a new alarm at +1 min as long as the challenge isn't completed.
- The secondary button (`secondaryButtonBehavior: .custom`) opens the app on the challenge screen.
- Info.plist: `NSAlarmKitUsageDescription` and `NSCameraUsageDescription` are required.
- AlarmKit, the camera and the anti-Stop loop **can only be tested on the real iPhone**, not in the simulator.

## Conventions
- Pure logic (rep counting, state machine) kept separate from UI and camera,
  in testable types covered by unit tests (Swift Testing).
- Short files, one main type per file.
- Command-line build:
  `xcodebuild -scheme ReveilCamera -destination 'generic/platform=iOS' build`
- Tests (pure logic, on simulator):
  `xcodebuild test -scheme ReveilCamera -destination 'platform=iOS Simulator,name=iPhone 17'`

## Progress
- [x] Planning
- [x] Step 1 — Create the Xcode project in this folder
- [x] Step 2 — Camera + skeleton + counter prototype (no alarm) — code + tests OK, to be validated on iPhone
- [ ] Step 3 — Basic AlarmKit alarm
- [ ] Step 4 — "Do the challenge" button → camera screen, success = cancel everything
- [ ] Step 5 — Anti-Stop loop (stopIntent → re-ring at +1 min)
- [ ] Step 6 — Polish (settings, ringtone, history)
