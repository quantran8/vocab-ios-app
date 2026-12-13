import SwiftUI

/// The Learn word introduction: centered spelling hero (animated unless turned off) with IPA and audio.
/// `.card` (live practice, design/ui-design-mockup/ui-mockup.html 1.10): the part of speech is an italic line under the word
/// (it belongs to the word, not the meaning); one card, labelled new word or new meaning, holds the meaning and the
/// example, and the English definition opens in place behind "See details".
/// `.flat` (demo engine): Part of speech, Meaning, Definition and In context sections, each under an eyebrow.
struct WordIntroContent: View {
    enum Style { case flat, card }

    let word: VocabularyItem
    let presentation: IntroductionPresentation
    /// Plays recorded audio when there is some; otherwise the word is spoken by the device.
    var playAudio: (() -> Void)?
    /// Whether `playAudio`'s clip is playing right now, for the speaker waves.
    var isPlayingAudio = false
    var animatesWord = true
    var style: Style = .flat
    /// Card style: what the card teaches, above the meaning. No CEFR level here: the Learning card shows the level in
    /// use, and the word page shows each meaning's (docs/scope-and-level-proposal.md 3.4).
    var kindLabel: LocalizedStringKey?
    @Environment(SpeechPlayer.self) private var speech
    @Environment(\.motion) private var motion
    /// Card style: whether the definition is open. Presentation only; never affects the session.
    @State private var showsDetails = false
    /// Live session only: the flag at the trailing end of the card's last row.
    @Environment(\.contentReportAction) private var report

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: style == .card ? Spacing.s : Spacing.xs) {
                IntroMotionHost(word: word.term, presentation: presentation, animates: animatesWord)
                if style == .card, let partOfSpeech = word.partOfSpeechLabel {
                    Text(verbatim: partOfSpeech)
                        .font(Typography.secondary)
                        .italic()
                        .foregroundStyle(Color.mutedInk)
                }
                WordPronunciation(
                    term: word.term,
                    ipa: word.ipa,
                    playAudio: playAudio,
                    isPlayingAudio: isPlayingAudio,
                    style: style == .card ? .hero : .standard
                )
            }
            // Flat: with the first section's top padding, this makes the 32pt gap between hero and information.
            // Card: mt-7 above the card.
            .padding(.bottom, style == .card ? Spacing.l : Spacing.m)

            switch style {
            case .flat:
                sections
            case .card:
                cardSections
                    .padding(.horizontal, Spacing.m)
                    .padding(.vertical, Spacing.xxs)
                    .cardSurface()
            }
        }
        .onChange(of: word.id) { showsDetails = false }
        .onDisappear { speech.stop() }
    }

    /// Meaning, then the example; the definition stays closed until the learner asks for it.
    private var cardSections: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                if let kindLabel {
                    Eyebrow(text: kindLabel, color: .selectedInk)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text(verbatim: word.meaningVi)
                    .font(Typography.wordMeaning)
                    .tracking(Typography.tightTracking)
                    .foregroundStyle(Color.ink)
                    .accessibilityLabel(Text("Vietnamese meaning: \(word.meaningVi)"))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, Spacing.m)

            if !word.example.isEmpty {
                CardDivider()
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    HighlightedSentence(sentence: word.example, term: word.term)
                        .font(Typography.body)
                        .foregroundStyle(bodyColor)
                    ExampleTranslation(text: word.exampleTranslation, sentence: word.example)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, Spacing.m)
            }

            if let definition = word.definitionEN {
                if showsDetails {
                    CardDivider()
                    section("Definition") {
                        Text(verbatim: definition)
                            .font(Typography.body)
                            .foregroundStyle(bodyColor)
                    }
                    .transition(.opacity)
                }
            }
            if word.definitionEN != nil || report != nil {
                CardDivider()
                HStack(spacing: Spacing.s) {
                    if word.definitionEN != nil {
                        detailsToggle
                    } else {
                        Spacer(minLength: 0)
                    }
                    if let report {
                        // Its own 44 pt target, apart from the toggle: the glyph sits on the card's inner edge.
                        ContentReportButton(isEnabled: report.isEnabled, action: report.open)
                            .padding(.trailing, -Spacing.s)
                    }
                }
                .frame(minHeight: Spacing.minTouchTarget + Spacing.xxs)
            }
        }
    }

    private var detailsToggle: some View {
        Button {
            motion.perform(MotionTokens.transition) { showsDetails.toggle() }
        } label: {
            // With a report flag in the row, the chevron follows the label so the row's two controls stay apart.
            HStack(spacing: Spacing.xs) {
                Text(showsDetails ? LocalizedStringKey("Show less") : LocalizedStringKey("See details"))
                if report == nil { Spacer(minLength: 0) }
                Image(systemName: showsDetails ? "chevron.up" : "chevron.down")
                    .font(.footnote.weight(.semibold))
                    .accessibilityHidden(true)
                if report != nil { Spacer(minLength: 0) }
            }
            .font(Typography.secondary.weight(.semibold))
            .foregroundStyle(Color.mutedInk)
            .frame(maxWidth: .infinity, minHeight: Spacing.minTouchTarget + Spacing.xxs)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScaleButtonStyle())
    }

    @ViewBuilder private var sections: some View {
        VStack(spacing: 0) {
            // Meaning is always present, so anchoring dividers on it keeps them strictly between sections.
            if let partOfSpeech = word.partOfSpeechLabel {
                section("Part of speech") {
                    Text(verbatim: partOfSpeech)
                        .font(Typography.wordClass)
                        .foregroundStyle(Color.ink)
                }
                divider
            }

            section("Meaning") {
                Text(verbatim: word.meaningVi)
                    .font(Typography.wordMeaning)
                    .tracking(style == .card ? Typography.tightTracking : 0)
                    .foregroundStyle(Color.ink)
                    .accessibilityLabel(Text("Vietnamese meaning: \(word.meaningVi)"))
            }

            if let definition = word.definitionEN {
                divider
                section("Definition") {
                    Text(verbatim: definition)
                        .font(Typography.body)
                        .foregroundStyle(bodyColor)
                }
            }

            if !word.example.isEmpty {
                divider
                section("In context") {
                    VStack(alignment: .leading, spacing: style == .card ? Spacing.xs : Spacing.s) {
                        Text(LearnView.highlight(word.term, in: word.example))
                            .font(Typography.body)
                            .foregroundStyle(bodyColor)
                        ExampleTranslation(text: word.exampleTranslation, sentence: word.example)
                    }
                }
            }
        }
    }

    private var bodyColor: Color { style == .card ? .ink700 : .ink }

    /// Card style: 1.5 pt Ink 100 hairline; flat: the older 1 pt stroke.
    @ViewBuilder private var divider: some View {
        switch style {
        case .card:
            CardDivider()
        case .flat:
            Rectangle()
                .fill(Color.stroke)
                .frame(height: 1)
        }
    }

    private func section<Content: View>(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: style == .card ? Spacing.xxs : Spacing.xs) {
            Eyebrow(text: title)
                .accessibilityAddTraits(.isHeader)
            content()
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, Spacing.m)
    }
}

