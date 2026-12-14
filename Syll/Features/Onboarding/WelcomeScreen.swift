import RiveRuntime
import SwiftUI

/// The app's first screen: Syllie at play, the app's greeting, one button (design/ui-design-mockup/ui-mockup.html, 0b.2).
struct WelcomeScreen: View {
    @Environment(OnboardingStore.self) private var store
    @Environment(AuthStore.self) private var auth
    @Environment(\.motion) private var motion

    var body: some View {
        VStack(spacing: 0) {
            // Not `ignoresSafeArea`: it is dropped while a transition moves the screen off the edge, and the stage would jump.
            WelcomeStage()
                .padding(.top, -Self.topInset)

            VStack(spacing: Spacing.s) {
                if let notice = auth.accountDeletedNotice {
                    Text(verbatim: notice)
                        .font(Typography.secondary)
                        .foregroundStyle(Color.bodyInk)
                }
                WelcomeTitle()
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.top, Spacing.xl)
            .padding(.bottom, Spacing.m)
            .layoutPriority(1)

            VStack(spacing: 0) {
                PinnedActionBar {
                    PrimaryButton(title: "Get started") {
                        auth.clearError()
                        motion.perform(MotionTokens.transition) { store.begin() }
                    }
                }
                AuthFooterLink(prompt: "Already have an account?", link: "Log in", action: openLogIn)
            }
            .layoutPriority(1)
        }
    }

    private static var topInset: CGFloat {
        UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow }
            .first?.safeAreaInsets.top ?? 0
    }

    /// An account that hasn't finished onboarding is signed out first, or a learner in the wrong one could never leave it;
    /// signed out, this device then opens on log-in (`AppRootView.showsLogIn`).
    private func openLogIn() {
        auth.clearError()
        if auth.phase == .signedIn {
            Task { await auth.signOut() }
        } else {
            store.openSignIn()
        }
    }
}

/// The greeting: its letters spring up one by one as the screen appears.
private struct WelcomeTitle: View {
    @Environment(\.motion) private var motion
    @State private var hasArrived = false

    private let text = String(localized: "Welcome to Syll", bundle: .appLanguage)

    private var isShown: Bool { hasArrived || motion.reduceMotion }

    var body: some View {
        // At large text sizes the line has to wrap, which separate letters can't.
        ViewThatFits(in: .horizontal) {
            letters
            Text(verbatim: text)
        }
        .font(Typography.display)
        .tracking(Typography.displayTracking)
        .foregroundStyle(Color.ink)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: text))
        .accessibilityAddTraits(.isHeader)
        .task(id: motion.reduceMotion) {
            guard !motion.reduceMotion else { return }
            try? await Task.sleep(for: .seconds(MotionTokens.welcomeTitleDelay))
            guard !Task.isCancelled else { return }
            hasArrived = true
        }
    }

    private var letters: some View {
        let lines = Self.pieces(of: text)
        return VStack(spacing: 0) {
            ForEach(Array(lines.enumerated()), id: \.offset) { line, pieces in
                let start = lines[..<line].reduce(0) { $0 + $1.count }
                HStack(spacing: 0) {
                    ForEach(Array(pieces.enumerated()), id: \.offset) { index, piece in
                        letter(piece, at: start + index)
                    }
                }
            }
        }
        .fixedSize()
    }

    private func letter(_ piece: String, at index: Int) -> some View {
        Text(verbatim: piece)
            .scaleEffect(isShown ? 1 : 0.6, anchor: .bottom)
            .offset(y: isShown ? 0 : 26)
            .opacity(isShown ? 1 : 0)
            .animation(motion.animation(MotionTokens.entrance.delay(Double(index) * MotionTokens.welcomeTitleStagger)), value: isShown)
    }

    /// Letters by line; whole words for Arabic and Devanagari, whose letters join and change shape with their neighbours.
    private static func pieces(of text: String) -> [[String]] {
        let joins = text.unicodeScalars.contains { (0x0600...0x06FF).contains($0.value) || (0x0900...0x097F).contains($0.value) }
        return text.split(separator: "\n").map { line in
            guard joins else { return line.map(String.init) }
            let words = line.split(separator: " ").map(String.init)
            return words.dropLast().map { $0 + " " } + words.suffix(1)
        }
    }
}

/// Words float around Syllie and he plays what each one means: bounces on "bounce", peeks from behind "hide", dozes off on
/// "sleep". The `Welcome` artboard of `syllie.riv`; only the meanings come from here, as images, so they are translated and
/// move with their tiles. Reduced motion shows one still frame. Decorative, hidden from VoiceOver.
private struct WelcomeStage: View {
    @Environment(\.motion) private var motion
    @StateObject private var player = WelcomePlayer()

    var body: some View {
        Group {
            if let rive = player.rive {
                RiveUIViewRepresentable(rive: rive)
            } else {
                SwiftUI.Color.clear
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { sky }
        .clipped()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task { await player.load(isStill: motion.reduceMotion) }
    }

    /// Behind the artboard, whose white cloud bank ends the sky and runs into the canvas below.
    private var sky: LinearGradient {
        LinearGradient(stops: [.init(color: .blue200, location: 0), .init(color: .blue100, location: 0.48), .init(color: .blue50, location: 1)],
                       startPoint: .top, endPoint: .bottom)
    }
}

@MainActor
private final class WelcomePlayer: ObservableObject {
    @Published private(set) var rive: Rive?
    private var instance: ViewModelInstance?

    /// The placeholder image's size in the artboard, in points at 3x.
    private static let meaningSize = CGSize(width: 140, height: 22)

    func load(isStill: Bool) async {
        guard rive == nil else { return }
        do {
            let file = try await SyllieFile.shared()
            let artboard = try await file.createArtboard("Welcome")
            let instance = try await file.createViewModelInstance(.viewModelDefault(from: .artboardDefault(artboard)))
            instance.setValue(of: BoolProperty(path: "still"), to: isStill)
            let meanings = [
                "bounceMeaning": String(localized: "jump up and down", bundle: .appLanguage),
                "hideMeaning": String(localized: "stay out of sight", bundle: .appLanguage),
                "sleepMeaning": String(localized: "rest with eyes closed", bundle: .appLanguage),
            ]
            for (property, meaning) in meanings {
                // A meaning that can't be drawn leaves its tile with the word alone.
                guard let data = Self.png(of: meaning), let image = try? await SyllieFile.decodeImage(from: data) else { continue }
                instance.setValue(of: ImageProperty(path: property), to: image)
            }
            let stateMachine = try await artboard.createStateMachine("Welcome", binding: instance)
            self.instance = instance
            rive = try await Rive(file: file, artboard: artboard, stateMachine: stateMachine, fit: .contain(alignment: .center))
        } catch {
            // Decorative: without the file the stage stays empty.
        }
    }

    private static func png(of meaning: String) -> Data? {
        let label = Text(verbatim: meaning)
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(Color.blue100)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .frame(width: meaningSize.width, height: meaningSize.height)
        let renderer = ImageRenderer(content: label)
        renderer.scale = 3
        return renderer.uiImage?.pngData()
    }
}
