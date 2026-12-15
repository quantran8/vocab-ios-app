import Lottie
import SwiftUI

/// End-of-session mark: a thick yellow badge that pops in. Decorative only.
struct CelebrationBadge: View {
    @Environment(\.motion) private var motion
    @State private var hasAppeared = false

    var body: some View {
        Image(systemName: "checkmark")
            .font(.system(.largeTitle, weight: .heavy))
            .foregroundStyle(Color.ink)
            .frame(width: 96, height: 96)
            .background(Color.reward, in: Circle())
            .background(Circle().fill(Color.rewardDepth).offset(y: Spacing.buttonDepth))
            .padding(.bottom, Spacing.buttonDepth)
            .scaleEffect(hasAppeared || motion.reduceMotion ? 1 : 0.6)
            .animation(motion.travel(MotionTokens.entrance), value: hasAppeared)
            .accessibilityHidden(true)
            .onAppear { hasAppeared = true }
    }
}

/// Confetti over the whole screen, in the ramps' colours, gone below the bottom edge at the end (design/DESIGN_SYSTEM.md
/// §8). Built in code by .claude/skills/syll-illustration/motion.py (`motion-confetti-<style>.json`, portrait, filled).
/// Once by default; `loops` keeps it going. Never plays with reduced motion.
/// The file is large: it decodes off the main thread, and a screen that knows the moment ahead mounts it early with
/// `fires: false` (frame 0 has every piece off screen), so the cue only starts playback instead of building it.
struct ConfettiBurst: View {
    enum Style: String {
        /// Two poppers fired up from the bottom corners: the moment of a win.
        case burst
        /// Shot down from above the top edge: a longer celebration (the set complete).
        case rain
    }

    var style = Style.burst
    var fires = true
    var loops = false
    @Environment(\.motion) private var motion

    var body: some View {
        if !motion.reduceMotion {
            LottieView { [style] in await Self.load(style) }
                .playbackMode(fires
                    ? .playing(.fromProgress(0, toProgress: 1, loopMode: loops ? .loop : .playOnce))
                    : .paused(at: .progress(0)))
                .resizable()
                .configure { $0.contentMode = .scaleAspectFill }
                .ignoresSafeArea()
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }

    private static func load(_ style: Style) async -> LottieAnimation? {
        await Task.detached(priority: .userInitiated) {
            LottieAnimation.named("motion-confetti-\(style.rawValue)")
        }.value
    }
}
