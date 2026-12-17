import Foundation
import FamilyControls

/// Application service shared by the app and Screen Time extensions.
/// Persistent state, device activity, restrictions and nudges are composed behind adapters.
final class SessionCoordinator {
    private let storage: GroupStateStore
    private let monitoring: Monitoring
    private let shield: Shielding
    private let nudge: Nudging
    private let clock: SessionClock

    init(storage: GroupStateStore = GroupStateStore(),
         monitoring: Monitoring = DeviceActivityAdapter(),
         shield: Shielding = ManagedShieldAdapter(),
         nudge: Nudging = LocalNudgeAdapter(),
         clock: SessionClock = SystemSessionClock()) {
        self.storage = storage
        self.monitoring = monitoring
        self.shield = shield
        self.nudge = nudge
        self.clock = clock
    }

    private func ownedNames() -> [String] {
        monitoring.names.filter { AppConfiguration.sessionID(from: $0) != nil }
    }

    private func clearEffects(session: FocusSession?) {
        shield.clear()
        if let session { nudge.clear(for: session.id) }
        monitoring.stop(names: ownedNames())
    }

    func load() throws -> SharedState {
        do {
            return try storage.locked { file in
                var state = try file.read()
                if let active = state.active {
                    let expected = AppConfiguration.activityName(for: active.record.id)
                    if !active.record.isActive(at: clock.now) || !monitoring.names.contains(expected) {
                        clearEffects(session: active.record)
                        state.active = nil
                        try file.write(state)
                    }
                } else {
                    // Fail open if a previous run left restrictions behind.
                    clearEffects(session: nil)
                }
                return state
            }
        } catch {
            // Access to local state should never be a prerequisite for releasing our shield.
            clearEffects(session: nil)
            throw error
        }
    }

    func saveSelection(_ selection: FamilyActivitySelection) throws {
        // Empty selection is allowed as a preference but not when starting monitoring.
        guard selection.categoryTokens.isEmpty else { throw StateStoreError.invalidSelection }
        try storage.locked { file in
            var state = try file.read()
            if let active = state.active, active.record.isActive(at: clock.now) {
                throw MonitoringError.alreadyActive
            }
            state.selection = selection
            try file.write(state)
        }
    }

    func start(plan: FocusPlan, selection: FamilyActivitySelection) throws -> FocusSession {
        guard selection.isValidForFocusPet else { throw StateStoreError.invalidSelection }
        guard AuthorizationCenter.shared.authorizationStatus == .approved else {
            throw MonitoringError.notAuthorized
        }
        return try storage.locked { file in
            var state = try file.read()
            if let active = state.active, active.record.isActive(at: clock.now) {
                throw MonitoringError.alreadyActive
            }
            clearEffects(session: state.active?.record)
            let session = try FocusSession(plan: plan, now: clock.now)
            state.selection = selection
            state.active = ActiveSession(record: session, selection: selection)
            try file.write(state)
            do {
                try monitoring.start(session, selection: selection)
                return session
            } catch {
                clearEffects(session: session)
                state.active = nil
                try? file.write(state)
                throw error
            }
        }
    }

    /// Called only by the named monitor event. Idempotent and rejects stale callbacks.
    func budgetReached(activityName: String, eventName: String) {
        guard eventName == AppConfiguration.budgetEvent,
              let id = AppConfiguration.sessionID(from: activityName) else { return }
        do {
            try storage.locked { file in
                var state = try file.read()
                guard var active = state.active, active.record.id == id else { return }
                if !active.record.isActive(at: clock.now) {
                    clearEffects(session: active.record)
                    state.active = nil
                    try file.write(state)
                    return
                }
                guard let effect = active.record.receiveBudgetReached(for: id, at: clock.now) else { return }
                state.active = active
                try file.write(state)
                switch effect {
                case .notify: nudge.deliver(for: id)
                case .shield: shield.apply(selection: active.selection)
                }
            }
        } catch {
            // Prefer a missed nudge over a persistent lock after a storage or entitlement error.
            shield.clear()
        }
    }

    func intervalEnded(activityName: String) {
        guard let id = AppConfiguration.sessionID(from: activityName) else { return }
        do {
            try storage.locked { file in
                var state = try file.read()
                guard let active = state.active, active.record.id == id else { return }
                clearEffects(session: active.record)
                state.active = nil
                try file.write(state)
            }
        } catch {
            shield.clear()
        }
    }

    /// User-controlled escape hatch. Clear restrictions even if reading state fails.
    func stop() throws {
        do {
            try storage.locked { file in
                clearEffects(session: nil)
                var state = try file.read()
                if let active = state.active { nudge.clear(for: active.record.id) }
                state.active = nil
                try file.write(state)
            }
        } catch {
            clearEffects(session: nil)
            throw error
        }
    }

    /// Explicit local reset; no other apps' Screen Time state is touched.
    func reset() throws {
        do {
            try storage.locked { file in
                let current = try? file.read()
                clearEffects(session: current?.active?.record)
                try file.reset()
            }
        } catch {
            clearEffects(session: nil)
            throw error
        }
    }
}
