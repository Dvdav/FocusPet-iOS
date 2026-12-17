import Foundation
import FamilyControls
import Darwin

struct ActiveSession: Codable {
    var record: FocusSession
    let selection: FamilyActivitySelection
}

struct SharedState: Codable {
    var version = 1
    var selection = FamilyActivitySelection()
    var active: ActiveSession?
}

enum StateStoreError: LocalizedError {
    case missingAppGroup
    case lockUnavailable
    case unsupportedVersion
    case invalidSelection

    var errorDescription: String? {
        switch self {
        case .missingAppGroup: return "The shared App Group is unavailable. Check your Xcode signing and capabilities."
        case .lockUnavailable: return "FocusPet could not access its local state."
        case .unsupportedVersion: return "This version of FocusPet cannot read the saved configuration."
        case .invalidSelection: return "Select specific apps or websites, rather than whole categories."
        }
    }
}

extension FamilyActivitySelection {
    var isValidForFocusPet: Bool {
        categoryTokens.isEmpty && (!applicationTokens.isEmpty || !webDomainTokens.isEmpty)
    }
}

/// All cross-process state changes use the same local advisory lock.
/// The file contains opaque Screen Time tokens and local preferences, never app content.
final class GroupStateStore {
    struct StateFile {
        fileprivate let url: URL

        func read() throws -> SharedState {
            guard FileManager.default.fileExists(atPath: url.path) else { return SharedState() }
            let state = try JSONDecoder().decode(SharedState.self, from: Data(contentsOf: url))
            guard state.version == 1 else { throw StateStoreError.unsupportedVersion }
            try state.active?.record.validate()
            if let active = state.active, !active.selection.isValidForFocusPet {
                throw StateStoreError.invalidSelection
            }
            return state
        }

        func write(_ state: SharedState) throws {
            let data = try JSONEncoder().encode(state)
            try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        }

        func reset() throws {
            try write(SharedState())
        }
    }

    func locked<T>(_ body: (StateFile) throws -> T) throws -> T {
        guard let identifier = AppConfiguration.appGroupIdentifier,
              let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier) else {
            throw StateStoreError.missingAppGroup
        }
        let lockURL = container.appendingPathComponent("focuspet.state.lock")
        let descriptor = lockURL.path.withCString { Darwin.open($0, O_CREAT | O_RDWR, mode_t(0o600)) }
        guard descriptor >= 0 else { throw StateStoreError.lockUnavailable }
        defer { _ = Darwin.close(descriptor) }
        guard flock(descriptor, LOCK_EX) == 0 else { throw StateStoreError.lockUnavailable }
        defer { _ = flock(descriptor, LOCK_UN) }
        return try body(StateFile(url: container.appendingPathComponent("focuspet.state-v1.json")))
    }
}
