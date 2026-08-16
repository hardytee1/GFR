import Foundation

enum AppAccessState: Equatable {
    case loading
    case trialNotStarted
    case trialActive(expiresAt: Date)
    case trialExpired(expiresAt: Date)
    case lifetime

    var grantsCalculatorAccess: Bool {
        switch self {
        case .trialActive, .lifetime:
            true
        case .loading, .trialNotStarted, .trialExpired:
            false
        }
    }

    func remainingTrialDays(at date: Date = .now) -> Int? {
        guard case .trialActive(let expiresAt) = self else { return nil }
        let remainingSeconds = expiresAt.timeIntervalSince(date)
        return max(0, Int(ceil(remainingSeconds / TrialAccessPolicy.secondsPerDay)))
    }
}

enum TrialAccessPolicy {
    static let trialLengthInDays = 14
    static let secondsPerDay: TimeInterval = 24 * 60 * 60
    static let trialDuration = TimeInterval(trialLengthInDays) * secondsPerDay

    static func expirationDate(for trialPurchaseDate: Date) -> Date {
        trialPurchaseDate.addingTimeInterval(trialDuration)
    }

    static func resolve(
        trialPurchaseDate: Date?,
        ownsLifetimeUnlock: Bool,
        now: Date
    ) -> AppAccessState {
        if ownsLifetimeUnlock {
            return .lifetime
        }

        guard let trialPurchaseDate else {
            return .trialNotStarted
        }

        let expiresAt = expirationDate(for: trialPurchaseDate)
        if now < expiresAt {
            return .trialActive(expiresAt: expiresAt)
        }

        return .trialExpired(expiresAt: expiresAt)
    }
}
