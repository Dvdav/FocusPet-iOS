import Foundation

/// Pure domain: no FamilyControls, UI, persistence or operating-system dependency.
public enum ReminderMode: String, Codable, CaseIterable, Hashable, Sendable {
    case notification
    case shield
}

public enum FocusPlanError: LocalizedError, Equatable {
    case invalidDuration
    case invalidBudget
    case invalidNextAction
    case invalidSession

    public var errorDescription: String? {
        switch self {
        case .invalidDuration: return "Choose a focus period of 15–180 minutes."
        case .invalidBudget: return "Choose an app-use budget shorter than the focus period (1–60 minutes)."
        case .invalidNextAction: return "Keep the next action under 160 characters."
        case .invalidSession: return "The saved focus session is invalid."
        }
    }
}

public struct FocusPlan: Codable, Equatable, Sendable {
    public let durationMinutes: Int
    public let budgetMinutes: Int
    public let mode: ReminderMode
    public let nextAction: String

    public init(durationMinutes: Int, budgetMinutes: Int, mode: ReminderMode,
                nextAction: String = "") throws {
        self.durationMinutes = durationMinutes
        self.budgetMinutes = budgetMinutes
        self.mode = mode
        self.nextAction = nextAction.trimmingCharacters(in: .whitespacesAndNewlines)
        try validate()
    }

    public func validate() throws {
        guard (15...180).contains(durationMinutes) else { throw FocusPlanError.invalidDuration }
        guard (1...60).contains(budgetMinutes), budgetMinutes < durationMinutes else {
            throw FocusPlanError.invalidBudget
        }
        guard nextAction.count <= 160 else { throw FocusPlanError.invalidNextAction }
    }
}

public enum ReminderEffect: Equatable, Sendable {
    case notify
    case shield
}

public enum SessionPhase: String, Codable, Equatable, Sendable {
    case monitoring
    case prompted
}

public struct FocusSession: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let plan: FocusPlan
    public let startedAt: Date
    public let endsAt: Date
    public private(set) var phase: SessionPhase
    public private(set) var promptedAt: Date?

    public init(id: UUID = UUID(), plan: FocusPlan, now: Date) throws {
        try plan.validate()
        self.id = id
        self.plan = plan
        self.startedAt = now
        self.endsAt = now.addingTimeInterval(TimeInterval(plan.durationMinutes * 60))
        self.phase = .monitoring
        self.promptedAt = nil
    }

    public func validate() throws {
        try plan.validate()
        guard endsAt.timeIntervalSince(startedAt) == TimeInterval(plan.durationMinutes * 60),
              (phase == .prompted) == (promptedAt != nil) else {
            throw FocusPlanError.invalidSession
        }
        if let promptedAt, !(startedAt..<endsAt).contains(promptedAt) {
            throw FocusPlanError.invalidSession
        }
    }

    public func isActive(at now: Date) -> Bool {
        startedAt <= now && now < endsAt
    }

    public func secondsRemaining(at now: Date) -> Int {
        max(0, min(plan.durationMinutes * 60, Int(ceil(endsAt.timeIntervalSince(now)))))
    }

    /// The caller provides a session identity from the named system activity.
    /// Ignore stale or duplicate callbacks. Never infer continuous scrolling or ADHD symptoms.
    public mutating func receiveBudgetReached(for sessionID: UUID, at now: Date) -> ReminderEffect? {
        guard id == sessionID, isActive(at: now), phase == .monitoring else { return nil }
        phase = .prompted
        promptedAt = now
        return plan.mode == .shield ? .shield : .notify
    }
}
