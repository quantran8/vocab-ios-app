import SwiftUI

/// Log in with email, Apple or Google (design/ui-design-mockup/ui-mockup.html, 0.1–0.2), opened from onboarding's
/// Welcome ("Already have an account? Log in"), which `onBack` returns to.
struct AuthView: View {
    var onBack: (() -> Void)?

    var body: some View {
        NavigationStack {
            LogInPage(onBack: onBack)
        }
        .tint(Color.ink)
    }
}

/// Choosing how to log in (0.1): Welcome's sky with Syllie, then the ways in. There is no title: the email button says what
/// the screen is. The email form (`LogInEmailPage`) and creating an account (`SignUpView`) are pushed pages with the system
/// back button. `isPushed` when the onboarding account step pushes it.
struct LogInPage: View {
    var onBack: (() -> Void)?
    var isPushed = false

    @Environment(AuthStore.self) private var auth
    @State private var isEnteringEmail = false
    @State private var isSigningUp = false
    @State private var email = ""

    var body: some View {
        let insets = WindowInsets.current
        GeometryReader { proxy in
            VStack(spacing: 0) {
                // The sky takes what the buttons leave; at large text sizes the page scrolls instead.
                ViewThatFits(in: .vertical) {
                    page(screenHeight: proxy.size.height, topInset: insets.top)
                    ScrollView { page(screenHeight: proxy.size.height, topInset: insets.top) }
                }
                AuthFooterLink(prompt: "New here?", link: "Create account") {
                    auth.clearError()
                    isSigningUp = true
                }
                .padding(.bottom, insets.bottom)
            }
        }
        .background(Color.canvas)
        // Laid out on the whole screen with the window's insets: the stack's safe area changes for a few frames as the
        // screen opens (room for the hidden navigation bar), and the page would jump with it.
        .ignoresSafeArea()
        .toolbar(isPushed ? .visible : .hidden, for: .navigationBar)
        .toolbarBackground(.hidden, for: .navigationBar)
        .navigationDestination(isPresented: $isEnteringEmail) {
            LogInEmailPage(email: $email)
                .iconOnlyBackButton()
        }
        .navigationDestination(isPresented: $isSigningUp) {
            SignUpView(email: $email)
                .iconOnlyBackButton()
        }
    }

    private func page(screenHeight: CGFloat, topInset: CGFloat) -> some View {
        VStack(spacing: 0) {
            LogInSky(syllieHeight: min((screenHeight * 0.235).rounded(), LogInSky.maxSyllieHeight), topInset: topInset)
                .overlay(alignment: .topLeading) {
                    if let onBack {
                        BackButton(label: "Back", action: onBack)
                            .padding(.leading, Spacing.screenGutter - (Spacing.minTouchTarget - Spacing.iconButton) / 2)
                            .padding(.top, topInset)
                    }
                }

            ways
                .padding(.horizontal, Spacing.screenGutter)
                .padding(.vertical, Spacing.xs)
        }
    }

    private var ways: some View {
        VStack(spacing: 0) {
            if let notice = auth.accountDeletedNotice {
                Text(verbatim: notice)
                    .font(Typography.secondary)
                    .foregroundStyle(Color.ink)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, Spacing.m)
            }

            PrimaryButton(title: "Log in with email") {
                auth.clearError()
                isEnteringEmail = true
            }
            .disabled(auth.isSubmitting)

            // Errors from a pushed page stay on that page.
            SocialSignInButtons(error: isEnteringEmail || isSigningUp ? nil : auth.errorMessage)
                .padding(.top, Spacing.l)

            LegalConsentNote()
                .padding(.top, Spacing.m)
        }
    }
}

/// The top of the log-in screen: Welcome's sky, its clouds running into the canvas below, and Syllie hovering in it.
/// VoiceOver reads it as the screen's heading, which isn't written anywhere.
private struct LogInSky: View {
    /// The `Syllie` artboard is 520 × 430 and his body takes about 79% of its width: 188 pt here.
    static let maxSyllieHeight: CGFloat = 197

    let syllieHeight: CGFloat
    /// The status bar's height: the sky runs under it, Syllie stays below.
    let topInset: CGFloat

    @Environment(\.motion) private var motion
    @State private var isUp = false

