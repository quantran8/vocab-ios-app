import SwiftUI

/// Why the paywall opened; it picks the subtitle, so the learner sees the limit they just met.
enum PaywallReason: Equatable {
    case general
    /// Tried to choose more topics than the free plan allows.
    case topics(max: Int)
    /// Tried to switch collection: the free plan keeps the first one saved (`FREE_COLLECTION_LOCKED`).
    case collection
    /// The free plan's new words are used up.
    case words(max: Int)
    /// A free take was checked on the device, without a pronunciation score.
    case speaking
}

/// The links App Review asks for next to a subscription. The privacy policy comes from Info.plist
/// (`PrivacyPolicyURL`); without it the link is left out.
enum PremiumLinks {
    static let terms = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static var privacy: URL? {
        (Bundle.main.object(forInfoDictionaryKey: "PrivacyPolicyURL") as? String).flatMap { $0.isEmpty ? nil : URL(string: $0) }
    }
}

/// Premium sheet in two steps (redesign v1, 6.1 and 6.2), laid out after Brilliant's paywall in Syll's own materials and the
/// Premium identity: the Grape → Coral wash, a fan of word cards as the key visual, "Premium" in the signature gradient.
/// Step 1 compares Free and Premium (the Premium column a flat Grape block); step 2 lists the server's plans as rows.
/// Out of free words with the limit offer open, the offer (6.2b) replaces step 1. Only the Sun Premium button is pinned.
/// Prices, the trial and the offer's first-year price come from StoreKit. It closes itself once the server says the learner is Premium.
struct PaywallView: View {
    let reason: PaywallReason
    @Environment(PurchaseStore.self) private var purchases
    @Environment(LearnerStore.self) private var learner
    @Environment(\.dismiss) private var dismiss
    @Environment(\.motion) private var motion
    /// Nil until the learner moves: the sheet then opens on the offer or the comparison.
    @State private var chosenStep: Step?
    @State private var selectedID: String?
    @State private var isRedeeming = false
    @State private var offersLoaded = false

    private enum Step {
        case offer, compare, plans
    }

    /// The limit offer's yearly plan, shown while it lasts and the App Store gives this Apple ID its first-year price.
    private var limitOffer: (offer: PremiumOffer, expiresAt: Date)? {
        guard let open = learner.openLimitOffer(),
              let offer = purchases.offers.first(where: { $0.id == open.productId }), offer.introPrice != nil else { return nil }
        return (offer, open.expiresAt)
    }

    /// Opens on the offer only when the free words ran out. While the products load it holds the offer's place;
    /// without a first-year price for this Apple ID it falls back to the comparison.
    private var firstStep: Step {
        guard case .words = reason, learner.openLimitOffer() != nil else { return .compare }
        return !offersLoaded || limitOffer != nil ? .offer : .compare
    }

    private var step: Step { chosenStep ?? firstStep }

