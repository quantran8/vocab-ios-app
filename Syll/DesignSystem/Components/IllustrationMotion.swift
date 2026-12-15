import Lottie
import SwiftUI

extension Illustration {
    /// Pictures that play once where they mark something the learner just did (design/DESIGN_SYSTEM.md §4.7).
    /// Their Lottie files are built from the same SVGs by .claude/skills/syll-illustration/motion.py.
    static let moving: Set<Illustration> = [.reviewCards, .newWordBox, .newMeaning, .fullJar, .premiumChestOpen,
                                            .flyingEnvelope]

    /// `motion-<name>.json` in the bundle; its last frame is the still picture.
    var motion: LottieAnimation? {
        Self.moving.contains(self) ? LottieAnimation.named("motion-\(rawValue)") : nil
    }

    /// The motion's canvas, nil when it has none or its file is missing.
    var motionSize: CGSize? { motion?.size }
}

/// An illustration that plays its motion once, `delay` after it appears, then rests on its last frame: the still
/// picture. With reduced motion, or for a picture without motion, it is the still picture.
struct IllustrationMotion: View {
    let art: Illustration
    var delay: Double = MotionTokens.illustrationLead
    @Environment(\.motion) private var motion
    @State private var isPlaying = false

    var body: some View {
        if !motion.reduceMotion, let animation = art.motion {
            LottieView(animation: animation)
                .playbackMode(isPlaying
                    ? .playing(.fromProgress(0, toProgress: 1, loopMode: .playOnce))
                    : .paused(at: .progress(0)))
                .resizable()
                .configure { $0.contentMode = .scaleAspectFit }
                .flipsForRightToLeftLayoutDirection(art.isDirectional)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .task {
                    try? await Task.sleep(for: .seconds(delay))
                    isPlaying = true
                }
        } else {
            IllustrationImage(art: art)
        }
    }
}

#Preview {
    @Previewable @State var replay = 0
    ScrollView {
        VStack(spacing: Spacing.l) {
            ForEach(Illustration.moving.sorted { $0.rawValue < $1.rawValue }, id: \.self) {
                IllustrationMotion(art: $0)
                    .frame(width: 180, height: 160)
            }
        }
        .id(replay)
        .frame(maxWidth: .infinity)
        .padding()
    }
    .onTapGesture { replay += 1 }
}
