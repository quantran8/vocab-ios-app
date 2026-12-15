import SwiftUI

enum MotionTokens {
    static let press = Animation.easeOut(duration: 0.12)
    static let lift = Animation.spring(response: 0.24, dampingFraction: 0.82)
    static let snap = Animation.spring(response: 0.32, dampingFraction: 0.76)
    /// Time for a `snap` move to come to rest.
    static let snapSettle: Double = 0.4
    /// A cloze word flying between the bank and the blank.
    static let wordFlight = Animation.spring(response: 0.22, dampingFraction: 0.88)
    /// Time for a `wordFlight` move to come to rest.
    static let wordFlightSettle: Double = 0.26
    static let returnToOrigin = Animation.spring(response: 0.34, dampingFraction: 0.84)
    static let feedback = Animation.spring(response: 0.36, dampingFraction: 0.68)
    /// The feedback panel growing or shrinking around its detail (read-aloud syllables), like a system sheet
    /// changing detent: a quick spring that settles with almost no overshoot, the same both ways.
    static let panelExpand = Animation.spring(response: 0.45, dampingFraction: 0.88)
    /// One full wrong-answer shake.
    static let shake = Animation.linear(duration: 0.4)
    /// Time for an answer's own feedback (tile shake / colour, the feedback panel sliding in, Match's wrong-pair
    /// flash) to finish; Syllie reacts to the answer only after it.
    static let answerFeedbackSettle: Double = 0.1
    /// Time for the system keyboard to slide down, before an answer typed on it is checked.
    static let keyboardDismiss: Double = 0.3
    /// One wave of `SpeakerWaveIcon` appearing, and the time between waves while it plays.
    static let speakerWave = Animation.easeOut(duration: 0.18)
    static let speakerWaveStep: Double = 0.28
    /// An SF Symbol swapping glyph (radio, password eye, chevron).
    static let symbolSwap = Animation.easeInOut(duration: 0.2)
    /// The feedback check bounces once the panel has slid in.
    static let feedbackSymbolBounce: Double = 0.25
    /// LP bolt and trophy on a results screen bounce once Syllie has landed and the confetti started.
    static let resultSymbolBounce: Double = 1.4
    static let transitionDuration: Double = 0.36
    static let transition = Animation.timingCurve(0.2, 0.8, 0.2, 1, duration: transitionDuration)
    /// A step sliding in a flow that goes both ways: eases in and settles without overshoot, like a system push.
    static let stepSlide = Animation.spring(response: 0.4, dampingFraction: 1)
    static let progress = Animation.easeOut(duration: 0.4)
    static let entrance = Animation.spring(response: 0.5, dampingFraction: 0.62)
    static let reducedCrossfade = Animation.easeInOut(duration: 0.15)
    /// How long the still splash stays up (reduced motion, or Rive not loaded by then), so it reads as a splash
    /// rather than a flicker.
    static let splashHold: Double = 1.4
    /// The `Launch` artboard's timelines in `syllie.riv`; keep in sync. `intro`:
    static let splashIntro: Double = 0.9
    /// The launch image stays under the Rive view this long; `intro` doesn't move Syllie before frame 8 (0.13 s).
    static let splashHandOff: Double = 0.1
    /// The shorter of the two exits (`exit_from_wait`; `exit_from_rest` takes 0.62 s). Only a floor: the first
    /// screen appears once Rive reports the end of the exit.
    static let splashExit: Double = 0.43
    /// The first screen appears at the latest this long after `exit` was asked for, should Rive never report its end.
    /// `exit_from_wait` can start up to 0.55 s late: the blend into `wait` finishes first.
    static let splashExitLimit: Double = 2
    /// Time for the shimmer band to cross a button.
    static let shimmerSweep: Double = 1.4
    /// Time from one shimmer sweep to the next, including the pause between them.
    static let shimmerCycle: Double = 4
    /// Time for the light to cross a loading skeleton, and from one sweep to the next.
    static let skeletonSweep: Double = 1.2
    static let skeletonCycle: Double = 1.6

