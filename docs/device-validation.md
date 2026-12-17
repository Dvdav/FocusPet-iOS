# Device validation (not yet run)

This initial source was generated in headless Linux with no Swift compiler or Xcode. Perform the following before a personal release.

## Build and static checks

- [ ] Run swift test on Mac and report exact outcomes.
- [ ] Open the checked-in Xcode project, choose a developer team, and run an unsigned type-check/build first.
- [ ] Add/confirm Family Controls development capability and the matching App Group on the three state-sharing targets. Sign app and extensions for an actual iPhone.
- [ ] Verify all three extensions embed with the correct principal classes and extension identifiers.

## First physical test (non-essential app)

- [ ] Grant individual access; deny it once and verify no monitoring or shields are applied.
- [ ] Select one non-essential app; reject empty or whole-category selection.
- [ ] Start 15–30 minutes, usage budget 1–2 minutes, gentle alert. Use the app in two short periods separated by time elsewhere; verify the cumulative threshold (not continuous time). Inspect delivery if notification permissions/Focus suppress alerts.
- [ ] Repeat with pause-screen mode. Verify the fox, both buttons, primary closes the distracting app, secondary ends focus and releases restrictions. Never test by blocking essential communication or navigation.
- [ ] Stop during monitoring and during a shield. Verify no stale shield, activity or notification persists. Stop and start a different session; old callbacks must not affect the new session.
- [ ] End while FocusPet is backgrounded or the phone is locked. Observe system end callback timing; foreground fallback must clear expired restrictions. Check recovery after killing/relaunching FocusPet, reboot and revoking access.
- [ ] Try a session across midnight, local time changes, DST and the shortest supported interval. Validate schedule.nextInterval on the real device and ensure no old usage is counted.
- [ ] Clear local data; check that other Screen Time restrictions are unchanged. Test a corrupted local state and missing group signing with the escape hatch.
- [ ] Verify Dynamic Type, VoiceOver, dark/light modes, readability, and notification behavior on lock screen. Generic wording must never include the private next-action note or selected app names.
- [ ] Check that no network calls, message contents, screenshots, telemetry or identifiers are collected; inspect only this app's local data and logs.
- [ ] If distributing, request distribution entitlement for all applicable IDs and use Apple-provided validation. Do not bypass code signing or entitlement restrictions.

If any shield cannot be reliably cleared, do not deploy the shield mode. Keep alert-only mode as the first safe baseline. User may revoke the Screen Time authorization in iOS Settings.
