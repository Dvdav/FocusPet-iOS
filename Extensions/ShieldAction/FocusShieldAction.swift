import ManagedSettings

final class FocusShieldAction: ShieldActionDelegate {
    private let coordinator = SessionCoordinator()

    private func respond(_ action: ShieldAction, completion: @escaping (ShieldActionResponse) -> Void) {
        switch action {
        case .primaryButtonPressed:
            // Leave the selected distracting app. iOS controls what opens next.
            completion(.close)
        case .secondaryButtonPressed:
            // An explicit choice to end the focus session and release this app's restrictions.
            do {
                try coordinator.stop()
                completion(.none)
            } catch {
                // stop() always attempts to clear our own shield, even with bad state.
                completion(.close)
            }
        @unknown default:
            completion(.none)
        }
    }

    override func handle(action: ShieldAction, for application: ApplicationToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        respond(action, completion: completionHandler)
    }

    override func handle(action: ShieldAction, for webDomain: WebDomainToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        respond(action, completion: completionHandler)
    }

    override func handle(action: ShieldAction, for category: ActivityCategoryToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        respond(action, completion: completionHandler)
    }
}