    var body: some View {
        SyllieView(mood: .idle)
            .frame(width: (syllieHeight * 520 / 430).rounded(), height: syllieHeight)
            .animation(motion.travel(MotionTokens.logInHover)) { content in
                content.offset(y: motion.reduceMotion ? 0 : (isUp ? -5 : 5))
            }
            .padding(.vertical, Spacing.xl)
            .padding(.top, topInset)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                ZStack(alignment: .bottom) {
                    LinearGradient.sky
                    SkyClouds()
                        .frame(height: 130)
                }
            }
            .onAppear { isUp = true }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Log in"))
            .accessibilityAddTraits(.isHeader)
    }
}

/// Soft white clouds along the bottom edge, like the bank in the `Welcome` artboard.
private struct SkyClouds: View {
    /// Centre and radii on a 390 × 130 strip.
    private static let far: [(x: CGFloat, y: CGFloat, rx: CGFloat, ry: CGFloat)] = [(60, 78, 76, 34), (196, 88, 86, 28), (330, 72, 84, 38)]
    private static let near: [(x: CGFloat, y: CGFloat, rx: CGFloat, ry: CGFloat)] = [(10, 112, 82, 34), (128, 118, 84, 28), (256, 116, 88, 30), (382, 108, 80, 38)]

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 390, y: size.height / 130)
            context.addFilter(.blur(radius: 7))
            for cloud in Self.far { context.fill(Self.path(cloud), with: .color(Color.canvas.opacity(0.55))) }
            for cloud in Self.near { context.fill(Self.path(cloud), with: .color(Color.canvas)) }
            context.fill(Path(CGRect(x: -30, y: 116, width: 450, height: 40)), with: .color(Color.canvas))
        }
    }

    private static func path(_ cloud: (x: CGFloat, y: CGFloat, rx: CGFloat, ry: CGFloat)) -> Path {
        Path(ellipseIn: CGRect(x: cloud.x - cloud.rx, y: cloud.y - cloud.ry, width: cloud.rx * 2, height: cloud.ry * 2))
    }
}

/// The log-in form (0.1a, with an error 0.2). Resetting a password (`ResetPasswordView`) is pushed from here.
struct LogInEmailPage: View {
    private enum Field {
        case email, password
    }

    @Environment(AuthStore.self) private var auth
    @Binding var email: String
    @State private var isResetting = false
    @State private var password = ""
    @FocusState private var focus: Field?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ScreenTitle("Log in")
                    .padding(.top, Spacing.xs)

                VStack(spacing: Spacing.m) {
                    AuthEmailField(email: $email, focus: $focus, field: .email, isError: logInError != nil) {
                        focus = .password
                    }
                    LabeledField("Password", isFocused: focus == .password, isError: logInError != nil) {
                        PasswordInput(
                            placeholder: "At least 8 characters",
                            text: $password,
                            contentType: .password,
                            focus: $focus,
                            field: .password,
                            onSubmit: submit
                        )
                    }
                }
                .padding(.top, Spacing.xl)

                if let logInError {
                    FieldErrorText(message: logInError)
                        .padding(.top, Spacing.s)
                }

                TextLink(title: "Forgot password?", action: openReset)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    // Keeps the 44 pt touch target without pushing the button down.
                    .padding(.vertical, -Spacing.xs)
                    .padding(.top, Spacing.s)

                PrimaryButton(title: "Log in", isEnabled: canSubmit, action: submit)
                    .padding(.top, Spacing.l)

                if auth.isSubmitting && !isResetting {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .padding(.top, Spacing.s)
                }
            }
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.bottom, Spacing.l)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.canvas)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .onDisappear { auth.clearError() }
        .onChange(of: email) { if logInError != nil { auth.clearError() } }
        .onChange(of: password) { if logInError != nil { auth.clearError() } }
        .navigationDestination(isPresented: $isResetting) {
            ResetPasswordView(email: $email)
                .iconOnlyBackButton()
        }
    }

    /// Errors from the reset page stay on that page.
    private var logInError: String? {
        isResetting ? nil : auth.errorMessage
    }

    private var trimmedEmail: String {
        email.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSubmit: Bool {
        !auth.isSubmitting && !trimmedEmail.isEmpty && PasswordPolicy.length.contains(password.count)
    }

    private func openReset() {
        auth.clearError()
        focus = nil
        // The reset's new password must not reuse what was typed to log in.
        password = ""
        isResetting = true
    }

    private func submit() {
        guard canSubmit else { return }
        focus = nil
        let email = trimmedEmail
        Task { await auth.logIn(email: email, password: password) }
    }
}

