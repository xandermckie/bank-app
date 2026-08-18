/// X Credit Union — login, MFA, enroll, PIN, Face ID, lock.
/// Layout follows the current CU login screenshot: navy hero, white sheet, sign-in + biometrics.
import SwiftUI

struct LoginView: View {
    @Environment(AppState.self) private var app

    @State private var username = ""
    @State private var password = ""
    @State private var remember = true
    @State private var showUsers = false
    @State private var showForgot = false
    @State private var showEnroll = false
    @State private var showInfo = false
    @State private var showPrivacy = false
    @State private var showTerms = false

    var body: some View {
        ScrollView {
        VStack(spacing: 0) {
            ZStack(alignment: .topTrailing) {
                XCUTheme.primaryFill.ignoresSafeArea(edges: .top)
                VStack {
                    XCUWordmark()
                        .padding(.top, 24)
                    Spacer()
                }
                .frame(maxWidth: .infinity)
                Button {
                    showInfo = true
                } label: {
                    Image(systemName: "info.circle")
                        .font(.title3)
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Demo information")
                .padding(.trailing, 8)
            }
            .frame(height: 220)

            VStack(spacing: 16) {
                DemoBanner(compact: true)
                HStack(alignment: .bottom, spacing: 8) {
                    XCUTextField(
                        title: "Username",
                        placeholder: "Username",
                        text: $username,
                        contentType: .username,
                        systemImage: "person"
                    )
                    Button {
                        showUsers = true
                    } label: {
                        Image(systemName: "person.2")
                            .frame(width: 44, height: 44)
                            .background(XCUTheme.primary.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .accessibilityLabel("Switch saved username")
                    .padding(.bottom, 4)
                }

                XCUTextField(
                    title: "Password",
                    placeholder: "Password",
                    text: $password,
                    isSecure: true,
                    contentType: .password,
                    systemImage: "lock"
                )

                Toggle("Remember username on this device", isOn: $remember)
                    .font(.subheadline)

                ErrorText(message: app.errorMessage)

                HStack(spacing: 12) {
                    PrimaryButton(title: "Sign in", isBusy: app.isBusy, enabled: !username.isEmpty && !password.isEmpty) {
                        Task { await app.signIn(username: username, password: password, remember: remember) }
                    }
                    Button {
                        Task {
                            if app.biometricEnabled() {
                                await app.unlockWithBiometrics()
                            } else {
                                app.errorMessage = "Sign in with your password first, then you can enable \(BiometricAuth.biometryTitle())."
                            }
                        }
                    } label: {
                        Image(systemName: "faceid")
                            .font(.title2)
                            .foregroundStyle(XCUTheme.onPrimary)
                            .frame(width: XCUTheme.buttonHeight, height: XCUTheme.buttonHeight)
                            .background(XCUTheme.primaryFill)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .accessibilityLabel("Sign in with \(BiometricAuth.biometryTitle())")
                }

                Button("Forgot username/password?") { showForgot = true }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(XCUTheme.primary)

                HStack(spacing: 4) {
                    Text("Don't have an account?")
                    Button("Enroll") { showEnroll = true }
                        .fontWeight(.semibold)
                }
                .font(.subheadline)
                .foregroundStyle(XCUTheme.primary)

                VStack(spacing: 6) {
                    Text("Demo routing number: 000000000")
                    Text("Prototype — not a real credit union. Not NCUA insured.")
                    Button("Privacy") { showPrivacy = true }
                    Button("Terms") { showTerms = true }
                }
                .font(.caption)
                .foregroundStyle(XCUTheme.muted)
                .multilineTextAlignment(.center)
            }
            .padding(20)
            .background(XCUTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .offset(y: -24)
        }
        .background(XCUTheme.background.ignoresSafeArea())
        .onAppear {
            let last = app.lastUsername()
            if !last.isEmpty { username = last }
        }
        .sheet(isPresented: $showUsers) {
            NavigationStack {
                List(app.rememberedUsernames(), id: \.self) { name in
                    Button(name) {
                        username = name
                        showUsers = false
                    }
                }
                .navigationTitle("Saved usernames")
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { showUsers = false } } }
            }
            .presentationDetents([.medium])
        }
        .sheet(isPresented: $showForgot) { ForgotPasswordView() }
        .sheet(isPresented: $showEnroll) { EnrollView() }
        .sheet(isPresented: $showInfo) {
            NavigationStack {
                Text("Pitch demo login\n\nUsername: arivera\nPassword: Demo-2026\n\nAfter password, a 6-digit SMS code appears on the next screen. Do not use real credentials.")
                    .padding()
                    .navigationTitle("Demo info")
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { showInfo = false } } }
            }
            .presentationDetents([.medium])
        }
        .sheet(isPresented: $showPrivacy) {
            NavigationStack { LegalStubView(title: "Privacy", bodyText: LegalCopy.privacy) }
        }
        .sheet(isPresented: $showTerms) {
            NavigationStack { LegalStubView(title: "Terms", bodyText: LegalCopy.terms) }
        }
        }
    }
}

struct MFAView: View {
    @Environment(AppState.self) private var app
    let challengeId: String
    let demoCode: String
    let masked: String
    @State private var code = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            DemoBanner()
            Text("Enter the 6-digit code we texted to \(masked).")
            Text("Demo SMS code: \(demoCode)")
                .font(.headline.monospacedDigit())
                .padding(12)
                .frame(maxWidth: .infinity)
                .background(XCUTheme.background)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .accessibilityLabel("Demo SMS code \(demoCode.unspacedDigits)")
            LabeledField(title: "One-time code") {
                TextField("000000", text: $code)
                    .keyboardType(.numberPad)
                    .textContentType(.oneTimeCode)
                    .font(.title2.monospacedDigit())
            }
            ErrorText(message: app.errorMessage)
            PrimaryButton(title: "Verify", isBusy: app.isBusy, enabled: code.count == 6) {
                Task { await app.verifyMFA(code: code) }
            }
            SecondaryButton(title: "Back to sign in") {
                app.phase = .login
            }
            Spacer()
        }
        .padding()
        .background(XCUTheme.background.ignoresSafeArea())
        .navigationTitle("Verify it's you")
        .navigationBarBackButtonHidden()
    }
}

