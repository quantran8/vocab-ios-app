import SwiftUI

/// A learner's avatar: the first letter of their public name on the pattern they chose.
/// A missing or unknown key shows the letter on plain Blue 100.
struct AvatarView: View {
    let key: String
    var size: CGFloat = Spacing.iconBadge
    /// Nil draws a circle.
    var cornerRadius: CGFloat? = nil
    /// The name whose first letter is shown.
    let name: String

    var body: some View {
        let shape = cornerRadius.map { AnyShape(RoundedRectangle(cornerRadius: $0, style: .continuous)) } ?? AnyShape(Circle())
        let pattern = AvatarPattern(key: key)
        ZStack {
            if let pattern {
                Image(pattern.assetName)
                    .resizable()
            } else {
                Color.blue100
            }
            Text(verbatim: name.prefix(1).uppercased())
                // Fixed to the avatar's size: the pattern keeps exactly this much room clear behind the letter.
                .font(.system(size: size * 0.46, weight: .heavy))
                .foregroundStyle(pattern?.letterColor ?? .blue700)
        }
        .frame(width: size, height: size)
        .clipShape(shape)
        .accessibilityHidden(true)
    }
}

/// Profile's Tier card: current Tier, LP toward the next one and a progress bar in the current Tier's colour (Sun before the first).
/// Learning days stay on the detail screen.
struct ProfileTierCard: View {
    let summary: TierSummary
    var next: NextTier?

    private var key: TierKey? { summary.level > 0 ? summary.key : nil }

    /// Like the badge, a key this build doesn't know takes its level's colour.
    private var barColor: Color {
        guard summary.level > 0 else { return .reward }
        let known = TierKey.allCases.filter { $0 != .unknown }
        let tier = key.flatMap { $0 == .unknown ? nil : $0 } ?? known[min(summary.level, known.count) - 1]
        return Color(hex: tier.accentRGB)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            HStack(spacing: Spacing.s) {
                IllustrationImage(art: .tierBadge(level: summary.level, key: key))
                    .frame(width: Spacing.iconBadge, height: Spacing.iconBadge)
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Group {
                        if let key { Text(key.name) } else { Text("No Tier yet") }
                    }
                    .font(Typography.emphasis)
                    .foregroundStyle(Color.ink)
                    Group {
                        if let next {
                            Text("Progress to \((next.key ?? .unknown).localizedName)")
                        } else {
                            Text("Current Tier")
                        }
                    }
                    .font(Typography.micro)
                    .foregroundStyle(Color.mutedInk)
                }
                Spacer(minLength: Spacing.xs)
                if let next {
                    Text("\(summary.lifetimeLP) / \(next.minLifetimeLP) LP")
                        .font(Typography.secondary.weight(.bold).monospacedDigit())
                        .foregroundStyle(Color.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
            if let next {
                ProgressBar(
                    fraction: next.minLifetimeLP > 0
                        ? CGFloat(min(Double(summary.lifetimeLP) / Double(next.minLifetimeLP), 1)) : 1,
                    color: barColor,
                    height: Spacing.s - 2
                )
            } else if key != nil {
                Text("You’ve reached the highest Tier. Your LP keeps adding up.")
                    .font(Typography.micro)
                    .foregroundStyle(Color.mutedInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(Spacing.m)
        .cardSurface()
        .accessibilityElement(children: .combine)
    }
}

/// Lifetime-Tier badge beside a name on a leaderboard row. Level 0 shows nothing: there is no "Tier 0".
struct TierBadgeIcon: View {
    let badge: TierBadge

    var body: some View {
        if badge.level > 0 {
            IllustrationImage(art: .tierBadge(level: badge.level, key: badge.key))
                .frame(width: Spacing.l, height: Spacing.l)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text((badge.key ?? .unknown).name))
        }
    }
}

extension TierKey {
    /// The rim of the Tier's badge (RGB), `TIER` in the illustrations' `gen.py`; DESIGN_SYSTEM 4.7.
    var accentRGB: UInt32 {
        switch self {
        case .firstSteps: 0xC27A52
        case .inMotion: 0xEE7A1C
        case .buildingUp: 0x1FA396
        case .steadyEffort, .unknown: 0x3894D4
        case .committed: 0xDB4F92
        case .dedicated: 0x4F5ED3
        case .lastingMark: 0xFFB800
        }
    }
}

extension Illustration {
    /// The badge for a Tier. A key this build doesn't know (a Tier added on the server) falls back to its level.
    static func tierBadge(level: Int, key: TierKey?) -> Illustration {
        guard level > 0 else { return .tierNone }
        switch key {
        case .firstSteps: return .tier1
        case .inMotion: return .tier2
        case .buildingUp: return .tier3
        case .steadyEffort: return .tier4
        case .committed: return .tier5
        case .dedicated: return .tier6
        case .lastingMark: return .tier7
        case .unknown, nil:
            let byLevel: [Illustration] = [.tier1, .tier2, .tier3, .tier4, .tier5, .tier6, .tier7]
            return byLevel[min(level, byLevel.count) - 1]
        }
    }
}
