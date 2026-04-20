import SwiftUI

// MARK: - Splash Screen

struct SplashView: View {
    @State private var logoScale: CGFloat = 0.3
    @State private var logoOpacity: Double = 0
    @State private var ringScale: CGFloat = 0.5
    @State private var ringOpacity: Double = 0
    @State private var textOpacity: Double = 0
    @State private var particlesVisible: Bool = false
    @State private var particles: [SplashParticle] = SplashParticle.generate(count: 20)

    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                colors: [Color.pfBackground, Color(hex: "#0D0F2A"), Color.pfSurface],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            // Particles
            if particlesVisible {
                ForEach(particles) { particle in
                    Circle()
                        .fill(particle.color.opacity(particle.opacity))
                        .frame(width: particle.size, height: particle.size)
                        .position(particle.position)
                        .blur(radius: 1)
                }
            }

            // Glow rings
            ZStack {
                Circle()
                    .stroke(Color.pfPrimary.opacity(0.15), lineWidth: 1)
                    .frame(width: 240, height: 240)
                    .scaleEffect(ringScale)
                    .opacity(ringOpacity)

                Circle()
                    .stroke(Color.pfSecondary.opacity(0.1), lineWidth: 1)
                    .frame(width: 180, height: 180)
                    .scaleEffect(ringScale * 0.9)
                    .opacity(ringOpacity)
            }

            VStack(spacing: 24) {
                // Logo
                ZStack {
                    Circle()
                        .fill(LinearGradient.pfPrimaryGradient)
                        .frame(width: 100, height: 100)
                        .shadow(color: Color.pfPrimary.opacity(0.6), radius: 30, y: 10)

                    Image(systemName: "square.stack.3d.up.fill")
                        .font(.system(size: 44))
                        .foregroundColor(.white)
                }
                .scaleEffect(logoScale)
                .opacity(logoOpacity)

                VStack(spacing: 8) {
                    Text("Pick Fall")
                        .font(.system(size: 38, weight: .bold, design: .rounded))
                        .foregroundStyle(LinearGradient.pfPrimaryGradient)

                    Text("Smart Sorting for Everything")
                        .font(PFFont.body())
                        .foregroundColor(.pfTextSecondary)
                }
                .opacity(textOpacity)
            }
        }
        .onAppear { animateSplash() }
    }

    private func animateSplash() {
        withAnimation(.spring(response: 0.6, dampingFraction: 0.6).delay(0.2)) {
            logoScale = 1.0
            logoOpacity = 1.0
        }
        withAnimation(.easeOut(duration: 1.0).delay(0.4)) {
            ringScale = 1.2
            ringOpacity = 1.0
        }
        withAnimation(.easeIn(duration: 0.6).delay(0.7)) {
            textOpacity = 1.0
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            particlesVisible = true
        }
    }
}

struct SplashParticle: Identifiable {
    let id = UUID()
    var position: CGPoint
    var color: Color
    var size: CGFloat
    var opacity: Double

    static func generate(count: Int) -> [SplashParticle] {
        let colors: [Color] = [.pfPrimary, .pfSecondary, .pfTertiary, .pfAmber]
        let w = UIScreen.main.bounds.width
        let h = UIScreen.main.bounds.height
        return (0..<count).map { _ in
            SplashParticle(
                position: CGPoint(x: CGFloat.random(in: 0...w), y: CGFloat.random(in: 0...h)),
                color: colors.randomElement()!,
                size: CGFloat.random(in: 2...6),
                opacity: Double.random(in: 0.1...0.4)
            )
        }
    }
}

// MARK: - Onboarding