/// IPA next to the play button. Plays recorded audio when there is some; otherwise the device speaks the word.
struct WordPronunciation: View {
    /// `.hero` is the word intro card's: 44 pt Blue 50 button, Ink 600 IPA.
    enum Style { case standard, hero, compact }

    let term: String
    let ipa: String?
    var playAudio: (() -> Void)?
    /// Whether `playAudio`'s clip is playing right now. Without `playAudio` the device speech is watched instead.
    var isPlayingAudio = false
    var style: Style = .standard
    var usesWhiteSurface = false
    @Environment(SpeechPlayer.self) private var speech

    private var isPlaying: Bool { playAudio == nil ? (speech.isSpeaking && speech.spokenText == term && speech.spokenIPA == ipa) : isPlayingAudio }
    private var buttonSize: CGFloat { style == .hero ? 44 : 36 }
    /// Icon side: half the button.
    private var iconSide: CGFloat { style == .hero ? 22 : 18 }

    var body: some View {
        HStack(spacing: Spacing.s) {
            if let ipa {
                Text(verbatim: ipa)
                    .font(style == .compact ? Typography.ipaCard : Typography.body)
                    .foregroundStyle(style == .hero ? Color.bodyInk : Color.mutedInk)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel(Text("IPA: \(ipa)"))
            }
            Button {
                if let playAudio {
                    playAudio()
                } else {
                    _ = speech.speak(term, ipa: ipa)
                }
            } label: {
                Group {
                    if playAudio != nil || speech.isAvailable {
                        SpeakerWaveIcon(isPlaying: isPlaying, side: iconSide)
                    } else {
                        Image(systemName: "speaker.slash")
                            .font(.system(size: 22, weight: .medium))
                    }
                }
                .foregroundStyle((playAudio != nil || speech.isAvailable) ? (style == .hero ? Color.link : Color.interactive) : Color.disabledInk)
                .frame(width: buttonSize, height: buttonSize)
                .background((playAudio != nil || speech.isAvailable) ? (usesWhiteSurface ? Color.white : Color.selectedSurface) : Color.disabledSurface, in: Circle())
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Circle())
            }
            .buttonStyle(PressScaleButtonStyle())
            .disabled(playAudio == nil && !speech.isAvailable)
            .accessibilityLabel(Text((playAudio != nil || speech.isAvailable) ? "Play pronunciation" : "Audio unavailable"))
            .accessibilityValue(isPlaying ? Text("Playing") : Text(verbatim: ""))
        }
    }
}

/// The example's translation; its place under the sentence marks it, so it has no icon. Nothing when there is none, or
/// when it only repeats the sentence (meanings in English).
struct ExampleTranslation: View {
    let text: String?
    let sentence: String

    var body: some View {
        if let shown = Self.shown(text, under: sentence) {
            Text(verbatim: shown)
                .font(Typography.secondary)
                .foregroundStyle(Color.mutedInk)
                .accessibilityLabel(Text("Translation"))
                .accessibilityValue(Text(verbatim: shown))
        }
    }

    nonisolated static func shown(_ translation: String?, under sentence: String) -> String? {
        guard let text = translation?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty,
              text.caseInsensitiveCompare(sentence.trimmingCharacters(in: .whitespacesAndNewlines)) != .orderedSame
        else { return nil }
        return text
    }
}
