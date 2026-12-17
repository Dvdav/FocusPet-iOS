import Foundation
import FamilyControls
import DeviceActivity
import ManagedSettings
import UserNotifications

enum MonitoringError: LocalizedError {
    case notAuthorized
    case alreadyActive
    case invalidSchedule
    case notificationNotAuthorized

    var errorDescription: String? {
        switch self {
        case .notAuthorized: return "Allow Screen Time access first."
        case .alreadyActive: return "Finish the current focus session before starting another."
        case .invalidSchedule: return "iOS could not create the requested focus interval. Choose a different duration."
        case .notificationNotAuthorized: return "Enable notifications or choose the pause-screen mode."
        }
    }
}

protocol SessionClock {
    var now: Date { get }
}

struct SystemSessionClock: SessionClock {
    var now: Date { Date() }
}

protocol Monitoring: AnyObject {
    var names: [String] { get }
    func start(_ session: FocusSession, selection: FamilyActivitySelection) throws
    func stop(names: [String])
}

final class DeviceActivityAdapter: Monitoring {
    private let center = DeviceActivityCenter()

    var names: [String] { center.activities.map(\.rawValue) }

    func start(_ session: FocusSession, selection: FamilyActivitySelection) throws {
        guard selection.isValidForFocusPet else { throw StateStoreError.invalidSelection }
        let calendar = Calendar.current
        let components: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second]
        // A non-recurring interval already in progress, with no usage before monitoring counted.
        let schedule = DeviceActivitySchedule(
            intervalStart: calendar.dateComponents(components, from: session.startedAt.addingTimeInterval(-60)),
            intervalEnd: calendar.dateComponents(components, from: session.endsAt),
            repeats: false
        )
        guard let interval = schedule.nextInterval,
              interval.start <= session.startedAt,
              abs(interval.end.timeIntervalSince(session.endsAt)) < 60 else {
            throw MonitoringError.invalidSchedule
        }
        let event = DeviceActivityEvent(
            applications: selection.applicationTokens,
            categories: [],
            webDomains: selection.webDomainTokens,
            threshold: DateComponents(minute: session.plan.budgetMinutes),
            includesPastActivity: false
        )
        try center.startMonitoring(DeviceActivityName(AppConfiguration.activityName(for: session.id)),
                                   during: schedule,
                                   events: [DeviceActivityEvent.Name(AppConfiguration.budgetEvent): event])
    }

    func stop(names: [String]) {
        guard !names.isEmpty else { return }
        center.stopMonitoring(names.map { DeviceActivityName($0) })
    }
}

protocol Shielding: AnyObject {
    func apply(selection: FamilyActivitySelection)
    func clear()
}

final class ManagedShieldAdapter: Shielding {
    private let store = ManagedSettingsStore(named: ManagedSettingsStore.Name("focuspet.session"))

    func apply(selection: FamilyActivitySelection) {
        // Only explicit user selections, never all apps/categories.
        guard selection.isValidForFocusPet else { clear(); return }
        store.shield.applications = selection.applicationTokens.isEmpty ? nil : selection.applicationTokens
        store.shield.webDomains = selection.webDomainTokens.isEmpty ? nil : selection.webDomainTokens
    }

    func clear() {
        // Clear only FocusPet's named store; never touch another restriction source.
        store.clearAllSettings()
    }
}

protocol Nudging: AnyObject {
    func deliver(for id: UUID)
    func clear(for id: UUID)
}

final class LocalNudgeAdapter: Nudging {
    private let center = UNUserNotificationCenter.current()

    func deliver(for id: UUID) {
        let content = UNMutableNotificationContent()
        content.title = "A little pause?"
        content.body = "You reached your chosen app-use budget. Would you like to return to your next step?"
        content.sound = .default
        // Intentionally generic: no application names, private notes or work information.
        let request = UNNotificationRequest(identifier: AppConfiguration.notificationPrefix + id.uuidString,
                                            content: content, trigger: nil)
        center.add(request, withCompletionHandler: nil)
    }

    func clear(for id: UUID) {
        let identifier = AppConfiguration.notificationPrefix + id.uuidString
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        center.removeDeliveredNotifications(withIdentifiers: [identifier])
    }
}
