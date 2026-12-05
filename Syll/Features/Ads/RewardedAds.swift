import Foundation

enum RewardedAdResult {
    /// Watched to the reward.
    case earned
    /// Closed before the reward.
    case dismissed
    /// None could be loaded or shown. The learner is not held up for it.
    case unavailable
}

/// Rewarded ads, for the Puzzle Challenge's second try. The provider hides the ad SDK, so stores, tests and previews never load it.
@MainActor
protocol RewardedAdProviding: AnyObject {
    /// Loads an ad in the background, if none is waiting.
    func preload() async
    /// Shows one and returns once it is closed.
    func present() async -> RewardedAdResult
}

final class NoRewardedAds: RewardedAdProviding {
    func preload() async {}
    func present() async -> RewardedAdResult { .unavailable }
}

#if canImport(GoogleMobileAds)
import GoogleMobileAds
import UIKit

/// Google AdMob rewarded ads. Consent and the SDK start are `AdMobInterstitials`'s job, which runs first for every free learner.
@MainActor
final class AdMobRewardedAds: NSObject, RewardedAdProviding, FullScreenContentDelegate {
    private let unitID: String
    private var ad: RewardedAd?
    private var isLoading = false
    private var earned = false
    private var dismissal: CheckedContinuation<Void, Never>?

    /// Nil when Info.plist has no `AdMobRewardedUnitID`.
    init?(bundle: Bundle = .main) {
        guard let unitID = bundle.object(forInfoDictionaryKey: "AdMobRewardedUnitID") as? String, !unitID.isEmpty else { return nil }
        self.unitID = unitID
    }

    func preload() async {
        guard ad == nil, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let loaded = try await RewardedAd.load(with: unitID, request: Request())
            loaded.fullScreenContentDelegate = self
            ad = loaded
        } catch {
            ad = nil
        }
    }

    func present() async -> RewardedAdResult {
        if ad == nil { await preload() }
        guard let ad, let root = Self.topViewController() else { return .unavailable }
        self.ad = nil
        earned = false
        await withCheckedContinuation { continuation in
            dismissal = continuation
            ad.present(from: root) { [weak self] in self?.earned = true }
        }
        Task { await preload() }
        return earned ? .earned : .dismissed
    }

    nonisolated func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        Task { @MainActor in self.finishPresenting() }
    }

    nonisolated func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        Task { @MainActor in self.finishPresenting() }
    }

    private func finishPresenting() {
        dismissal?.resume()
        dismissal = nil
    }

    private static func topViewController() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first { $0.activationState == .foregroundActive }
        var top = scene?.keyWindow?.rootViewController
        while let presented = top?.presentedViewController { top = presented }
        return top
    }
}
#endif
