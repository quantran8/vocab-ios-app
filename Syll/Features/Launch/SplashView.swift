import RiveRuntime
import SwiftUI

/// First screen on launch, from the `Launch` artboard of `syllie.riv`: Syllie glances aside, notices the learner,
/// flies up and hovers near the top in the wind while the account still loads, then shoots off the screen. Only once he is gone does `AppRootView` build
/// the first screen: building it during the flight would show through and make the animation stutter.
///
/// The static launch screen's `LaunchSyllieV2` (centred on the full screen) stays up until the Rive view has drawn;
/// the artboard starts on exactly that pose, so neither hand-off jumps. With reduced motion, or if Rive isn't ready
/// in time, the image is the whole splash.
struct SplashView: View {
    /// The account has loaded (or there is none): Syllie may leave.
    let isReady: Bool
    /// Syllie is off the screen: the first screen can appear.
    let onFinished: () -> Void

    @Environment(\.motion) private var motion
    @StateObject private var player = LaunchSylliePlayer()
    @State private var stage: Stage = .still
    /// The intro (or the still image's minimum time) is over.
    @State private var hasHeld = false
    @State private var isLeaving = false
    @State private var isFinished = false

    private enum Stage {
        /// Only the image.
        case still
        /// Rive plays; the image stays beneath it until it has drawn its first frames.
        case handOff
        case playing
    }

    /// The `Launch` artboard, the size of the largest iPhone: at 1:1 Syllie is as large as in `LaunchSyllieV2`.
    private static let artboardSize = CGSize(width: 440, height: 956)

    var body: some View {
        // An overlay, so the artboard can be larger than the screen without stretching the layout.
        SwiftUI.Color.clear
            .overlay {
                ZStack {
                    if stage != .playing {
                        Image("LaunchSyllieV2")
                    }
                    if stage != .still, let rive = player.rive {
                        RiveUIViewRepresentable(rive: rive)
                            .frame(width: Self.artboardSize.width, height: Self.artboardSize.height)
                    }
                }
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: "Syll"))
            .accessibilityHidden(isLeaving)
            .task { await play() }
            .task { await holdStill() }
            // Watched from `body`, not read in the tasks above: they keep the `isReady` they started with.
            .onChange(of: isReady && hasHeld) { _, canLeave in
                if canLeave { leave() }
            }
    }

    private func play() async {
        guard !motion.reduceMotion else { return }
        await player.load()
        // Too late: the still image has already done its time.
        guard player.rive != nil, !hasHeld else { return }
        stage = .handOff
        try? await Task.sleep(for: .seconds(MotionTokens.splashHandOff))
        stage = .playing
        try? await Task.sleep(for: .seconds(MotionTokens.splashIntro - MotionTokens.splashHandOff))
        hasHeld = true
    }

    /// The splash without Rive, so a slow or failed load never keeps the learner out of the app.
    private func holdStill() async {
        try? await Task.sleep(for: .seconds(MotionTokens.splashHold))
        guard stage == .still else { return }
        hasHeld = true
    }

    private func leave() {
        guard !isLeaving else { return }
        isLeaving = true
        guard stage != .still else {
            finish()
            return
        }
        // Rive says when `exit` has really played to its end; its clock can lag behind the app's at launch.
        Task {
            async let flight: Void = player.leave()
            try? await Task.sleep(for: .seconds(MotionTokens.splashExit))
            await flight
            finish()
        }
        // A missing signal must never keep the learner out of the app.
        Task {
            try? await Task.sleep(for: .seconds(MotionTokens.splashExitLimit))
            finish()
        }
    }

    private func finish() {
        guard !isFinished else { return }
        isFinished = true
        onFinished()
    }
}

/// Loads the `Launch` artboard and keeps its view model instance, so the view can let Syllie leave.
@MainActor
private final class LaunchSylliePlayer: ObservableObject {
    @Published private(set) var rive: Rive?
    private var instance: ViewModelInstance?
    private var stateMachine: StateMachine?

    func load() async {
        guard rive == nil else { return }
        do {
            let file = try await SyllieFile.shared()
            let artboard = try await file.createArtboard("Launch")
            let instance = try await file.createViewModelInstance(.viewModelDefault(from: .artboardDefault(artboard)))
            let stateMachine = try await artboard.createStateMachine("Launch", binding: instance)
            self.instance = instance
            self.stateMachine = stateMachine
            rive = try await Rive(file: file, artboard: artboard, stateMachine: stateMachine, fit: .contain(alignment: .center))
        } catch {
            // The still image is the splash then.
        }
    }

    /// Plays `exit`, at once from `wait` or as soon as `intro` is over, and returns when it has ended: the only
    /// point where the state machine comes to rest (`wait` loops).
    func leave() async {
        guard let instance, let stateMachine else { return }
        let settled = stateMachine.settledStream()
        instance.setValue(of: BoolProperty(path: "ready"), to: true)
        for await _ in settled { return }
    }
}

#Preview {
    SplashView(isReady: true, onFinished: {})
        .background(SwiftUI.Color.canvas)
}