struct EnrollView: View {
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var username = ""
    @State private var password = ""
    @State private var eligibility = "fire"
    @State private var attest = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Membership") {
                    TextField("Full name", text: $name)
                    TextField("Username", text: $username)
                        .textInputAutocapitalization(.never)
                    SecureField("Password", text: $password)
                    Picker("Eligibility", selection: $eligibility) {
                        Text("Police").tag("police")
                        Text("Fire").tag("fire")
                        Text("Medical").tag("medical")
                        Text("Family of member").tag("family")
                    }
                    Toggle("I understand this is a demo and not a real membership", isOn: $attest)
                }
                ErrorText(message: app.errorMessage)
                PrimaryButton(title: "Submit enrollment", isBusy: app.isBusy, enabled: attest && !name.isEmpty && !username.isEmpty && password.count >= 8) {
                    Task {
                        await app.enroll(fullName: name, username: username, password: password, eligibility: eligibility)
                        if case .mfa = app.phase { dismiss() }
                    }
                }
                .listRowBackground(Color.clear)
            }
            .navigationTitle("Enroll")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
    }
}

struct ForgotPasswordView: View {
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var username = ""
    @State private var code: String?

    var body: some View {
        NavigationStack {
            Form {
                TextField("Username", text: $username)
                    .textInputAutocapitalization(.never)
                if let code {
                    Text("If this username exists, a reset SMS was sent. Demo code: \(code)")
                }
                PrimaryButton(title: "Send reset code", enabled: !username.isEmpty) {
                    Task {
                        if let response = try? await app.api.forgot(username: username) {
                            code = response.demoCode
                        }
                    }
                }
                .listRowBackground(Color.clear)
            }
            .navigationTitle("Forgot username/password")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
    }
}

struct PINSetupView: View {
    @Environment(AppState.self) private var app
    @State private var pin = ""
    @State private var confirm = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            DemoBanner()
            Text("Create a 6-digit PIN. It is stored as a salted hash on this device, not as the PIN itself.")
            SecureField("PIN", text: $pin)
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
            SecureField("Confirm PIN", text: $confirm)
                .keyboardType(.numberPad)
            ErrorText(message: app.errorMessage)
            PrimaryButton(title: "Save PIN", enabled: PINRules.isValid(pin) && pin == confirm) {
                app.savePIN(pin)
            }
            SecondaryButton(title: "Skip for now") { app.skipPIN() }
            Spacer()
        }
        .padding()
        .background(XCUTheme.background.ignoresSafeArea())
        .navigationTitle("App PIN")
    }
}

struct BiometricSetupView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            DemoBanner()
            Text("Use \(BiometricAuth.biometryTitle()) to unlock the app after the first sign-in.")
            PrimaryButton(title: "Enable \(BiometricAuth.biometryTitle())") {
                Task { await app.enableBiometrics(true) }
            }
            SecondaryButton(title: "Not now") {
                Task { await app.enableBiometrics(false) }
            }
            Spacer()
        }
        .padding()
        .background(XCUTheme.background.ignoresSafeArea())
        .navigationTitle("Quick unlock")
    }
}

struct LockScreenView: View {
    @Environment(AppState.self) private var app
    @State private var pin = ""

    var body: some View {
        VStack(spacing: 20) {
            XCUWordmark(light: false)
            DemoBanner()
            Text("Session locked")
                .font(.title2.weight(.bold))
            if app.biometricEnabled(), BiometricAuth.canEvaluate() {
                PrimaryButton(title: "Unlock with \(BiometricAuth.biometryTitle())") {
                    Task { await app.unlockWithBiometrics() }
                }
            }
            LabeledField(title: "PIN") {
                SecureField("6-digit PIN", text: $pin)
                    .keyboardType(.numberPad)
                    .font(.title3.monospacedDigit())
            }
            PrimaryButton(title: "Unlock with PIN", enabled: PINRules.isValid(pin)) {
                _ = app.unlockWithPIN(pin)
            }
            ErrorText(message: app.errorMessage)
            SecondaryButton(title: "Sign off") {
                Task { await app.signOut() }
            }
        }
        .padding()
        .background(XCUTheme.background.ignoresSafeArea())
        .onAppear {
            if app.biometricEnabled() {
                Task { await app.unlockWithBiometrics() }
            }
        }
    }
}

private extension String {
    var unspacedDigits: String { filter(\.isNumber) }
}