    // Word introduction recipes (visual only — never a navigation gate)
    static let introLetter = Animation.spring(response: 0.38, dampingFraction: 0.82)
    static let introBounce = Animation.spring(response: 0.36, dampingFraction: 0.58)
    static let introReveal = Animation.easeOut(duration: 0.28)
    static let introAccent = Animation.spring(response: 0.32, dampingFraction: 0.75)
    static let introSweep = Animation.easeInOut(duration: 0.75)
    static let introLetterStagger: Double = 0.055
    static let introChunkStagger: Double = 0.22
    static let introChunkHold: Double = 0.45

    // Onboarding's greeting (visual only; seconds)
    /// No overshoot: over twenty letters bouncing in turn read as jitter.
    static let welcomeLetter = Animation.spring(response: 0.55, dampingFraction: 1)
    /// After the stage has loaded: leaves room for its first frames and the splash's fade.
    static let welcomeTitleDelay: Double = 0.35
    /// The greeting comes at the latest this long after the screen, should the stage still be loading.
    static let welcomeTitleLimit: Double = 1.5
    static let welcomeTitleStagger: Double = 0.03
    /// When a letter looks at rest (`welcomeLetter`).
    static let welcomeLetterSettle: Double = 0.45
    /// From the start of `play` in the `Welcome` artboard until "hide" rustles (frame 54; Syllie peeks at frame 82). Keep in sync.
    static let welcomeHideLead: Double = 0.9
    /// Syllie hovering over the log-in buttons.
    static let logInHover = Animation.easeInOut(duration: 2.4).repeatForever(autoreverses: true)

    /// A moving illustration (`IllustrationMotion`) starts once its screen has slid in.
    static let illustrationLead: Double = transitionDuration
    /// Syllie starts reading the plan on onboarding's Ready screen as `stepSlide` (a 0.4 s spring) is settling;
    /// the loop opens on a slow lean, so the last of the slide doesn't show.
    static let readyWatchLead: Double = 0.3
    /// `reviewWatch` loops before the nod.
    static let readyWatchLoops = 1

    // Word tiles of a part's opening screen (visual only — "Start" works from the first frame)
    /// The tiles follow the picture's motion by this much, so the two don't move at once.
    static let partTilesAfterArt: Double = 0.4
    static let partTile = Animation.spring(response: 0.36, dampingFraction: 0.74)
    static let partTileStagger: Double = 0.06
    /// The last tile starts at most this long after the first, however many words there are.
    static let partTileStaggerLimit: Double = 0.5
    static let partTileScale: CGFloat = 0.85

    /// The rest of the opening screen coming in under the finished line, after a count.
    static let partArrival = Animation.easeOut(duration: 0.3)

    // Counting the finished part's words before the next part opens (seconds; tapping skips it)
    /// The words rest this long once the screen has slid in, then fly into the count.
    static let partCountRest: Double = 0.2
    static let partCountFlightDuration: Double = 0.3
    static let partCountFlight = Animation.timingCurve(0.45, 0, 0.6, 1, duration: partCountFlightDuration)
    static let partCountStagger: Double = 0.09
    /// The last word leaves at most this long after the first, however many there are.
    static let partCountStaggerLimit: Double = 0.6
    static let partCountTileScale: CGFloat = 0.3
    static let partCountBumpScale: CGFloat = 1.08
    /// The full count stays this long; a short count stays longer, until `partCountLeast` after the words left.
    static let partCountSettle: Double = 0.25
    static let partCountLeast: Double = 0.9
    /// The count shrinking into the "done" line at the top.
    static let partCountShrinkDuration: Double = 0.26
    static let partCountShrink = Animation.timingCurve(0.4, 0, 0.2, 1, duration: partCountShrinkDuration)

