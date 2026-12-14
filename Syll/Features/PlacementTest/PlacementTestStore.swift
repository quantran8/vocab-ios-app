import Foundation
import Observation

/// Runs one placement test, graded here and never shown as right or wrong. It stops at the first level failed
/// and saves the result, except in onboarding, which runs before the account exists (`savesLevel: false`).
@Observable
@MainActor
final class PlacementTestStore {
    enum Stage: Equatable {
        case idle
        case loading
        /// Not enough content for a test yet; the learner picks a level by hand.
        case noContent
        case loadFailed(String)
        case answering
        case saving
        case saveFailed(String, canRetry: Bool)
        case finished(PlacementResult)
    }

    private(set) var stage: Stage = .idle
    private(set) var questions: [PlacementQuestion] = []
    private(set) var index = 0
    private(set) var selectedOptionID: String?
    /// Runs once the backend has saved a level, so anything showing the level can catch up.
    var onPlaced: (() async -> Void)?
    private var savesLevel = true

    private var minCorrectRatio = 1.0
    private var passedLevel = CEFRLevel.a1
    private var correctCount = 0
    private var wrongInLevel = 0
    private var result: PlacementResult?
    /// Bumped by every start and cancel, so an answer for an abandoned test is ignored.
    private var generation = 0
    private let api: VocabAPI
    private let haptics: FeedbackProviding

    init(api: VocabAPI, haptics: FeedbackProviding) {
        self.api = api
        self.haptics = haptics
    }

    var currentQuestion: PlacementQuestion? { questions.indices.contains(index) ? questions[index] : nil }
    var isOnLastQuestion: Bool { index == questions.count - 1 }

    /// Clears the previous run before returning, so a screen opened right after never shows it.
    @discardableResult
    func start(savesLevel: Bool = true) -> Task<Void, Never> {
        self.savesLevel = savesLevel
        generation += 1
        let generation = generation
        questions = []
        passedLevel = .a1
        correctCount = 0
        wrongInLevel = 0
        result = nil
        index = 0
        selectedOptionID = nil
        stage = .loading
        return Task {
            do {
                let test = try await savesLevel ? api.placementTest() : api.publicPlacementTest(locale: AppLanguage.active.uiLocale)
                guard generation == self.generation else { return }
                questions = test.questions
                minCorrectRatio = test.minCorrectRatio
                stage = questions.isEmpty ? .noContent : .answering
            } catch {
                guard generation == self.generation else { return }
                stage = .loadFailed(error.asAPIError.userMessage)
            }
        }
    }

    /// Loads the test again after a failure, on the same route: onboarding has no account to load it with.
    @discardableResult
    func retryLoad() -> Task<Void, Never> {
        start(savesLevel: savesLevel)
    }

    /// Leaves the on-screen stage alone: this runs while the test is animating away.
    func cancel() {
        generation += 1
    }

    func select(_ optionID: String) {
        guard stage == .answering, optionID != selectedOptionID else { return }
        selectedOptionID = optionID
        haptics.selectionChanged()
    }

    /// Locks in the selected option. Each question is answered once, with no going back.
    func confirmAnswer() async {
        guard let selectedOptionID else { return }
        await record(optionID: selectedOptionID)
    }

    /// Counts as wrong, which keeps a guess from placing the learner too high.
    func skipQuestion() async {
        haptics.selectionChanged()
        await record(optionID: nil)
    }

    private func record(optionID: String?) async {
        guard stage == .answering, let question = currentQuestion else { return }
        selectedOptionID = nil
        if optionID == question.correctOptionId {
            correctCount += 1
        } else {
            wrongInLevel += 1
        }
        let levelSize = questions.filter { $0.level == question.level }.count
        let hasFailed = Double(levelSize - wrongInLevel) / Double(levelSize) < minCorrectRatio
        if !hasFailed, isOnLastQuestion || questions[index + 1].level != question.level {
            passedLevel = question.level
            wrongInLevel = 0
        }
        if hasFailed || isOnLastQuestion {
            await finish(PlacementResult(proficiencyLevel: passedLevel, correctCount: correctCount, totalCount: index + 1))
        } else {
            index += 1
        }
    }

    func retrySave() async {
        guard case .saveFailed(_, canRetry: true) = stage, let result else { return }
        await finish(result)
    }

    private func finish(_ result: PlacementResult) async {
        self.result = result
        let generation = generation
        do {
            if savesLevel {
                stage = .saving
                try await api.updateLevels(result.proficiencyLevel)
                guard generation == self.generation else { return }
            }
            stage = .finished(result)
            haptics.success()
            if savesLevel { await onPlaced?() }
        } catch {
            guard generation == self.generation else { return }
            let failure = error.asAPIError
            stage = .saveFailed(failure.userMessage, canRetry: failure.isRetryable)
        }
    }
}
