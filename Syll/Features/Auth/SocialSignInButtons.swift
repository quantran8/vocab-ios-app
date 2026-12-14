import AuthenticationServices
import SwiftUI

/// "or continue with", then Apple and Google side by side, logo only: the line above stands in for their labels. On the
/// log-in screen and the onboarding account step. Either provider creates the account on first use, so sign up offers only
/// email and password.
struct SocialSignInButtons: View {
    private enum Provider {
        case apple, google
    }

    /// Shown right under the buttons.
    var error: String?

    @Environment(AuthStore.self) private var auth
    @Environment(\.authorizationController) private var authorizationController
    @Environment(\.webAuthenticationSession) private var webAuthenticationSession
    /// The provider whose sheet is open or whose token is being checked.
    @State private var busy: Provider?

    var body: some View {
        VStack(spacing: Spacing.m) {
            HStack(spacing: Spacing.s) {
                CardDivider()
                Text("or continue with")
                    .font(Typography.micro)
                    .foregroundStyle(Color.mutedInk)
                    .multilineTextAlignment(.center)
                    .layoutPriority(1)
                CardDivider()
            }
            .accessibilityHidden(true)

            HStack(spacing: Spacing.gridGutter) {
                button(.apple, label: "Continue with Apple", action: signInWithApple) {
                    Image(systemName: "apple.logo")
                        .font(.system(size: 21))
                }
                button(.google, label: "Continue with Google", action: signInWithGoogle) {
                    // Google's own file; its colours and proportions must not change.
                    Image("GoogleLogo")
                }
            }

            if let error {
                FieldErrorText(message: error)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func button(
        _ provider: Provider,
        label: LocalizedStringKey,
        action: @escaping () async -> Void,
        @ViewBuilder logo: () -> some View
    ) -> some View {
        Button {
            guard busy == nil else { return }
            auth.clearError()
            busy = provider
            Task {
                await action()
                busy = nil
            }
        } label: {
            ZStack {
                logo().opacity(busy == provider ? 0 : 1)
                if busy == provider { ProgressView() }
            }
            .frame(maxWidth: .infinity, minHeight: Spacing.socialButtonHeight)
        }
        .buttonStyle(ActionButtonStyle(kind: .outline))
        .disabled(auth.isSubmitting || busy != nil)
        .accessibilityLabel(Text(label))
    }

    private func signInWithApple() async {
        let nonce = SignInNonce()
        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = [.email]
        request.nonce = nonce.hashed
        do {
            guard case .appleID(let credential) = try await authorizationController.performRequest(request),
                  let tokenData = credential.identityToken,
                  let token = String(data: tokenData, encoding: .utf8)
            else {
                auth.providerSignInFailed()
                return
            }
            await auth.logIn(appleIDToken: token, nonce: nonce.raw)
        } catch let error as ASAuthorizationError where error.code == .canceled {
            return
        } catch {
            auth.providerSignInFailed()
        }
    }

    private func signInWithGoogle() async {
        do {
            let result = try await GoogleSignIn.signIn(using: webAuthenticationSession)
            await auth.logIn(googleIDToken: result.idToken, nonce: result.nonce)
        } catch GoogleSignIn.Failure.cancelled {
            return
        } catch GoogleSignIn.Failure.notConfigured {
            auth.providerSignInFailed(String(localized: "Google sign-in isn’t set up yet.", bundle: .appLanguage))
        } catch {
            auth.providerSignInFailed()
        }
    }
}