    private func go(_ next: Step) {
        motion.perform(MotionTokens.transition) { chosenStep = next }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                if step == .plans {
                    SheetBackButton { go(firstStep) }
                }
                Spacer()
                SheetCloseButton()
            }
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.top, Spacing.xs)

            ZStack {
                switch step {
                case .offer:
                    PaywallOfferStep(offer: limitOffer?.offer, expiresAt: limitOffer?.expiresAt, onOtherPlans: { go(.plans) })
                        .transition(motion.stepTransition(isMovingBack: { step != .plans }))
                case .compare:
                    PaywallCompareStep(reason: reason)
                        .transition(motion.stepTransition(isMovingBack: { step != .plans }))
                case .plans:
                    PaywallPlansStep(selectedID: $selectedID, onRedeem: { isRedeeming = true })
                        .transition(motion.stepTransition(isMovingBack: { step != .plans }))
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)
        }
        .background(alignment: .top) {
            PremiumWash().ignoresSafeArea()
        }
        .safeAreaInset(edge: .bottom) { actionBar }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(Radii.sheet)
        .presentationBackground(Color.surface)
        .task {
            purchases.clearNotice()
            await purchases.loadOffers()
            offersLoaded = true
            if selectedID == nil {
                let plans = PaywallPlanList(offers: purchases.offers, order: learner.paywallProductIDs, limitOfferID: learner.openLimitOffer()?.productId)
                selectedID = (plans.subscriptions.first { $0.period == .year } ?? plans.subscriptions.first ?? plans.lifetime)?.id
            }
        }
        .onChange(of: purchases.didUnlock) { _, unlocked in
            guard unlocked else { return }
            purchases.acknowledgeUnlock()
            dismiss()
        }
        .onChange(of: learner.isPremium) { _, premium in
            // A redeem keeps the paywall up until its own "You’re Premium!" screen is closed.
            if premium, !isRedeeming { dismiss() }
        }
        .sheet(isPresented: $isRedeeming, onDismiss: { if learner.isPremium { dismiss() } }) {
            RedeemCodeSheet()
        }
    }

    private var selectedOffer: PremiumOffer? {
        purchases.offers.first { $0.id == selectedID } ?? purchases.offers.first
    }

    private var actionTitle: LocalizedStringKey {
        switch selectedOffer {
        case let offer? where offer.period == .lifetime: "Buy lifetime"
        case let offer? where offer.introPrice != nil: "Claim offer"
        case let offer? where offer.freeTrial != nil: "Start free trial"
        default: "Subscribe"
        }
    }

    /// Only the main action is pinned, like Brilliant: the Sun Premium button. Restore and redeem sit in the plan step's content.
    private var actionBar: some View {
        VStack(spacing: Spacing.xs) {
            switch step {
            case .compare:
                PrimaryButton(title: "See plans", systemImage: "crown.fill", kind: .premium) { go(.plans) }
            case .offer:
                if purchases.activity != .idle, purchases.activity != .loadingOffers {
                    ProgressView()
                }
                PrimaryButton(
                    title: "Claim offer",
                    systemImage: "crown.fill",
                    isEnabled: limitOffer != nil && purchases.activity == .idle,
                    kind: .premium
                ) {
                    guard let offer = limitOffer?.offer else { return }
                    Task { await purchases.purchase(offer) }
                }
            case .plans:
                if purchases.activity != .idle, purchases.activity != .loadingOffers {
                    ProgressView()
                }
                PrimaryButton(
                    title: actionTitle,
                    systemImage: "crown.fill",
                    isEnabled: selectedOffer != nil && purchases.activity == .idle,
                    kind: .premium
                ) {
                    guard let offer = selectedOffer else { return }
                    Task { await purchases.purchase(offer) }
                }
            }
        }
        .padding(.horizontal, Spacing.screenGutter)
        .padding(.top, Spacing.s)
        .padding(.bottom, Spacing.xs)
        .background(Color.surface)
        .overlay(alignment: .top) { CardDivider() }
    }
}

extension [PremiumOffer] {
    /// The yearly price against twelve months of the monthly plan, in whole percent; nil below 5% or without both.
    var yearlySavingPercent: Int? {
        guard let monthly = first(where: { $0.period == .month })?.price,
              let yearly = first(where: { $0.period == .year })?.price, monthly > 0 else { return nil }
        let saving = 1 - NSDecimalNumber(decimal: yearly).doubleValue / (NSDecimalNumber(decimal: monthly).doubleValue * 12)
        let percent = Int((saving * 100).rounded())
        return percent >= 5 ? percent : nil
    }
}

// MARK: - Key visual

/// The Premium picture (DESIGN_SYSTEM §4.7, Grape only for Premium): the chest of word cards, its lid lifted and the
/// cards peeking out. The Profile's upgrade card shows it closed and the redeemed screen thrown open, so every way into
/// Premium looks like the paywall it opens. Decorative.
private struct PaywallKeyVisual: View {
    enum Size {
        case full, compact
        /// The plan step, which keeps four plans on one screen.
        case small

        var height: CGFloat {
            switch self {
            case .full: 150
            case .compact: 120
            case .small: 72
            }
        }
    }

    var size = Size.full

    var body: some View {
        IllustrationImage(art: .premiumChestPeek)
            .frame(height: size.height)
            .frame(maxWidth: .infinity)
    }
}

/// A benefit Premium (or Free) includes: a flat Grape 500 disc with a white check. A missing one: a white ✕ on Ink 200.
private struct BenefitMark: View {
    let included: Bool

    var body: some View {
        if included {
            Image(systemName: "checkmark")
                .font(.system(size: 12, weight: .heavy))
                .foregroundStyle(Color.white)
                .frame(width: 28, height: 28)
                .background(Color.grape500, in: Circle())
        } else {
            Image(systemName: "xmark")
                .font(.system(size: 10, weight: .heavy))
                .foregroundStyle(Color.white)
                .frame(width: 24, height: 24)
                .background(Color.ink200, in: Circle())
        }
    }
}

