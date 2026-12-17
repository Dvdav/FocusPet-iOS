import DeviceActivity

final class FocusMonitor: DeviceActivityMonitor {
    private let coordinator = SessionCoordinator()

    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        super.eventDidReachThreshold(event, activity: activity)
        coordinator.budgetReached(activityName: activity.rawValue, eventName: event.rawValue)
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        coordinator.intervalEnded(activityName: activity.rawValue)
    }
}
