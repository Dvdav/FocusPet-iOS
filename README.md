# FocusPet for iOS — 0.1 source milestone

A local iPhone companion that helps you notice when you have used distracting apps longer than intended during a chosen work session. It complements [FocusPet Desktop](https://github.com/Dvdav/FocusPet), but is a separate native project.

**Initial implementation, not a clinically validated ADHD intervention or a verified App Store release.** It uses documented iOS Screen Time APIs, no backend, and does not read Instagram, YouTube, Safari or other application contents.

## What it does

1. Authorize Screen Time access for your own device.
2. Select individual distracting apps and/or websites through Apple's private activity picker.
3. Choose a focus duration (15–180 minutes) and a shorter cumulative app-use budget, e.g. 30 minutes of focus and 10 minutes of Instagram/YouTube combined.
4. Choose **Gentle alert** (a local notification) or **Pause screen** (the native Screen Time shield with a fox and two buttons).
5. When the cumulative budget is reached, the monitor extension requests one notification or applies the pause screen. The primary shield button asks iOS to close the selected app. The secondary button ends your focus session and clears FocusPet's own shield.
6. Stop anytime. The system monitor's end callback and the app's foreground reconciliation release the restriction at/after session end.

The timer is **cumulative usage within the session**, not a guaranteed continuous-use detector. Apple controls callback timing, notification delivery and shield behavior. Notifications may be delayed or suppressed by system settings. The initial version does not offer a five-minute snooze or always-on overlay; these require separate exploration. Rest is a valid choice.

## Start developing on a Mac

Requirements: current Xcode with iOS 18+ SDK, a real iPhone for Screen Time integration tests, and an Apple Developer team eligible to use the Family Controls development capability. No third-party Swift dependencies.

~~~bash
git clone https://github.com/Dvdav/FocusPet-iOS.git
cd FocusPet-iOS
open FocusPet.xcodeproj
~~~

Four native Xcode targets: **FocusPet** (SwiftUI app), **FocusMonitor** (Device Activity Monitor), **FocusShieldConfig** (shield appearance), and **FocusShieldAction** (shield actions).

### Signing and capabilities (required)

1. Select your Apple Developer team in Signing & Capabilities for all four targets. Unique bundle IDs are configured under project-level FOCUSPET_BUNDLE_BASE; change the base if needed.
2. Register and configure Family Controls for the app and each extension. Register the App Group and enable it for FocusPet, FocusMonitor and FocusShieldAction; all three must resolve the same FOCUSPET_APP_GROUP.
3. The included entitlement and Info.plist files declare these settings, but do not substitute for your team's provisioning profile. Do not commit credentials, signing certificates or provisioning profiles.
4. Select your physical iPhone and run the FocusPet scheme. Allow individual Screen Time access. Start with a low-risk app selection; do not select essential communication or navigation apps.
5. For TestFlight or App Store distribution, request the Family Controls distribution entitlement for the app and each Screen Time extension from Apple and wait for approval.

If you add sources, regenerate the native project with:

~~~bash
python3 scripts/generate-project.py
~~~

The generator is deterministic and does not require XcodeGen. Regenerating resets manually edited project settings such as the local team. For production distribution, owner approval, signing and App Store review remain required.

## Tests

~~~bash
swift test
xcodebuild -project FocusPet.xcodeproj -scheme FocusPet -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
~~~

Swift Package tests cover the pure domain only. The first release was created in Linux without Swift or Xcode, so **neither Swift compilation nor XCTest nor physical-device behavior has been run yet**. Configuration and project structure have been statically checked. The Mac build, signing and the [device validation checklist](docs/device-validation.md) are the next step.

## Privacy and control

- Explicit, revocable individual authorization. Only user-selected application/website tokens and cumulative threshold callbacks; no application content, screen recording, keystroke or browsing-history extraction.
- No backend, cloud synchronization, accounts, advertising or analytics. Configuration and the private next-action note stay in an App Group file on the device.
- Opaque Screen Time tokens are never logged or exported. Notifications are generic and do not reveal selected app names or private notes on a lock screen.
- Stop and reset actions clear only FocusPet's own named Managed Settings store, not any other Screen Time rules. In case of unexpected restrictions, reopen FocusPet and end/reset the session or revoke FocusPet's Screen Time access in system settings.
- This is not medical advice, diagnosis, monitoring of symptoms, or a treatment substitute. Usefulness depends on the individual; disable the nudge if it becomes distracting.

Read [architecture](docs/architecture.md), [evidence rationale](docs/evidence.md), and [AGENTS.md](AGENTS.md) before extending the project. The initial UI is English; localization and additional mascot styles are later improvements. A project license has not yet been selected.