// MARK: - Step 1: Free vs Premium

private struct PaywallCompareStep: View {
    let reason: PaywallReason
    @Environment(LearnerStore.self) private var learner
    @Environment(PurchaseStore.self) private var purchases

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                PaywallKeyVisual()
                Text(verbatim: "Syll Premium")
                    .font(Typography.eyebrow)
                    .tracking(Typography.eyebrowTracking)
                    .textCase(.uppercase)
                    .foregroundStyle(Color.grape700)
                VStack(spacing: 0) {
                    Text("Learn without limits with")
                        .foregroundStyle(Color.ink)
                    PremiumWord()
                }
                .font(Typography.display)
                .tracking(Typography.displayTracking)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
                .padding(.top, Spacing.xs)
                if let line = reasonLine {
                    Text(line)
                        .font(Typography.body)
                        .foregroundStyle(Color.bodyInk)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, Spacing.xs)
                }

                table
                    .padding(.top, Spacing.m)

                if let notice = purchases.notice {
                    FieldErrorText(message: notice)
                        .padding(.top, Spacing.s)
                }
            }
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.bottom, Spacing.l)
        }
    }

    /// The limit that opened the paywall; nothing from Settings.
    private var reasonLine: LocalizedStringKey? {
        switch reason {
        case .general: nil
        case .topics(let max): "The free plan includes \(max) topics. Upgrade to learn from every topic you like."
        case .collection: "The free plan keeps the first collection you chose. Upgrade to switch to any collection."
        case .words(let max): "You’ve learned your \(max) free words. Upgrade to keep learning new words."
        case .speaking: "Upgrade to get a pronunciation score and see how you said each syllable."
        }
    }

    private struct Row: Identifiable {
        let id: Int
        let title: LocalizedStringKey
        var detail: Text?
        let free: Bool
        var isReason = false
    }

    /// From what Free has to what it doesn't (✓ before ✕); among the ✕ rows the limit just met leads, in bold with its free amount.
    private var rows: [Row] {
        let limits = learner.freeLimits
        var rows = [
            Row(id: 0, title: "Daily lessons and reviews", free: true),
            Row(id: 1, title: "Unlimited new words", detail: limits.map { Text("Free: \($0.maxNewWords) words") }, free: false,
                isReason: { if case .words = reason { true } else { false } }()),
            // Scope: the free plan keeps one collection and `maxTopics` of its topics.
            Row(id: 2, title: "Every collection and topic", detail: limits.map { Text("Free: 1 collection, \($0.maxTopics) topics") }, free: false,
                isReason: { switch reason { case .topics, .collection: true; default: false } }()),
            Row(id: 3, title: "Pronunciation score", detail: Text("For every syllable"), free: false, isReason: reason == .speaking),
        ]
        if (learner.profile?.features?.adEverySessions ?? 0) > 0 {
            rows.append(Row(id: 4, title: "No ads", free: false))
        }
        return rows.filter(\.free)
            + rows.filter { !$0.free && $0.isReason }
            + rows.filter { !$0.free && !$0.isReason }
    }

    private static let rowHeight: CGFloat = 54
    private static let freeWidth: CGFloat = 78
    private static let premiumWidth: CGFloat = 96
    /// The Grape band around the Premium column's white inside.
    private static let band: CGFloat = 7

    private var table: some View {
        let rows = rows
        return HStack(alignment: .bottom, spacing: 0) {
            // Benefits
            VStack(alignment: .leading, spacing: 0) {
                Text("Benefits")
                    .font(Typography.body.weight(.heavy))
                    .foregroundStyle(Color.ink)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .bottomLeading)
                    .padding(.bottom, Spacing.xs)
                ForEach(rows) { row in
                    VStack(alignment: .leading, spacing: 1) {
                        Text(row.title)
                            .font(Typography.secondary.weight(row.isReason ? .bold : .regular))
                            .foregroundStyle(Color.ink)
                        if row.isReason, let detail = row.detail {
                            detail
                                .font(Typography.caption)
                                .foregroundStyle(Color.mutedInk)
                        }
                    }
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .padding(.trailing, Spacing.xs)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(height: Self.rowHeight)
                    .overlay(alignment: .top) { CardDivider() }
                }
            }

            // Free: an Ink 50 strip, a little shorter than Premium.
            VStack(spacing: 0) {
                Text("Free")
                    .font(Typography.secondary.weight(.bold))
                    .foregroundStyle(Color.mutedInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity, minHeight: 40, alignment: .bottom)
                    .padding(.bottom, Spacing.xs)
                ForEach(rows) { row in
                    BenefitMark(included: row.free)
                        .frame(maxWidth: .infinity)
                        .frame(height: Self.rowHeight)
                        .overlay(alignment: .top) { Rectangle().fill(Color.surface).frame(height: Borders.hairline) }
                }
            }
            .frame(width: Self.freeWidth)
            .background(Color.ink50, in: UnevenRoundedRectangle(topLeadingRadius: Radii.tile + 2, topTrailingRadius: Radii.tile + 2, style: .continuous))

            // Premium: a taller flat Grape 500 block, its title in white on the band, a white inside for the checks.
            VStack(spacing: 0) {
                Text(verbatim: "Premium")
                    .font(Typography.body.weight(.heavy))
                    .foregroundStyle(Color.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity, minHeight: 54, alignment: .bottom)
                    .padding(.bottom, Spacing.xs)
                VStack(spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.element.id) { index, _ in
                        BenefitMark(included: true)
                            .frame(maxWidth: .infinity)
                            .frame(height: Self.rowHeight)
                            .overlay(alignment: .top) { if index > 0 { CardDivider() } }
                    }
                }
                .background(Color.surface, in: RoundedRectangle(cornerRadius: Radii.card - Self.band, style: .continuous))
                .padding([.horizontal, .bottom], Self.band)
            }
            .frame(width: Self.premiumWidth)
            .background(Color.grape500, in: RoundedRectangle(cornerRadius: Radii.card, style: .continuous))
            .padding(.bottom, -Self.band)
        }
        .padding(.bottom, Self.band)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Premium includes every benefit in the list. The free plan includes daily lessons and reviews."))
    }
}

