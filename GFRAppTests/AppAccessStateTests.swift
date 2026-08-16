#if !SWIFT_PACKAGE
import XCTest
@testable import GFRApp

final class AppAccessStateTests: XCTestCase {
    private let trialStart = Date(timeIntervalSince1970: 1_800_000_000)

    func testNoTrialOrPurchaseRequiresTrialStart() {
        let state = TrialAccessPolicy.resolve(
            trialPurchaseDate: nil,
            ownsLifetimeUnlock: false,
            now: trialStart
        )

        XCTAssertEqual(state, .trialNotStarted)
        XCTAssertFalse(state.grantsCalculatorAccess)
    }

    func testTrialIsActiveImmediatelyAfterPurchase() {
        let state = TrialAccessPolicy.resolve(
            trialPurchaseDate: trialStart,
            ownsLifetimeUnlock: false,
            now: trialStart
        )
        let expectedExpiration = trialStart.addingTimeInterval(
            14 * TrialAccessPolicy.secondsPerDay
        )

        XCTAssertEqual(state, .trialActive(expiresAt: expectedExpiration))
        XCTAssertTrue(state.grantsCalculatorAccess)
        XCTAssertEqual(state.remainingTrialDays(at: trialStart), 14)
    }

    func testTrialRemainsActiveImmediatelyBeforeBoundary() {
        let expiration = TrialAccessPolicy.expirationDate(for: trialStart)
        let state = TrialAccessPolicy.resolve(
            trialPurchaseDate: trialStart,
            ownsLifetimeUnlock: false,
            now: expiration.addingTimeInterval(-0.001)
        )

        XCTAssertEqual(state, .trialActive(expiresAt: expiration))
        XCTAssertEqual(state.remainingTrialDays(at: expiration.addingTimeInterval(-0.001)), 1)
    }

    func testTrialExpiresAtExactFourteenDayBoundary() {
        let expiration = TrialAccessPolicy.expirationDate(for: trialStart)
        let state = TrialAccessPolicy.resolve(
            trialPurchaseDate: trialStart,
            ownsLifetimeUnlock: false,
            now: expiration
        )

        XCTAssertEqual(state, .trialExpired(expiresAt: expiration))
        XCTAssertFalse(state.grantsCalculatorAccess)
    }

    func testLifetimeUnlockOverridesExpiredTrial() {
        let state = TrialAccessPolicy.resolve(
            trialPurchaseDate: trialStart,
            ownsLifetimeUnlock: true,
            now: trialStart.addingTimeInterval(365 * TrialAccessPolicy.secondsPerDay)
        )

        XCTAssertEqual(state, .lifetime)
        XCTAssertTrue(state.grantsCalculatorAccess)
    }
}
#endif
