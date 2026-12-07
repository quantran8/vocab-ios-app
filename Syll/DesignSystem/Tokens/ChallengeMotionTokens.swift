import SwiftUI

/// Match Madness timing. Kept short on purpose: nothing on the board blocks the next tap for more than ~200 ms.
extension MotionTokens {
    /// How long a matched pair shows as correct before it fades out.
    static let matchCorrectHold: Double = 0.3
    /// A matched pair fading out of its slots.
    static let matchFadeOut = Animation.easeOut(duration: 0.16)
    /// The next pair fading into the freed slots, once the matched pair is mostly gone.
    static let matchFadeIn = Animation.easeOut(duration: 0.22).delay(0.12)
    /// A wrong pair's shake (one full `ShakeEffect` cycle).
    static let matchShake = Animation.linear(duration: 0.18)
    /// How long the full-screen celebration stays over the results before it clears.
    static let challengeCelebrationHold: Double = 2.6
    /// Every this many matches in a row, Syllie gives a small cheer.
    static let comboMilestone = 5
}

extension MotionTokens {
    /// The "Start" callout over the current map level bobbing up and down.
    static let mapCalloutBob = Animation.easeInOut(duration: 0.9).repeatForever(autoreverses: true)
}

/// The puzzle gallery (design/ui-design-mockup/ui-mockup.html 10.17).
extension MotionTokens {
    /// A picture being hung: it settles from a small tilt with one swing.
    static let galleryHang = Animation.spring(response: 0.7, dampingFraction: 0.45)
    static let galleryHangTilt: Double = 2.5
    /// The label appears once the picture hangs.
    static let galleryLabel = Animation.easeOut(duration: 0.3).delay(0.35)
    /// The picture opening full screen, and back.
    static let galleryFullScreen = Animation.easeInOut(duration: 0.25)
    static let galleryMaxZoom: CGFloat = 3
}

/// Puzzle Challenge (docs/daily-challenge.md §2).
extension MotionTokens {
    /// A matched pair flying into each other, after `matchCorrectHold`.
    static let matchMergeDuration: Double = 0.2
    static let matchMerge = Animation.easeIn(duration: matchMergeDuration)
    /// The stressed syllable swelling while the word is read, and roughly how long a word takes to read.
    static let stressSwell = Animation.spring(response: 0.28, dampingFraction: 0.55)
    /// Small enough that the widest tile (two syllables) stays inside its 8 pt gap and the 16 pt margin.
    static let stressSwellScale: CGFloat = 1.06
    static let stressSwellHold: Double = 0.35
    static let spokenWord: Double = 0.7
    /// A placed puzzle piece turning over to show its part of the picture.
    static let pieceFlip: Double = 0.5
    /// A lost heart falling apart.
    static let heartBreak = Animation.easeIn(duration: 0.5)
    /// From one heartbeat of the wager to the next.
    static let wagerPulse: Double = 1.1
    /// The wager's wait between "This word is right" (or a syllable) and its result: a silence, then one light sweep across the
    /// word (or the chosen syllable). The result is decided at once; only showing it waits.
    static let wagerSpellingSilence: Double = 0.5
    static let wagerSpellingSweep: Double = 0.8
    static let wagerStressSilence: Double = 0.4
    static let wagerStressSweep: Double = 0.6
    /// How long the light stays on one letter, inside the sweep.
    static let wagerSweepLetter: Double = 0.3
    /// The stake's heartbeat while the result is held back.
    static let wagerHeartbeat: Double = 0.9
    /// A lost word first shows the learner's letters marked, then the right word on the same places.
    static let wagerAnswerDelay: Double = 1.3
}