// MARK: - Step 2: plans

/// The plan rows while the App Store answers.
private struct PlanCardsSkeleton: View {
    var body: some View {
        VStack(spacing: Spacing.s) {
            ForEach(0..<3, id: \.self) { _ in
                HStack(spacing: Spacing.s) {
                    SkeletonBlock(width: 28, height: 28, radius: 14)
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        SkeletonLine(font: Typography.wordClass, width: 96)
                        SkeletonLine(font: Typography.caption, width: 128)
                    }
                    Spacer(minLength: Spacing.s)
                    SkeletonLine(font: Typography.stat, width: 88)
                }
                .padding(.horizontal, Spacing.m)
                .padding(.vertical, Spacing.s)
                .skeletonSweep()
                .cardSurface()
            }
        }
        .skeletonAccessibility()
    }
}

/// What the plan step lists (6.2): the server's products in its order, with the limit offer's yearly plan in the yearly
/// slot while it lasts (one plan never shows two prices), and the lifetime purchase apart, below "Or pay once".
struct PaywallPlanList: Equatable {
    var subscriptions: [PremiumOffer] = []
    var lifetime: PremiumOffer?

    init(offers: [PremiumOffer], order: [String], limitOfferID: String?) {
        let byID = Dictionary(offers.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var listed = order.compactMap { byID[$0] }
        if let id = limitOfferID, let welcome = byID[id], welcome.introPrice != nil {
            if let yearly = listed.firstIndex(where: { $0.period == .year }) {
                listed[yearly] = welcome
            } else {
                listed.insert(welcome, at: 0)
            }
        }
        lifetime = listed.first { $0.period == .lifetime }
        subscriptions = listed.filter { $0.period != .lifetime }
    }
}

extension PremiumOffer {
    /// The first-year discount against the plan's own price, in whole percent.
    var introSavingPercent: Int? {
        guard let intro = introPrice, price > 0 else { return nil }
        let percent = Int(((1 - NSDecimalNumber(decimal: intro.price).doubleValue / NSDecimalNumber(decimal: price).doubleValue) * 100).rounded())
        return percent > 0 ? percent : nil
    }
}

private struct PaywallPlansStep: View {
    @Binding var selectedID: String?
    let onRedeem: () -> Void
    @Environment(PurchaseStore.self) private var purchases
    @Environment(LearnerStore.self) private var learner
    @Environment(\.motion) private var motion

