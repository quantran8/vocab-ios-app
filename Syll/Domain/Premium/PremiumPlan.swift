import Foundation

/// The learner's plan from `GET /me` (backend FRONTEND_FLOW §16). The server decides who is Premium;
/// the app only reads this and sends StoreKit transactions up.
struct PremiumPlan: Decodable, Equatable {
    enum Tier: String, LenientEnum {
        case free, premium
        static let fallback = Tier.free
    }

    enum Source: String, LenientEnum {
        case appstore, redeem, unknown
        static let fallback = Source.unknown
    }

    /// What the free tier still allows. Nil whenever nothing limits the learner.
    struct Limits: Decodable, Equatable {
        let maxTopics: Int
        let maxNewWords: Int
        let newWordsUsed: Int

        var newWordsLeft: Int { max(maxNewWords - newWordsUsed, 0) }
    }

    let tier: Tier
    var premiumUntil: Date? = nil
    var source: Source? = nil
    var productId: String? = nil
    var autoRenew: Bool? = nil
    var limits: Limits? = nil

    var isPremium: Bool { tier == .premium }
}

/// Server-side switches the app follows. Nil from an older backend: no freemium, no redeem.
struct AppFeatures: Decodable, Equatable {
    var freemiumEnabled: Bool? = nil
    var redeemEnabled: Bool? = nil
    /// Free learners see an interstitial after every this many finished sessions; 0 or nil means no ads.
    var adEverySessions: Int? = nil
}

/// `GET /me` `speechAllowance` (FRONTEND_FLOW §16.2): seconds of server scoring left in the current window.
/// Nil for free learners and from an older backend. Only as fresh as the last `/me`.
struct SpeechAllowance: Decodable, Equatable {
    let usedSeconds: Int
    let limitSeconds: Int
    let remainingSeconds: Int
    let resetsAt: Date

    func isUsedUp(at now: Date) -> Bool { remainingSeconds <= 0 && now < resetsAt }

    /// Rounded up, so a few seconds left never read as 0.
    var remainingMinutes: Int { (max(remainingSeconds, 0) + 59) / 60 }
    var limitMinutes: Int { limitSeconds / 60 }
    var remainingFraction: Double { limitSeconds > 0 ? min(max(Double(remainingSeconds) / Double(limitSeconds), 0), 1) : 0 }

    /// Read from a `429 SPEECH_QUOTA_EXCEEDED` body, whose `details` has the same shape.
    init?(_ error: APIError) {
        guard let used = error.detail("usedSeconds").flatMap(Int.init), let limit = error.detail("limitSeconds").flatMap(Int.init),
              let remaining = error.detail("remainingSeconds").flatMap(Int.init),
              let resetsAt = error.detail("resetsAt").flatMap(Self.parseDate) else { return nil }
        self.init(usedSeconds: used, limitSeconds: limit, remainingSeconds: remaining, resetsAt: resetsAt)
    }

    init(usedSeconds: Int, limitSeconds: Int, remainingSeconds: Int, resetsAt: Date) {
        self.usedSeconds = usedSeconds
        self.limitSeconds = limitSeconds
        self.remainingSeconds = remainingSeconds
        self.resetsAt = resetsAt
    }

    private static func parseDate(_ text: String) -> Date? {
        (try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(text)) ?? (try? Date.ISO8601FormatStyle().parse(text))
    }

    func usedUp() -> SpeechAllowance {
        SpeechAllowance(usedSeconds: max(usedSeconds, limitSeconds), limitSeconds: limitSeconds, remainingSeconds: 0, resetsAt: resetsAt)
    }
}

/// `GET /me/learn-home` `freeAllowance`: present only while the free tier limits new words.
struct FreeAllowance: Decodable, Equatable {
    let used: Int
    let max: Int
    let remaining: Int
}

/// The App Store products that grant Premium. Must match the backend's `APPSTORE_PRODUCT_IDS`
/// and `Syll.storekit`.
enum PremiumProduct {
    static let monthly = "syll.premium.monthly"
    static let yearly = "syll.premium.yearly"
    static let ids = [yearly, monthly]
}