struct OnboardingView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var currentPage = 0
    @State private var dragOffset: CGFloat = 0

    let pages: [OnboardingPage] = [
        OnboardingPage(
            icon: "square.stack.3d.up.fill",
            title: "Sort Everything",
            subtitle: "Pick Fall turns any pile of tasks, ideas, or decisions into organized groups with a simple drag.",
            accentColor: Color.pfPrimary,
            interactionHint: "Drag cards into containers",
            interactionIcon: "hand.draw.fill"
        ),
        OnboardingPage(
            icon: "arrow.left.and.right.square.fill",
            title: "Drag & Drop Magic",
            subtitle: "Grab any card and drop it into the right container. It's that simple — your brain stays focused.",
            accentColor: Color.pfSecondary,
            interactionHint: "Tap to feel the physics",
            interactionIcon: "hand.tap.fill"
        ),
        OnboardingPage(
            icon: "sparkles",
            title: "Smart Suggestions",
            subtitle: "Pick Fall learns your patterns and suggests where items should go — making sorting even faster.",
            accentColor: Color.pfTertiary,
            interactionHint: "AI-powered sorting hints",
            interactionIcon: "brain.head.profile"
        ),
        OnboardingPage(
            icon: "chart.bar.fill",
            title: "Track Your Progress",
            subtitle: "Watch your productivity grow with stats, history, and focus sessions built right in.",
            accentColor: Color.pfAmber,
            interactionHint: "Your sorting stats",
            interactionIcon: "chart.xyaxis.line"
        )
    ]

    var body: some View {
        ZStack {
            Color.pfBackground.ignoresSafeArea()

            VStack(spacing: 0) {
                // Pages
                TabView(selection: $currentPage) {
                    ForEach(Array(pages.enumerated()), id: \.offset) { index, page in
                        OnboardingPageView(page: page, isActive: currentPage == index)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.spring(response: 0.5, dampingFraction: 0.8), value: currentPage)

                // Bottom controls
                VStack(spacing: 20) {
                    // Dots
                    HStack(spacing: 8) {
                        ForEach(0..<pages.count, id: \.self) { i in
                            RoundedRectangle(cornerRadius: 3)
                                .fill(i == currentPage ? Color.pfPrimary : Color.pfTextMuted)
                                .frame(width: i == currentPage ? 24 : 8, height: 6)
                                .animation(.spring(response: 0.4, dampingFraction: 0.7), value: currentPage)
                        }
                    }

                    // Buttons
                    HStack(spacing: 12) {
                        if currentPage > 0 {
                            Button("Back") {
                                currentPage -= 1
                            }
                            .buttonStyle(PFSecondaryButtonStyle())
                        }

                        Button(currentPage < pages.count - 1 ? "Next" : "Get Started") {
                            if currentPage < pages.count - 1 {
                                currentPage += 1
                            } else {
                                hasCompletedOnboarding = true
                            }
                        }
                        .buttonStyle(PFPrimaryButtonStyle())
                    }

                    if currentPage < pages.count - 1 {
                        Button("Skip") {
                            hasCompletedOnboarding = true
                        }
                        .font(PFFont.caption())
                        .foregroundColor(.pfTextMuted)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
        }
    }
}

struct OnboardingPage {
    let icon: String
    let title: String
    let subtitle: String
    let accentColor: Color
    let interactionHint: String
    let interactionIcon: String
}

struct OnboardingPageView: View {
    let page: OnboardingPage
    let isActive: Bool

    @State private var iconScale: CGFloat = 0.5
    @State private var iconOpacity: Double = 0
    @State private var textOpacity: Double = 0
    @State private var cardOffset: CGFloat = 60
    @State private var bouncing: Bool = false

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            // Illustration
            ZStack {
                Circle()
                    .fill(page.accentColor.opacity(0.1))
                    .frame(width: 200, height: 200)

                Circle()
                    .fill(page.accentColor.opacity(0.05))
                    .frame(width: 260, height: 260)

                ZStack {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(LinearGradient(
                            colors: [page.accentColor, page.accentColor.opacity(0.7)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ))
                        .frame(width: 120, height: 120)
                        .shadow(color: page.accentColor.opacity(0.5), radius: 24, y: 8)

                    Image(systemName: page.icon)
                        .font(.system(size: 52))
                        .foregroundColor(.white)
                }
                .scaleEffect(iconScale)
                .opacity(iconOpacity)
                .offset(y: bouncing ? -8 : 0)
                .animation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true), value: bouncing)
            }

            // Text
            VStack(spacing: 16) {
                Text(page.title)
                    .font(PFFont.title(32))
                    .foregroundColor(.pfTextPrimary)
                    .multilineTextAlignment(.center)

                Text(page.subtitle)
                    .font(PFFont.body())
                    .foregroundColor(.pfTextSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 16)
            }
            .opacity(textOpacity)

            // Interaction hint
            HStack(spacing: 10) {
                Image(systemName: page.interactionIcon)
                    .font(.system(size: 14))
                    .foregroundColor(page.accentColor)
                Text(page.interactionHint)
                    .font(PFFont.caption())
                    .foregroundColor(page.accentColor)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(page.accentColor.opacity(0.1))
            .clipShape(Capsule())
            .offset(y: cardOffset)
            .opacity(textOpacity)

            Spacer()
        }
        .padding(.horizontal, 24)
        .onChange(of: isActive) { active in
            if active { startAnimations() }
        }
        .onAppear {
            if isActive { startAnimations() }
        }
    }

    private func startAnimations() {
        iconScale = 0.5; iconOpacity = 0; textOpacity = 0; cardOffset = 60
        withAnimation(.spring(response: 0.5, dampingFraction: 0.6).delay(0.1)) {
            iconScale = 1.0; iconOpacity = 1.0
        }
        withAnimation(.easeOut(duration: 0.5).delay(0.3)) {
            textOpacity = 1.0; cardOffset = 0
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            bouncing = true
        }
    }
}