    var body: some View {
        let plans = PaywallPlanList(offers: purchases.offers, order: learner.paywallProductIDs, limitOfferID: learner.openLimitOffer()?.productId)
        ScrollView {
            VStack(spacing: 0) {
                PaywallKeyVisual(size: .small)
                Text("Choose your \(Text(verbatim: "Premium").foregroundStyle(PremiumGradient.accent)) plan")
                    .font(Typography.display)
                    .tracking(Typography.displayTracking)
                    .foregroundStyle(Color.ink)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, Spacing.xxs)
                Text("Learn without limits. Cancel anytime.")
                    .font(Typography.body)
                    .foregroundStyle(Color.bodyInk)
                    .multilineTextAlignment(.center)
                    .padding(.top, Spacing.xs)

                if plans.subscriptions.isEmpty, plans.lifetime == nil {
                    if purchases.activity == .loadingOffers {
                        PlanCardsSkeleton()
                            .padding(.top, Spacing.m)
                    }
                } else {
                    VStack(spacing: Spacing.s) {
                        ForEach(plans.subscriptions) { offer in
                            planRow(offer)
                        }
                        if let lifetime = plans.lifetime {
                            payOnceDivider
                            planRow(lifetime)
                        }
                    }
                    .padding(.top, Spacing.m)
                }

                if let notice = purchases.notice {
                    FieldErrorText(message: notice)
                        .padding(.top, Spacing.s)
                }

                legal(hasLifetime: plans.lifetime != nil)
                    .padding(.top, Spacing.m)
            }
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.bottom, Spacing.l)
        }
    }

    private var selectedOffer: PremiumOffer? {
        purchases.offers.first { $0.id == selectedID } ?? purchases.offers.first
    }

    private var payOnceDivider: some View {
        HStack(spacing: Spacing.s) {
            CardDivider()
            Text("Or pay once")
                .font(Typography.caption.weight(.semibold))
                .foregroundStyle(Color.mutedInk)
                .fixedSize()
            CardDivider()
        }
        .padding(.top, Spacing.xxs)
    }

    /// One plan per row so four fit without scrolling: the tick leading, name and one detail line, the price per month
    /// trailing. Chosen: Grape 50 with a 2 pt Grape 500 border and a Grape check; the others white, Ink 200, an empty ring.
    /// Only the yearly row carries a Coral saving pill over its top edge (the offer's row: its first-year discount).
    private func planRow(_ offer: PremiumOffer) -> some View {
        let isOn = offer.id == selectedOffer?.id
        let shape = RoundedRectangle(cornerRadius: Radii.card, style: .continuous)
        let saving: Int? = switch offer.period {
        case .year where offer.introPrice != nil: offer.introSavingPercent
        case .year: purchases.offers.filter { learner.paywallProductIDs.contains($0.id) }.yearlySavingPercent
        default: nil
        }
        return Button {
            motion.perform(MotionTokens.snap) { selectedID = offer.id }
        } label: {
            HStack(spacing: Spacing.s) {
                if isOn {
                    BenefitMark(included: true)
                } else {
                    Circle()
                        .strokeBorder(Color.ink300, lineWidth: Borders.card)
                        .frame(width: 28, height: 28)
                }
                VStack(alignment: .leading, spacing: 2) {
                    name(offer)
                        .font(Typography.wordClass.weight(.bold))
                        .foregroundStyle(Color.ink)
                    detail(offer)
                        .font(Typography.caption.monospacedDigit())
                        .foregroundStyle(Color.mutedInk)
                        .fixedSize(horizontal: false, vertical: true)
                    if let trial = offer.freeTrial {
                        Text("\(trial) free, then \(offer.displayPrice)")
                            .font(Typography.micro.weight(.bold))
                            .foregroundStyle(Color.grape800)
                            .padding(.horizontal, Spacing.xs)
                            .padding(.vertical, Spacing.xxs)
                            .background(Color.grape100, in: Capsule())
                            .padding(.top, Spacing.xxs)
                    }
                }
                Spacer(minLength: Spacing.xs)
                VStack(alignment: .trailing, spacing: 0) {
                    Text(verbatim: offer.introPrice?.monthlyDisplayPrice ?? offer.monthlyDisplayPrice ?? offer.displayPrice)
                        .font(.system(size: 22, weight: .heavy).monospacedDigit())
                        .tracking(-0.5)
                        .foregroundStyle(Color.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Group {
                        switch offer.period {
                        case .lifetime: Text("one time")
                        case .other: EmptyView()
                        default: Text("/ month")
                        }
                    }
                    .font(Typography.caption.weight(.semibold))
                    .foregroundStyle(Color.mutedInk)
                }
            }
            .padding(.horizontal, Spacing.m)
            .padding(.vertical, Spacing.s)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isOn ? Color.grape50 : Color.surface, in: shape)
            .overlay(shape.strokeBorder(isOn ? Color.grape500 : Color.stroke, lineWidth: Borders.card))
            .overlay(alignment: .topTrailing) {
                if let saving {
                    Text("Save \(saving)%")
                        .font(Typography.micro.weight(.bold))
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, Spacing.s)
                        .frame(height: 28)
                        .background(Color.coral500, in: Capsule())
                        .offset(x: -Spacing.m, y: -14)
                }
            }
            .padding(.top, saving == nil ? 0 : Spacing.xs)
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
    }

    private func name(_ offer: PremiumOffer) -> Text {
        switch offer.period {
        case .year: Text("Yearly")
        case .sixMonths: Text("6 months")
        case .month: Text("Monthly")
        case .lifetime: Text("Lifetime")
        case .other: Text(verbatim: offer.displayName)
        }
    }

    private func detail(_ offer: PremiumOffer) -> Text {
        if let intro = offer.introPrice {
            return Text("\(intro.displayPrice) first year, then \(offer.displayPrice) / year")
        }
        return switch offer.period {
        case .year: Text("\(offer.displayPrice) / year")
        case .sixMonths: Text("\(offer.displayPrice) / 6 months")
        case .month: Text("Billed monthly")
        case .lifetime: Text("No renewal")
        case .other: Text(verbatim: "")
        }
    }

    private func legal(hasLifetime: Bool) -> some View {
        VStack(spacing: Spacing.s) {
            Group {
                if hasLifetime {
                    Text("Subscriptions renew automatically unless cancelled at least 24 hours before the end of the period, in your App Store account settings. Lifetime is a one-time purchase.")
                } else {
                    Text("Subscriptions renew automatically unless cancelled at least 24 hours before the end of the period. Manage or cancel them in your App Store account settings.")
                }
            }
            .font(Typography.caption)
            .foregroundStyle(Color.mutedInk)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            PaywallLinks(onRedeem: onRedeem)
        }
        .frame(maxWidth: .infinity)
    }
}