/// Reset a forgotten password in two steps (0.5 enter the email, 0.6 enter the code and a new password).
/// The store knows whether the code went out.
struct ResetPasswordView: View {
    private enum Field {
        case email, code, password
    }

    @Environment(AuthStore.self) private var auth
    @Binding var email: String
    @State private var code = ""
    @State private var password = ""
    @FocusState private var focus: Field?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ScreenTitle("Reset your password")
                    .padding(.top, Spacing.xs)

                if let sentTo = auth.passwordResetEmail {
                    codeStep(sentTo)
                } else {
                    emailStep
                }

                if let error = auth.errorMessage {
                    FieldErrorText(message: error)
                        .padding(.top, Spacing.s)
                }

                PrimaryButton(title: auth.passwordResetEmail == nil ? "Send code" : "Set new password",
                              isEnabled: canSubmit, action: submit)
                    .padding(.top, Spacing.l)

                if auth.isSubmitting {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .padding(.top, Spacing.s)
                }
            }
            .padding(.horizontal, Spacing.screenGutter)
            .padding(.bottom, Spacing.l)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.canvas)
        .onAppear {
            auth.clearError()
            focus = auth.passwordResetEmail == nil ? .email : .code
        }
        .onDisappear {
            auth.cancelPasswordReset()
            auth.clearError()
        }
    }

    @ViewBuilder
    private var emailStep: some View {
        AuthMessage(text: Text("Enter the email you signed up with. We’ll send you a code to set a new password."))
            .padding(.top, Spacing.s)
        AuthEmailField(email: $email, focus: $focus, field: .email, isError: auth.errorMessage != nil,
                       submitLabel: .send, onSubmit: submit)
            .padding(.top, Spacing.l)
    }

    @ViewBuilder
    private func codeStep(_ sentTo: String) -> some View {
        AuthMessage(text: Text("We sent a code to \(AuthMessage.address(sentTo)). Enter it and choose a new password."))
            .padding(.top, Spacing.s)
        VStack(alignment: .leading, spacing: Spacing.m) {
            VStack(alignment: .trailing, spacing: 0) {
                LabeledField("Code", isFocused: focus == .code) {
                    TextField("6-digit code", text: $code)
                        .font(.system(.title3, design: .monospaced, weight: .semibold))
                        .tracking(6)
                        .keyboardType(.numberPad)
                        .textContentType(.oneTimeCode)
                        .focused($focus, equals: .code)
                }
                TextLink(title: "Send a new code") {
                    Task { await auth.requestPasswordReset(email: sentTo) }
                }
                .disabled(auth.isSubmitting)
                .padding(.vertical, -Spacing.xxs)
            }
            VStack(alignment: .leading, spacing: Spacing.s) {
                LabeledField("New password", isFocused: focus == .password) {
                    PasswordInput(
                        placeholder: "Create a password",
                        text: $password,
                        contentType: .newPassword,
                        focus: $focus,
                        field: .password,
                        onSubmit: submit
                    )
                }
                PasswordRuleList(password: password)
            }
        }
        .padding(.top, Spacing.l)
    }

    private var trimmedEmail: String {
        email.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSubmit: Bool {
        guard !auth.isSubmitting else { return false }
        if auth.passwordResetEmail == nil { return !trimmedEmail.isEmpty }
        return !code.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && PasswordPolicy.accepts(password)
    }

    private func submit() {
        guard canSubmit else { return }
        focus = nil
        Task {
            if auth.passwordResetEmail == nil {
                await auth.requestPasswordReset(email: trimmedEmail)
                if auth.passwordResetEmail != nil { focus = .code }
            } else {
                await auth.resetPassword(code: code.trimmingCharacters(in: .whitespacesAndNewlines), newPassword: password)
            }
        }
    }
}
