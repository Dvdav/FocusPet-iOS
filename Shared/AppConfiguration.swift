import Foundation

enum AppConfiguration {
    static let activityPrefix = "focuspet.session."
    static let budgetEvent = "usage-budget"
    static let notificationPrefix = "focuspet.nudge."

    /// Supplied by each target's Info.plist and matched by the app-group entitlement.
    static var appGroupIdentifier: String? {
        guard let value = Bundle.main.object(forInfoDictionaryKey: "FocusPetAppGroup") as? String,
              value.hasPrefix("group."), !value.contains("$(") else { return nil }
        return value
    }

    static func activityName(for id: UUID) -> String {
        activityPrefix + id.uuidString
    }

    static func sessionID(from name: String) -> UUID? {
        guard name.hasPrefix(activityPrefix) else { return nil }
        return UUID(uuidString: String(name.dropFirst(activityPrefix.count)))
    }
}
