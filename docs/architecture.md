# Architecture and decisions

FocusPet iOS uses native Swift and SwiftUI, with an object-oriented application service, dependency injection, narrow protocol adapters and controlled domain value types.

~~~mermaid
flowchart TD
    App["SwiftUI / FocusViewModel"] --> Coordinator["SessionCoordinator"]
    Monitor["DeviceActivityMonitor extension"] --> Coordinator
    ShieldAction["ShieldActionDelegate extension"] --> Coordinator
    Coordinator --> Core["FocusPlan / FocusSession"]
    Coordinator --> Store["GroupStateStore"]
    Coordinator --> MonitorPort["Monitoring protocol"]
    Coordinator --> ShieldPort["Shielding protocol"]
    Coordinator --> NudgePort["Nudging protocol"]
    Coordinator --> Clock["SessionClock protocol"]
    MonitorPort --> DA["DeviceActivityAdapter"]
    ShieldPort --> MS["ManagedShieldAdapter"]
    NudgePort --> UN["LocalNudgeAdapter"]
    ShieldConfig["ShieldConfigurationDataSource"] --> Fox["FoxArtwork"]
~~~

The core Swift package depends only on Foundation. Xcode compiles the same core source into the applicable targets without importing a second binary dependency. The app and extensions each instantiate the coordinator; the coordinator owns the application lifecycle and uses the same App Group state, a stable named Managed Settings store, and session-specific Device Activity names. The configuration extension is intentionally stateless and needs no shared state.

## Session lifecycle

- User grants individual authorization and explicitly selects individual app/site tokens. Empty selections and entire categories cannot be monitored.
- User configures focus duration, shorter cumulative budget and mode. The domain validates the plan.
- Start persists a UUID and immutable selection snapshot, then registers one non-repeating Device Activity schedule/event. Failed registration clears this app's effects and rolls back its state.
- The system calls the monitor extension when the budget is reached. The coordinator accepts a matching active session only, rejects expired/stale/duplicate threshold callbacks, records a single prompt, and then requests either a generic local notification or a shield.
- In shield mode, primary asks iOS to close the covered app; secondary is an explicit choice to stop the session and remove FocusPet's own restriction. It is not a timed snooze.
- End callback, user stop, reset, revoked authorization or foreground reconciliation clear the active session and the named shield. End callback timing is OS-controlled. When state is unavailable, the system adapter attempts to clear restrictions (fail-open).

The model never infers an ADHD symptom or attempts to identify the content that is consuming attention. Multiple selected apps contribute to a cumulative usage budget, not an assured uninterrupted-time measurement. The system's minimum monitoring interval is 15 minutes; the app schedules a non-recurring interval with a start slightly in the past and excludes earlier usage. Real iOS schedule behavior, especially DST and crossing midnight, needs device testing.

## ADRs

1. **Native iOS frameworks:** no private APIs, VPN tricks, accessibility monitoring, background polling, or cross-app overlay. Use FamilyControls, DeviceActivity, ManagedSettings and ManagedSettingsUI. iOS determines visible shields and notification delivery.
2. **Session-only v0.1:** monitoring begins only by explicit Start. No rigid daily restrictions, background continuous tracking, automatic five-minute snooze or punitive gamification. A single budget event avoids alert fatigue and duplicate prompts.
3. **Storage:** atomic versioned JSON in an App Group, coordinated through a POSIX advisory lock across app and extensions. The shared state includes opaque selection tokens and the session; no server or analytics. System sandbox and file protection are used; no additional application encryption. Consider a more resilient transaction protocol after device testing.
4. **Fail-open intent:** only FocusPet's named restriction store is modified. Secondary shield action ends the session rather than attempting an unreliable short background timer. There is also a main-app Stop/Reset escape hatch and system permission revocation. Test races and callbacks before production deployment.
5. **Build:** native checked-in Xcode project with four targets and deterministic Python generator. The Swift package allows pure logic tests independently of Apple Screen Time APIs. Minimum iOS 18 because the monitor uses the event initializer with past-activity exclusion. No third-party runtime dependencies.
6. **Evidence:** externally supported structure and reduced distraction are not the same as proof of this app's benefit. The mascot, alert threshold, shield and wording are product hypotheses. Review evidence and preferences, not screen time as a moral score.

## Follow-up technical risks

Compile in Xcode and validate actual extension activation/provisioning, minimum interval and crossing-midnight schedules, includesPastActivity, authorization changes, notification permissions, end callbacks, state-lock timing, stale callbacks, stale shields and both shield buttons on the actual device. Add integration tests or mocks around the adapter protocols; the package tests only the core state model. Never represent a static check as a successful iOS build.