    // Scored read-aloud (visual only)
    /// The score ring filling and its number counting up.
    static let scoreRingFill = Animation.easeOut(duration: scoreRingFillDuration)
    static let scoreRingFillDuration: Double = 0.9
    /// Syllables take their colour one by one, in reading order, after the ring has filled.
    static let syllableColorStagger: Double = 0.14
    static let syllableColor = Animation.easeOut(duration: 0.3)
    /// One pass of the light sweeping over the word while a take is scored.
    static let scoringSweepPeriod: Double = 1.3

    // Year in Review (visual only; every page shows its end state at once with reduced motion)
    static let yearRise = Animation.spring(response: 0.55, dampingFraction: 0.85)
    static let yearPop = Animation.spring(response: 0.45, dampingFraction: 0.6)
    static let yearGrow = Animation.spring(response: 0.6, dampingFraction: 0.85)
    static let yearFade = Animation.easeOut(duration: 0.6)
    static let yearCount = Animation.easeOut(duration: 1.3)
    /// A stamp struck onto the page, and the postmark slammed over the stamps.
    static let yearStamp = Animation.spring(response: 0.3, dampingFraction: 0.55)
    static let yearSlam = Animation.spring(response: 0.35, dampingFraction: 0.5)
    /// A finished picture swinging onto its nail.
    static let yearHang = Animation.spring(response: 0.7, dampingFraction: 0.45)
    /// The ticket's paper plane: slow takeoff, fast cruise, slow landing; the distance counts on the same curve.
    static let yearFlightDuration: Double = 2.4
    static let yearFlight = Animation.timingCurve(0.65, 0, 0.35, 1, duration: yearFlightDuration)
    static let yearFlightDelay: Double = 0.9
    /// A card dealt onto the review pile: the first few slowly, the riffle fast.
    static let yearDeal = Animation.spring(response: 0.45, dampingFraction: 0.72)
    static let yearRiffle = Animation.easeOut(duration: 0.26)
    static let yearFlipHalf: Double = 0.25
    static let yearStampStagger: Double = 0.035
    /// One turn of the cover's word rings, and one rise and fall of the drifting words.
    static let yearRingTurn: Double = 120
    static let yearDrift: Double = 6.5

    // Toast (`Toast.swift`)
    /// How long a toast stays: this, plus `toastHoldPerCharacter` for each character, at most `toastMaxHold`.
    static let toastHold: Double = 2
    static let toastHoldPerCharacter: Double = 0.04
    static let toastMaxHold: Double = 6
    /// Added while VoiceOver runs, which reads the toast aloud.
    static let toastVoiceOverExtraHold: Double = 3

    // End-of-session results (visual only)
    static let celebrationStatsDelay: Double = 0.25
    static let celebrationStagger: Double = 0.08
    /// The title sliding up as Syllie shrinks into his place in a short celebration.
    static let celebrationTitleSettle = Animation.timingCurve(0.35, 0, 0.3, 1, duration: 0.28)
    /// The counted words swelling with the big firework, before `entrance` brings them back.
    static let milestoneNumberSwellDuration: Double = 0.14
    static let milestoneNumberSwell = Animation.easeOut(duration: milestoneNumberSwellDuration)
    static let milestoneNumberScale: CGFloat = 1.28
    /// A Tier's badge spinning out of the burst, then floating up and down.
    static let milestoneBadge = Animation.spring(response: 0.5, dampingFraction: 0.6)
    static let milestoneBadgeSettle: Double = 0.7
    static let milestoneBadgeFloat = Animation.easeInOut(duration: 1.3).repeatForever(autoreverses: true)
    static let milestoneBadgeRise: CGFloat = 6

    static let pressedScale: CGFloat = 0.97
    static let liftedScale: CGFloat = 1.04
    static let pulseScale: CGFloat = 1.03
    static let enterOffset: CGFloat = 13
}