/// Restore, redeem (while the server allows it), Terms and Privacy, as App Review asks next to a subscription.
private struct PaywallLinks: View {
    var onRedeem: (() -> Void)?
    @Environment(PurchaseStore.self) private var purchases
    @Environment(LearnerStore.self) private var learner

    var body: some View {
        HStack(spacing: Spacing.m) {
            Button("Restore purchases") { Task { await purchases.restore() } }
                .disabled(purchases.activity != .idle)
            if learner.canRedeem, let onRedeem {
                Button("Have a code?", action: onRedeem)
            }
            Link("Terms of Use", destination: PremiumLinks.terms)
            if let privacy = PremiumLinks.privacy {
                Link("Privacy Policy", destination: privacy)
            }
        }
        .font(Typography.caption.weight(.semibold))
        .foregroundStyle(Color.link)
        .buttonStyle(.plain)
    }
}

// MARK: - The limit offer (6.2b)

/// Shown once the free words run out, while the server's deadline lasts: one plan, the first year at its introductory
/// price against the plan's own price, the deadline as a real time (never a ticking countdown), and the way to every plan.
private struct PaywallOfferStep: View {
    /// Nil while the App Store answers.
    let offer: PremiumOffer?
    let expiresAt: Date?
    let onOtherPlans: () -> Void
    @Environment(LearnerStore.self) private var learner
    @Environment(PurchaseStore.self) private var purchases

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                PaywallKeyVisual(size: .compact)
                Text("An offer for you")
                    .font(Typography.eyebrow)
                    .tracking(Typography.eyebrowTracking)
                    .textCase(.uppercase)
                    .foregroundStyle(Color.grape700)
                Group {
                    if let saving = offer?.introSavingPercent {
                        Text("Your first year of \(Text(verbatim: "Premium").foregroundStyle(PremiumGradient.accent)), \(saving)% off")
                    } else {
                        Text("Your first year of \(Text(verbatim: "Premium").foregroundStyle(PremiumGradient.accent)) for less")
                    }
                }
                .font(Typography.display)
                .tracking(Typography.displayTracking)
                .foregroundStyle(Color.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .padding(.top, Spacing.xs)
                if let max = learner.freeLimits?.maxNewWords {
                    Text("You’ve learned your \(max) free words. Keep learning without limits.")
                        .font(Typography.body)
                        .foregroundStyle(Color.bodyInk)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, Spacing.xs)
                }

