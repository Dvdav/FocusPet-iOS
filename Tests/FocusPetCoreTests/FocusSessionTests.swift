import Foundation
import XCTest
@testable import FocusPetCore

final class FocusSessionTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    func plan(mode: ReminderMode = .notification) throws -> FocusPlan {
        try FocusPlan(durationMinutes: 30, budgetMinutes: 10, mode: mode, nextAction: "Start the draft")
    }

    func testInvalidDuration() {
        XCTAssertThrowsError(try FocusPlan(durationMinutes: 14, budgetMinutes: 5, mode: .notification))
        XCTAssertThrowsError(try FocusPlan(durationMinutes: 181, budgetMinutes: 5, mode: .notification))
    }

    func testBudgetMustBePositiveAndShorterThanSession() {
        XCTAssertThrowsError(try FocusPlan(durationMinutes: 30, budgetMinutes: 0, mode: .shield))
        XCTAssertThrowsError(try FocusPlan(durationMinutes: 30, budgetMinutes: 30, mode: .shield))
        XCTAssertThrowsError(try FocusPlan(durationMinutes: 180, budgetMinutes: 61, mode: .shield))
    }

    func testPrivateNoteLimitAndTrim() throws {
        XCTAssertThrowsError(try FocusPlan(durationMinutes: 30, budgetMinutes: 5, mode: .notification,
                                           nextAction: String(repeating: "a", count: 161)))
        let value = try FocusPlan(durationMinutes: 30, budgetMinutes: 5, mode: .notification,
                                  nextAction: "  Read a page  ")
        XCTAssertEqual(value.nextAction, "Read a page")
    }

    func testCountdownBoundaries() throws {
        let session = try FocusSession(plan: plan(), now: now)
        XCTAssertEqual(session.secondsRemaining(at: now), 1800)
        XCTAssertEqual(session.secondsRemaining(at: now.addingTimeInterval(-30)), 1800)
        XCTAssertEqual(session.secondsRemaining(at: now.addingTimeInterval(1801)), 0)
        XCTAssertFalse(session.isActive(at: session.endsAt))
    }

    func testNotificationEffectOnlyOnce() throws {
        var session = try FocusSession(plan: plan(), now: now)
        let id = session.id
        XCTAssertEqual(session.receiveBudgetReached(for: id, at: now.addingTimeInterval(600)), .notify)
        XCTAssertEqual(session.phase, .prompted)
        XCTAssertNil(session.receiveBudgetReached(for: id, at: now.addingTimeInterval(610)))
    }

    func testShieldMode() throws {
        var session = try FocusSession(plan: plan(mode: .shield), now: now)
        let id = session.id
        XCTAssertEqual(session.receiveBudgetReached(for: id, at: now.addingTimeInterval(600)), .shield)
    }

    func testStaleAndExpiredCallbacks() throws {
        var session = try FocusSession(plan: plan(mode: .shield), now: now)
        let id = session.id
        XCTAssertNil(session.receiveBudgetReached(for: UUID(), at: now.addingTimeInterval(600)))
        XCTAssertNil(session.receiveBudgetReached(for: id, at: now.addingTimeInterval(-1)))
        XCTAssertNil(session.receiveBudgetReached(for: id, at: session.endsAt))
        XCTAssertEqual(session.phase, .monitoring)
    }

    func testCodableRoundTrip() throws {
        var session = try FocusSession(plan: plan(), now: now)
        let id = session.id
        _ = session.receiveBudgetReached(for: id, at: now.addingTimeInterval(600))
        let encoded = try JSONEncoder().encode(session)
        let restored = try JSONDecoder().decode(FocusSession.self, from: encoded)
        XCTAssertEqual(session, restored)
        XCTAssertNoThrow(try restored.validate())
    }
}
