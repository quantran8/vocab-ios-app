import XCTest
@testable import Syll

@MainActor
final class SoundEffectsSettingTests: XCTestCase {
    private final class RecordingSounds: SoundEffectsPlaying {
        var calls: [String] = []

        func playCorrect() { calls.append("correct") }
        func playWrong() { calls.append("wrong") }
        func playClick() { calls.append("click") }
        func prepareCues(_ names: [String]) { calls.append("prepare") }
        func playCue(_ name: String) { calls.append("cue") }
        func stopCue(_ name: String) { calls.append("stop") }
    }

    private var defaults: UserDefaults!
    private var suiteName: String!
    private var player: RecordingSounds!

    override func setUp() async throws {
        suiteName = "SoundEffectsSettingTests-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
        player = RecordingSounds()
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
    }

    private func makeSettings() -> AppSettingsStore {
        AppSettingsStore(
            feedback: SettingsAwareFeedback(base: NoOpFeedback()),
            sounds: SettingsAwareSoundEffects(base: player),
            defaults: defaults
        )
    }

    private func playEverything(_ sounds: SoundEffectsPlaying) {
        sounds.playCorrect()
        sounds.playWrong()
        sounds.playClick()
        sounds.prepareCues(["a"])
        sounds.playCue("a")
    }

    func testSoundEffectsAreOnByDefault() {
        let settings = makeSettings()
        XCTAssertTrue(settings.soundEffectsEnabled)

        playEverything(settings.sounds)
        XCTAssertEqual(player.calls, ["correct", "wrong", "click", "prepare", "cue"])
    }

    func testTurningThemOffSilencesEveryEffectAtOnceAndBackOnRestoresThem() {
        let settings = makeSettings()

        settings.soundEffectsEnabled = false
        playEverything(settings.sounds)
        XCTAssertEqual(player.calls, [])

        settings.soundEffectsEnabled = true
        settings.sounds.playClick()
        XCTAssertEqual(player.calls, ["click"])
    }

    func testTheChoiceSurvivesARelaunchAndLeavesHapticsAlone() {
        makeSettings().soundEffectsEnabled = false

        let relaunched = makeSettings()
        XCTAssertFalse(relaunched.soundEffectsEnabled)
        XCTAssertTrue(relaunched.hapticsEnabled)
        playEverything(relaunched.sounds)
        XCTAssertEqual(player.calls, [])
    }
}
