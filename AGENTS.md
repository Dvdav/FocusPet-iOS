# FocusPet iOS contributor instructions

- Separate repository from FocusPet Desktop. Keep employer/personal health details, signing secrets, opaque Screen Time tokens and local device data out of Git.
- Preserve Swift object-oriented/cohesive application design, dependency injection and pure domain models. Foundation-only core must remain testable as a Swift package; platform frameworks belong in adapters/extensions.
- Use only documented iOS Screen Time APIs and individual authorization. Do not bypass sandbox, signing, privacy, entitlement or app restrictions. Never read other apps' content or introduce telemetry.
- Alert-only defaults; all restrictions are expressly user selected and removable. Always preserve a fail-open path and clear only FocusPet's named store. No shaming, punishment or blanket blocking. Explain cumulative versus continuous usage.
- Read docs/evidence.md; distinguish guideline-supported approaches and experimental product features. Never claim therapeutic efficacy without evidence of this app.
- For changes, add domain tests and adapter/integration tests where feasible; run swift test, Xcode build, and the physical device checklist. Do not claim tests you did not run.
- Keep the four native targets synchronized. Update project generator and checked-in Xcode project together when adding sources. Do not add a license without the owner's decision.
