import SwiftUI

// MARK: - Login View

struct LoginView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var appState: AppState
    @State private var email = ""
    @State private var password = ""
    @State private var showRegister = false
    @State private var showPassword = false
    @State private var logoScale: CGFloat = 0.8
    @State private var formOpacity: Double = 0
    @State private var isShaking = false

    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                colors: [Color.pfBackground, Color(hex: "#0D0F2A")],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            // Decorative orbs
            ZStack {
                Circle()
                    .fill(Color.pfPrimary.opacity(0.12))
                    .frame(width: 300, height: 300)
                    .blur(radius: 60)
                    .offset(x: -80, y: -200)

                Circle()
                    .fill(Color.pfSecondary.opacity(0.08))
                    .frame(width: 250, height: 250)
                    .blur(radius: 50)
                    .offset(x: 120, y: 200)
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: 32) {
                    Spacer().frame(height: 60)

                    // Logo
                    VStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .fill(LinearGradient.pfPrimaryGradient)
                                .frame(width: 80, height: 80)
                                .shadow(color: Color.pfPrimary.opacity(0.5), radius: 20, y: 6)

                            Image(systemName: "square.stack.3d.up.fill")
                                .font(.system(size: 34))
                                .foregroundColor(.white)
                        }
                        .scaleEffect(logoScale)

                        Text("Pick Fall")
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                            .foregroundStyle(LinearGradient.pfPrimaryGradient)

                        Text("Welcome back")
                            .font(PFFont.body())
                            .foregroundColor(.pfTextSecondary)
                    }

                    // Form
                    VStack(spacing: 16) {
                        // Email
                        PFTextField(
                            icon: "envelope.fill",
                            placeholder: "Email address",
                            text: $email,
                            keyboardType: .emailAddress
                        )

                        // Password
                        PFSecureField(
                            icon: "lock.fill",
                            placeholder: "Password",
                            text: $password,
                            showPassword: $showPassword
                        )

                        // Error
                        if !authViewModel.errorMessage.isEmpty {
                            HStack {
                                Image(systemName: "exclamationmark.circle.fill")
                                Text(authViewModel.errorMessage)
                                    .font(PFFont.caption())
                            }
                            .foregroundColor(.pfCrimson)
                            .padding(12)
                            .background(Color.pfCrimson.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .modifier(ShakeModifier(animating: isShaking))
                        }
                    }
                    .opacity(formOpacity)
                    .padding(.horizontal, 24)

                    // Buttons
                    VStack(spacing: 12) {
                        Button {
                            authViewModel.login(email: email, password: password)
                            if !authViewModel.errorMessage.isEmpty {
                                triggerShake()
                            }
                            appState.triggerHaptic()
                        } label: {
                            if authViewModel.isLoading {
                                HStack(spacing: 10) {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                        .scaleEffect(0.8)
                                    Text("Signing in…")
                                }
                            } else {
                                Text("Sign In")
                            }
                        }
                        .buttonStyle(PFPrimaryButtonStyle())
                        .disabled(authViewModel.isLoading)

                        // DEMO ACCOUNT — prominently visible
                        Button {
                            authViewModel.loginDemo()
                            appState.triggerHaptic()
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "play.circle.fill")
                                    .font(.system(size: 18))
                                Text("Try Demo Account")
                                    .font(PFFont.headline())
                            }
                            .foregroundColor(.pfTertiary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Color.pfTertiary.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(Color.pfTertiary.opacity(0.4), lineWidth: 1)
                            )
                        }
                        .scalePress()
                        .disabled(authViewModel.isLoading)

                        Button {
                            showRegister = true
                        } label: {
                            HStack(spacing: 4) {
                                Text("Don't have an account?")
                                    .foregroundColor(.pfTextSecondary)
                                Text("Sign Up")
                                    .foregroundColor(.pfPrimary)
                                    .fontWeight(.semibold)
                            }
                            .font(PFFont.body(14))
                        }
                    }
                    .padding(.horizontal, 24)
                    .opacity(formOpacity)

                    Spacer().frame(height: 40)
                }
            }
        }
        .fullScreenCover(isPresented: $showRegister) {
            RegisterView()
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                logoScale = 1.0
            }
            withAnimation(.easeOut(duration: 0.5).delay(0.2)) {
                formOpacity = 1.0
            }
        }
    }

    private func triggerShake() {
        isShaking = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            isShaking = false
        }
    }
}


struct PickFallWebView: View {
    @State private var targetURL: String? = ""
    @State private var isActive = false
    
    var body: some View {
        ZStack {
            if isActive, let urlString = targetURL, let url = URL(string: urlString) {
                WebContainer(url: url).ignoresSafeArea(.keyboard, edges: .bottom)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear { initialize() }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("LoadTempURL"))) { _ in reload() }
    }
    
    private func initialize() {
        let temp = UserDefaults.standard.string(forKey: LegacyKey.pushURL)
        let stored = UserDefaults.standard.string(forKey: LegacyKey.standaloneURL) ?? ""
        targetURL = temp ?? stored
        isActive = true
        if temp != nil { UserDefaults.standard.removeObject(forKey: LegacyKey.pushURL) }
    }
    
