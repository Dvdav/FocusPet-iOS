import Foundation
import FamilyControls
import SwiftUI
import UserNotifications

@MainActor
final class FocusViewModel: ObservableObject {
    @Published var selection = FamilyActivitySelection()
    @Published private(set) var session: FocusSession?
    @Published private(set) var authorized = false
    @Published private(set) var busy = false
    @Published private(set) var error: String?
    @Published var duration = 30
    @Published var budget = 10
    @Published var mode: ReminderMode = .notification
    @Published var nextAction = ""

    private let coordinator: SessionCoordinator
    private var restored = false

    init(coordinator: SessionCoordinator = SessionCoordinator()) {
        self.coordinator = coordinator
    }

    var selectionCount: Int { selection.applicationTokens.count + selection.webDomainTokens.count }

    var canStart: Bool {
        authorized && selection.isValidForFocusPet && session == nil && !busy
    }

    func refresh() {
        authorized = AuthorizationCenter.shared.authorizationStatus == .approved
        do {
            var state = try coordinator.load()
            if !authorized && state.active != nil {
                // Screen Time access can be revoked in system settings at any time.
                try coordinator.stop()
                state = try coordinator.load()
            }
            session = state.active?.record
            if !restored {
                selection = state.selection
                restored = true
            }
        } catch {
            session = nil
            self.error = error.localizedDescription
        }
    }

    func authorize() async {
        guard !busy else { return }
        busy = true
        error = nil
        defer { busy = false }
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            refresh()
        } catch {
            self.error = error.localizedDescription
        }
    }

    func saveSelection() {
        do {
            error = nil
            try coordinator.saveSelection(selection)
        } catch {
            self.error = error.localizedDescription
        }
    }

    func start() async {
        guard !busy else { return }
        busy = true
        error = nil
        defer { busy = false }
        do {
            guard authorized else { throw MonitoringError.notAuthorized }
            let plan = try FocusPlan(durationMinutes: duration, budgetMinutes: budget,
                                     mode: mode, nextAction: nextAction)
            if plan.mode == .notification {
                let center = UNUserNotificationCenter.current()
                let settings = await center.notificationSettings()
                if settings.authorizationStatus == .notDetermined {
                    _ = try await center.requestAuthorization(options: [.alert, .sound])
                }
                let current = await center.notificationSettings()
                guard [.authorized, .provisional, .ephemeral].contains(current.authorizationStatus) else {
                    throw MonitoringError.notificationNotAuthorized
                }
            }
            session = try coordinator.start(plan: plan, selection: selection)
        } catch {
            self.error = error.localizedDescription
        }
    }

    func stop() {
        do {
            try coordinator.stop()
            session = nil
            error = nil
        } catch {
            session = nil
            self.error = error.localizedDescription
        }
    }

    func reset() {
        do {
            try coordinator.reset()
            session = nil
            selection = FamilyActivitySelection()
            nextAction = ""
            error = nil
            restored = true
        } catch {
            self.error = error.localizedDescription
        }
    }

    func dismissError() { error = nil }
}