                if let offer, let intro = offer.introPrice {
                    card(offer, intro: intro)
                        .padding(.top, Spacing.l)
                } else {
                    PlanCardsSkeleton()
                        .padding(.top, Spacing.l)
                }

                if let expiresAt {
                    Label {
                        Text("Offer ends \(Self.deadline(expiresAt))")
                    } icon: {
                        Image(systemName: "clock")
                    }
                    .font(Typography.secondary.weight(.semibold))
                    .foregroundStyle(Color.bodyInk)
                    .padding(.top, Spacing.m)
                }

                if let notice = purchases.notice {
                    FieldErrorText(message: notice)
                        .padding(.top, Spacing.s)
                }

                Button("See other plans", action: onOtherPlans)
                    .font(Typography.body.weight(.semibold))
                    .foregroundStyle(Color.link)
                    .buttonStyle(.plain)
                    .frame(minHeight: Spacing.minTouchTarget)
                    .padding(.top, Spacing.xs)

                if let offer {
                    Text("Renews at \(offer.displayPrice) a year unless cancelled at least 24 hours before the end of the period, in your App Store account settings.")
                        .font(Typography.caption)
                        .foregroundStyle(Color.mutedInk)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, Spacing.xs)
                }
                PaywallLinks()
                    .padding(.top, Spacing.s)
            }
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.bottom, Spacing.l)
        }
    }

    /// The one plan, chosen: Grape 50, 2 pt Grape 500. The struck price is what the learner pays without the offer.
    private func card(_ offer: PremiumOffer, intro: PremiumOffer.IntroPrice) -> some View {
        let shape = RoundedRectangle(cornerRadius: Radii.card, style: .continuous)
        return VStack(alignment: .leading, spacing: Spacing.xxs) {
            Text("Yearly · first year")
                .font(Typography.wordClass.weight(.bold))
            HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
                Text(verbatim: intro.displayPrice)
                    .font(.system(size: 30, weight: .heavy).monospacedDigit())
                    .tracking(-1)
                Text(verbatim: offer.displayPrice)
                    .font(Typography.body.monospacedDigit())
                    .strikethrough()
                    .foregroundStyle(Color.ink400)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            Text("Just \(intro.monthlyDisplayPrice) / month")
                .font(Typography.secondary.monospacedDigit())
                .foregroundStyle(Color.bodyInk)
            CardDivider()
                .padding(.top, Spacing.xs)
            Text("From the second year: \(offer.displayPrice) / year. Cancel anytime.")
                .font(Typography.caption.monospacedDigit())
                .foregroundStyle(Color.mutedInk)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Spacing.xxs)
        }
        .foregroundStyle(Color.ink)
        .padding(Spacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.grape50, in: shape)
        .overlay(shape.strokeBorder(Color.grape500, lineWidth: Borders.card))
        .overlay(alignment: .topTrailing) {
            if let saving = offer.introSavingPercent {
                Text("Save \(saving)%")
                    .font(Typography.micro.weight(.bold))
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, Spacing.s)
                    .frame(height: 28)
                    .background(Color.coral500, in: Capsule())
                    .offset(x: -Spacing.m, y: -14)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// "21:30, Thursday 10 Dec" in the learner's language.
    static func deadline(_ date: Date) -> String {
        date.formatted(.dateTime.hour().minute().weekday(.wide).day().month(.abbreviated).locale(AppLanguage.active.locale))
    }
}

extension PaywallReason: Identifiable {
    var id: String {
        switch self {
        case .general: "general"
        case .topics: "topics"
        case .collection: "collection"
        case .words: "words"
        case .speaking: "speaking"
        }
    }
}
