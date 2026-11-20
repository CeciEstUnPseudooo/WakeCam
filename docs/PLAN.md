# ReveilCamera project plan

## 1. Concept
1. The user sets a wake-up time.
2. At that time, an AlarmKit alarm rings (even in silent mode / Focus).
3. The alert offers "Do the challenge" → opens the app on the camera screen.
4. 10 validated reps → all alarms (including re-rings) are cancelled.
5. If the user slides "Stop" (or uses a hardware button) without doing the challenge,
   the `stopIntent` schedules a new alarm 1 minute later. This loops until success.

## 2. Architecture

| Component | Technology | Role |
|---|---|---|
| UI | SwiftUI | Time setting, challenge screen |
| Alarm | AlarmKit + App Intents | Ringing, challenge button, re-ring after Stop |
| Camera | AVFoundation | Front camera feed |
| Pose | Vision `VNDetectHumanBodyPoseRequest` | Body points on every frame |
| Challenge | Pure Swift (`RepCounter`) | State machine, counting, anti-cheat |

Target code structure:
```
ReveilCamera/
  App/            ReveilCameraApp.swift, AppState
  Alarm/          AlarmScheduler (AlarmKit), Intents (OpenChallenge, Stop/Re-ring)
  Camera/         CameraController (AVCaptureSession), PoseDetector (Vision)
  Challenge/      RepCounter, PoseFrame (joint model), rules
  UI/             SetupView, ChallengeView, SkeletonOverlay
ReveilCameraTests/
  RepCounterTests (simulated pose sequences)
```

## 3. Detection spec — "hands below shoulders → above head" × 10

Normalized Vision coordinates, origin at bottom left (y pointing up).
Joints used: wrists, shoulders, nose, hips, knees (confidence ≥ 0.5, otherwise the frame is ignored).

Scale: `L = distance between the two shoulders` (makes thresholds independent of distance to the camera).

- **DOWN**: both wrists have `y < y_shoulder − 0.10·L`
- **UP**: both wrists have `y > y_nose + 0.50·L` (approximation of the top of the head)
- Zone in between = no state change (hysteresis).
- **1 rep** = DOWN → UP → DOWN. Goal: **10**.

Preventing false counts:
- **both** hands required;
- a state must be seen for **3 consecutive frames** before being validated;
- minimum rep duration ≈ **0.4 s**.

"Get out of bed" anti-cheat:
- hips and knees visible;
- upright body: shoulders above hips, hips above knees by at least 0.5·L (rejects sitting);
- otherwise the counter pauses + "Get up" message.
- Person out of frame for more than a few seconds → pause, the count is kept.

Screen: camera feed + skeleton overlay, "n / 10" counter, arms down / up indicator.
The constants (0.10; 0.50; 3 frames; 0.4 s; 10 reps) are grouped in a single config file.

## 4. Steps
1. **Xcode project** in this folder (iOS app, SwiftUI, Swift Testing, iOS 26.0).
2. **Vision prototype**: camera + skeleton + `RepCounter` + unit tests.
3. **Basic AlarmKit alarm** (authorization, scheduling, ringing).
4. **Alarm → challenge link** via the secondary button.
5. **Anti-Stop loop** — test: locked screen, killed app, phone restart.
6. **Polish**: settings, custom ringtone, history.

## 5. Risks
- Dark bedroom → degraded detection. Idea: full-brightness white screen during the challenge.
- Framing: phone placed 2–3 m away to see the whole body.
- AlarmKit is recent and has had bugs across iOS versions → keep a backup alarm at first.
- Free developer account → reinstall the app from Xcode every 7 days.
