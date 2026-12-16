import Foundation

/// What the learner chose for the Daily's length, read when a Daily ends. Nil in fixed mode, where an answer changes nothing.
struct SessionLoadContext: Equatable {
    let minutes: Int
    /// From learn-home's `pace`, before this session; nil from an older backend.
    var loadFactor: Double?
}

/// "Rate this session" on a Daily's results (backend FRONTEND_FLOW §13.8, ui-mockup 1.12c–1.12g).
struct SessionLoadFeedback: Equatable {
    let sessionID: String
    /// The server asks (chips above "Done", commit `loadFeedback`); otherwise the learner can open the sheet.
    let asks: Bool
    let context: SessionLoadContext
    /// The answer the server kept: the first one sent for this session.
    var answer: SessionLoad?

    /// Backend `POLICY.pace.loadFactor.min`: "Heavy" can't shorten sessions further.
    static let minLoadFactor = 0.5
    /// The shortest length the learner can pick.
    static let shortestMinutes = 5

    private var isShortened: Bool { (context.loadFactor ?? 1) < 1 }
    private var isShortest: Bool { (context.loadFactor ?? 1) <= Self.minLoadFactor + 0.01 }

    /// Under each choice in the sheet: what it does to the next session.
    func effect(of load: SessionLoad) -> String {
        switch load {
        case .light:
            isShortened
                ? String(localized: "Next session a little longer", bundle: .appLanguage)
                : String(localized: "Next session stays about \(context.minutes) minutes, as you chose", bundle: .appLanguage)
        case .right:
            String(localized: "Keep it as it is", bundle: .appLanguage)
        case .heavy:
            isShortest
                ? String(localized: "Already as short as it goes", bundle: .appLanguage)
                : String(localized: "Next session shorter", bundle: .appLanguage)
        }
    }

    /// After an answer: in the toast, or in place of the chips.
    func outcome(of load: SessionLoad) -> String {
        switch load {
        case .light:
            isShortened
                ? String(localized: "Noted. Your next session will be a little longer.", bundle: .appLanguage)
                : String(localized: "Noted. Your next session stays about \(context.minutes) minutes, as you chose.", bundle: .appLanguage)
        case .right:
            String(localized: "Noted. Your next session stays as it is.", bundle: .appLanguage)
        case .heavy:
            if !isShortest {
                String(localized: "Noted. Your next session will be shorter.", bundle: .appLanguage)
            } else if context.minutes > Self.shortestMinutes {
                String(localized: "Noted. Sessions are as short as they go; for shorter ones, pick 5 minutes in Profile.", bundle: .appLanguage)
            } else {
                String(localized: "Noted. Sessions are as short as they go.", bundle: .appLanguage)
            }
        }
    }
}
