import SwiftUI

/// Onboarding's account step after Ready (design/ui-design-mockup/ui-mockup.html, 0b.8): the plan is shown, an account keeps it.
/// Once signed in (here, after confirming an email, or on a relaunch) the plan is sent and the first lesson starts.
struct OnboardingAccountScreen: View {
    @Environment(AuthStore.self) private var auth

    var body: some View {
        if auth.phase == .signedIn {
            SavingPlanScreen()
        } else {
            CreateAccountScreen()
        }
    }
}

private struct CreateAccountScreen: View {
    private enum Page: Hashable {
        case signUp, logIn
    }

    @Environment(OnboardingStore.self) private var store
    @Environment(AuthStore.self) private var auth
    @State private var path: [Page] = []
    @State private var email = ""

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    BackButton(label: "Back") { store.back() }
                        .padding(.leading, -(Spacing.minTouchTarget - Spacing.iconButton) / 2)

                    // The plan just made, kept (0b.8). A small Scene, so the sign-up buttons stay in the top half.
                    IllustrationScene(art: .planner, height: 160)
                        .padding(.top, Spacing.xs)

                    OnboardingTitle(
                        title: "Save your study plan",
                        subtitle: "Create a free account to keep your plan and progress on any device."
                    )

                    PrimaryButton(title: "Sign up with email") {
                        auth.clearError()
                        path.append(.signUp)
                    }
                    .padding(.top, Spacing.xl)

                    SocialSignInButtons()
                        .padding(.top, Spacing.l)

                    LegalConsentNote()
                        .padding(.top, Spacing.m)

                    // Errors from a pushed page stay on that page.
                    if path.isEmpty, let error = auth.errorMessage {
                        FieldErrorText(message: error)
                            .padding(.top, Spacing.s)
                    }
                }
                .padding(.horizontal, Spacing.screenGutter)
                .padding(.bottom, Spacing.l)
            }
            .background(Color.canvas)
            .safeAreaInset(edge: .bottom) {
                AuthFooterLink(prompt: "Already have an account?", link: "Log in") {
                    auth.clearError()
                    path = [.logIn]
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Page.self) { page in
                switch page {
                case .signUp:
                    SignUpView(email: $email, onLogIn: { path = [.logIn] })
                        .iconOnlyBackButton()
                case .logIn:
                    LogInPage(isPushed: true)
                        .iconOnlyBackButton()
                }
            }
        }
        .tint(Color.ink)
    }
}

/// Sends the plan as soon as it appears, then starts the first lesson Ready offered.
/// A failure offers a retry, or logging out of an unintended account.
private struct SavingPlanScreen: View {
    @Environment(OnboardingStore.self) private var store
    @Environment(AuthStore.self) private var auth
    @Environment(PracticeSessionStore.self) private var practice

    var body: some View {
        Group {
            if let message = store.errorMessage, !store.isSaving {
                StatusScreen(title: "Couldn’t save your plan", message: Text(verbatim: message), art: .crashedPlane) {
                    PrimaryButton(title: "Try again") {
                        Task { await saveAndStart() }
                    }
                    SecondaryButton(title: "Log out") {
                        Task { await auth.signOut() }
                    }
                }
            } else {
                StatusScreen(title: "Saving your plan", isBusy: true)
            }
        }
        .task { await saveAndStart() }
    }

    /// Finishing and starting in one main-actor turn, as on Ready, so Home never shows in between.
    private func saveAndStart() async {
        guard await store.submitPlan() else { return }
        store.finish()
        await practice.start(.daily)
    }
}
