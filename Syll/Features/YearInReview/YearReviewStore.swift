import Foundation
import Observation

/// Year in Review (backend FRONTEND_FLOW §20). History only: nothing here plans, commits or changes progress.
/// The server caches a year until the learner's midnight, so one load per shell appearance is plenty. A failed load keeps
/// what was shown; Home simply has no card then, never zeros.
@Observable
@MainActor
final class YearReviewStore {
    enum Load: Equatable {
        case idle, loading, loaded, failed(String)
    }

    /// The season's year, from 1/12 to 31/1; nil out of season.
    private(set) var season: Int?
    /// Every year with a stamp set, newest first (the stamp album).
    private(set) var years: [YearReviewResponse.YearEntry] = []
    private(set) var reviews: [Int: YearReview] = [:]
    private(set) var seasonLoad: Load = .idle
    private(set) var yearLoads: [Int: Load] = [:]

    private let api: VocabAPI
    /// Bumped by `reset`, so an answer for the previous account is dropped.
    private var generation = 0

    init(api: VocabAPI) {
        self.api = api
    }

    /// Home's card: in season, and only when the season's year has a set.
    var seasonEntry: YearReviewResponse.YearEntry? {
        guard let season else { return nil }
        return years.first { $0.year == season }
    }

    var seasonReview: YearReview? { season.flatMap { reviews[$0] } }

    /// Season, album and the season's year in one call.
    func refreshSeason() async {
        let started = generation
        seasonLoad = .loading
        do {
            let response = try await api.yearReview(year: nil)
            guard started == generation else { return }
            apply(response)
            seasonLoad = .loaded
        } catch {
            guard started == generation else { return }
            seasonLoad = .failed(error.asAPIError.userMessage)
        }
    }

    /// One year of the album (or the season's, again).
    @discardableResult
    func load(year: Int) async -> YearReview? {
        let started = generation
        yearLoads[year] = .loading
        do {
            let response = try await api.yearReview(year: year)
            guard started == generation else { return nil }
            apply(response)
            yearLoads[year] = .loaded
            return reviews[year]
        } catch {
            guard started == generation else { return nil }
            yearLoads[year] = .failed(error.asAPIError.userMessage)
            return nil
        }
    }

    /// The album's years not loaded yet (its shelf and page draw each year's own stamps). One call per year; the server
    /// caches them until midnight.
    func loadMissing(_ years: [Int]) async {
        await withTaskGroup(of: Void.self) { group in
            for year in years where reviews[year] == nil && yearLoads[year] != .loading {
                group.addTask { _ = await self.load(year: year) }
            }
        }
    }

    func reset() {
        generation += 1
        season = nil
        years = []
        reviews = [:]
        seasonLoad = .idle
        yearLoads = [:]
    }

    private func apply(_ response: YearReviewResponse) {
        season = response.season?.year
        years = response.years
        if let wire = response.review, let review = YearReview(wire: wire) {
            reviews[review.year] = review
        }
    }
}