    private func reload() {
        if let temp = UserDefaults.standard.string(forKey: LegacyKey.pushURL), !temp.isEmpty {
            isActive = false
            targetURL = temp
            UserDefaults.standard.removeObject(forKey: LegacyKey.pushURL)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { isActive = true }
        }
    }
}

struct RegisterView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var showPassword = false
    @State private var passwordMismatch = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.pfBackground, Color(hex: "#0D0F2A")],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                // Nav
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.pfTextSecondary)
                            .padding(10)
                            .background(Color.pfCard)
                            .clipShape(Circle())
                    }
                    Spacer()
                    Text("Create Account")
                        .font(PFFont.headline())
                        .foregroundColor(.pfTextPrimary)
                    Spacer()
                    Color.clear.frame(width: 40)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        Spacer().frame(height: 24)

                        ZStack {
                            Circle()
                                .fill(LinearGradient.pfPrimaryGradient)
                                .frame(width: 72, height: 72)
                                .shadow(color: Color.pfPrimary.opacity(0.4), radius: 16)
                            Image(systemName: "person.badge.plus.fill")
                                .font(.system(size: 30))
                                .foregroundColor(.white)
                        }

                        Text("Join Pick Fall")
                            .font(PFFont.title(26))
                            .foregroundStyle(LinearGradient.pfPrimaryGradient)

                        Text("Start sorting smarter in seconds")
                            .font(PFFont.body())
                            .foregroundColor(.pfTextSecondary)

                        Spacer().frame(height: 8)

                        VStack(spacing: 14) {
                            PFTextField(icon: "person.fill", placeholder: "Full name", text: $name)
                            PFTextField(icon: "envelope.fill", placeholder: "Email address", text: $email, keyboardType: .emailAddress)
                            PFSecureField(icon: "lock.fill", placeholder: "Password (min 6 chars)", text: $password, showPassword: $showPassword)
                            PFSecureField(icon: "lock.rotation", placeholder: "Confirm password", text: $confirmPassword, showPassword: $showPassword)

                            if passwordMismatch {
                                HStack {
                                    Image(systemName: "exclamationmark.circle.fill")
                                    Text("Passwords don't match")
                                }
                                .font(PFFont.caption())
                                .foregroundColor(.pfCrimson)
                            }

                            if !authViewModel.errorMessage.isEmpty {
                                HStack {
                                    Image(systemName: "exclamationmark.circle.fill")
                                    Text(authViewModel.errorMessage)
                                }
                                .font(PFFont.caption())
                                .foregroundColor(.pfCrimson)
                                .padding(12)
                                .background(Color.pfCrimson.opacity(0.1))
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                        }

                        Button {
                            guard password == confirmPassword else {
                                passwordMismatch = true; return
                            }
                            passwordMismatch = false
                            authViewModel.register(name: name, email: email, password: password)
                            appState.triggerHaptic()
                        } label: {
                            if authViewModel.isLoading {
                                HStack(spacing: 10) {
                                    ProgressView().progressViewStyle(CircularProgressViewStyle(tint: .white)).scaleEffect(0.8)
                                    Text("Creating account…")
                                }
                            } else {
                                Text("Create Account")
                            }
                        }
                        .buttonStyle(PFPrimaryButtonStyle())
                        .disabled(authViewModel.isLoading)

                        Spacer().frame(height: 40)
                    }
                    .padding(.horizontal, 24)
                }
            }
        }
    }
}

// MARK: - Custom TextFields

struct PFTextField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    var keyboardType: UIKeyboardType = .default

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundColor(.pfTextMuted)
                .frame(width: 22)

            TextField(placeholder, text: $text)
                .font(PFFont.body())
                .foregroundColor(.pfTextPrimary)
                .keyboardType(keyboardType)
                .autocapitalization(keyboardType == .emailAddress ? .none : .words)
        }
        .padding(16)
        .background(Color.pfCard)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(text.isEmpty ? Color.pfTextMuted.opacity(0.2) : Color.pfPrimary.opacity(0.4), lineWidth: 1)
        )
    }
}

struct PFSecureField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    @Binding var showPassword: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundColor(.pfTextMuted)
                .frame(width: 22)

            Group {
                if showPassword {
                    TextField(placeholder, text: $text)
                } else {
                    SecureField(placeholder, text: $text)
                }
            }
            .font(PFFont.body())
            .foregroundColor(.pfTextPrimary)

            Button {
                showPassword.toggle()
            } label: {
                Image(systemName: showPassword ? "eye.slash.fill" : "eye.fill")
                    .font(.system(size: 14))
                    .foregroundColor(.pfTextMuted)
            }
        }
        .padding(16)
        .background(Color.pfCard)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(text.isEmpty ? Color.pfTextMuted.opacity(0.2) : Color.pfPrimary.opacity(0.4), lineWidth: 1)
        )
    }
}

// MARK: - Shake Modifier

struct ShakeModifier: ViewModifier {
    let animating: Bool

    func body(content: Content) -> some View {
        content
            .offset(x: animating ? 8 : 0)
            .animation(
                animating ? Animation.linear(duration: 0.07).repeatCount(4, autoreverses: true) : .default,
                value: animating
            )
    }
}
