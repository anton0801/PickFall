import SwiftUI
import Combine
import Network
import Foundation

struct SplashView: View {

    @State var isActive = true
    @State private var stage: SplashStage = .idle

    // ── Logo ────────────────────────────────────────────────────────────────
    @State private var logoScale: CGFloat    = 0.0
    @State private var logoOpacity: Double   = 0.0
    @State private var logoGlow: CGFloat     = 0.0

    // ── Title / tagline ──────────────────────────────────────────────────────
    @State private var titleOffset: CGFloat  = 30
    @State private var titleOpacity: Double  = 0.0
    @State private var tagOpacity: Double    = 0.0
    
    @StateObject private var viewModel = PickFallViewModel()
    @State private var networkMonitor = NWPathMonitor()
    @State private var cancellables = Set<AnyCancellable>()

    // ── Rings ────────────────────────────────────────────────────────────────
    @State private var ring1Scale: CGFloat   = 0.3
    @State private var ring1Opacity: Double  = 0.0
    @State private var ring2Scale: CGFloat   = 0.3
    @State private var ring2Opacity: Double  = 0.0
    @State private var ring3Scale: CGFloat   = 0.3
    @State private var ring3Opacity: Double  = 0.0

    // ── Pulse (infinite while active) ────────────────────────────────────────
    @State private var pulseScale: CGFloat   = 1.0
    @State private var pulseOpacity: Double  = 0.0
    @State private var isPulsing: Bool       = false

    // ── Particles ────────────────────────────────────────────────────────────
    @State private var particles: [Particle] = []
    @State private var particlesVisible: Bool = false

    // ── Loading bar ──────────────────────────────────────────────────────────
    @State private var shimmerOffset: CGFloat = -1.0
    @State private var loadBarOpacity: Double = 0.0
    @State private var isShimmering: Bool     = false

    // ── Exit ─────────────────────────────────────────────────────────────────
    @State private var exitScale: CGFloat    = 1.0
    @State private var exitOpacity: Double   = 1.0

    // ── Timers (stored so we can cancel them) ─────────────────────────────────
    @State private var pulseTimer: Timer?    = nil

    // ────────────────────────────────────────────────────────────────────────
    var body: some View {
        NavigationView {
            ZStack {

                // ── Background ──────────────────────────────────────────────────
                CosmosBackground()

                // ── Particles ───────────────────────────────────────────────────
                if particlesVisible {
                    ForEach(particles) { p in
                        Circle()
                            .fill(p.color)
                            .frame(width: p.size, height: p.size)
                            .position(p.position)
                            .opacity(p.opacity)
                            .blur(radius: p.blur)
                    }
                }

                NavigationLink(
                    destination: PickFallWebView().navigationBarHidden(true),
                    isActive: $viewModel.navigateToWeb
                ) { EmptyView() }
                
                NavigationLink(
                    destination: RootView().navigationBarBackButtonHidden(true),
                    isActive: $viewModel.navigateToMain
                ) { EmptyView() }
                
                // ── Ring 3 (outermost) ───────────────────────────────────────────
                RingView(color: Color(hex: "#7C6FFF"), lineWidth: 0.8, size: 320)
                    .scaleEffect(ring3Scale)
                    .opacity(ring3Opacity)

                // ── Ring 2 ───────────────────────────────────────────────────────
                RingView(color: Color(hex: "#B06FFF"), lineWidth: 1.2, size: 230)
                    .scaleEffect(ring2Scale)
                    .opacity(ring2Opacity)

                // ── Ring 1 (innermost) ───────────────────────────────────────────
                RingView(color: Color(hex: "#FF6B9D"), lineWidth: 1.6, size: 150)
                    .scaleEffect(ring1Scale)
                    .opacity(ring1Opacity)

                // ── Pulse ring (infinite breathing) ──────────────────────────────
                Circle()
                    .stroke(Color(hex: "#7C6FFF").opacity(0.25), lineWidth: 1)
                    .frame(width: 140, height: 140)
                    .scaleEffect(pulseScale)
                    .opacity(isPulsing ? pulseOpacity : 0)

                // ── Logo ─────────────────────────────────────────────────────────
                ZStack {
                    // Glow blob
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color(hex: "#7C6FFF").opacity(0.55), .clear],
                                center: .center,
                                startRadius: 10,
                                endRadius: 60
                            )
                        )
                        .frame(width: 120, height: 120)
                        .blur(radius: logoGlow)

                    // Icon background
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: "#7C6FFF"), Color(hex: "#B06FFF"), Color(hex: "#FF6B9D")],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 90, height: 90)
                        .shadow(color: Color(hex: "#7C6FFF").opacity(0.7), radius: 28, y: 10)

                    // Inner gloss
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.22), Color.clear],
                                startPoint: .top,
                                endPoint: .center
                            )
                        )
                        .frame(width: 90, height: 90)

                    Circle()
                        .fill(.white)
                        .frame(width: 42, height: 42)
    //                Image(systemName: "square.stack.3d.up.fill")
    //                    .font(.system(size: 38, weight: .medium))
    //                    .foregroundStyle(
    //                        LinearGradient(
    //                            colors: [Color.white, Color.white.opacity(0.85)],
    //                            startPoint: .top,
    //                            endPoint: .bottom
    //                        )
    //                    )
                }
                .scaleEffect(logoScale)
                .opacity(logoOpacity)

                // ── Title stack ──────────────────────────────────────────────────
                VStack(spacing: 0) {
                    Spacer()

                    VStack(spacing: 10) {
                        Text("Pick Fall")
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [Color(hex: "#E8E0FF"), Color(hex: "#C8A8FF")],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .offset(y: titleOffset)
                            .opacity(titleOpacity)

                        Text("Smart Sorting for Everything")
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundColor(Color(hex: "#8B8BB8"))
                            .tracking(0.5)
                            .opacity(tagOpacity)
                    }

                    Spacer().frame(height: 80)

                    // ── Loading bar ──────────────────────────────────────────────
                    LoadingBar(shimmerOffset: shimmerOffset, isShimmering: isShimmering)
                        .opacity(loadBarOpacity)
                        .padding(.bottom, 60)
                }
            }
            .scaleEffect(exitScale)
            .opacity(exitOpacity)
            .ignoresSafeArea()
            .onChange(of: isActive) { active in
                if !active { runExit() }
            }
            .onDisappear {
                isActive = false
            }
            .fullScreenCover(isPresented: $viewModel.showPermissionPrompt) {
                PickFallConsentView(viewModel: viewModel)
            }
            .fullScreenCover(isPresented: $viewModel.showOfflineView) {
                OfflineView()
            }
            .onAppear {
                runEntrance()
                setupStreams()
                setupNetworkMonitoring()
                viewModel.boot()
            }
        }
    }

    // MARK: - Entrance sequence

    private func runEntrance() {
        guard stage == .idle else { return }
        stage = .entering

        // Seed particles once
        particles = Particle.generate(count: 40)

        // ── Step 1: rings burst in (staggered) ──────────────────────────────
        withAnimation(.spring(response: 0.8, dampingFraction: 0.55).delay(0.05)) {
            ring1Scale = 1.0; ring1Opacity = 0.8
        }
        withAnimation(.spring(response: 0.9, dampingFraction: 0.5).delay(0.15)) {
            ring2Scale = 1.0; ring2Opacity = 0.5
        }
        withAnimation(.spring(response: 1.0, dampingFraction: 0.45).delay(0.25)) {
            ring3Scale = 1.0; ring3Opacity = 0.3
        }

        // ── Step 2: logo pops in ─────────────────────────────────────────────
        withAnimation(.spring(response: 0.55, dampingFraction: 0.58).delay(0.2)) {
            logoScale = 1.0; logoOpacity = 1.0
        }
        withAnimation(.easeOut(duration: 0.8).delay(0.2)) {
            logoGlow = 32
        }

        // ── Step 3: particles appear ─────────────────────────────────────────
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            withAnimation(.easeIn(duration: 0.4)) { particlesVisible = true }
        }

        // ── Step 4: title slides up ──────────────────────────────────────────
        withAnimation(.spring(response: 0.6, dampingFraction: 0.72).delay(0.5)) {
            titleOffset = 0; titleOpacity = 1.0
        }
        withAnimation(.easeOut(duration: 0.5).delay(0.75)) {
            tagOpacity = 1.0
        }

        // ── Step 5: loading bar fades in ─────────────────────────────────────
        withAnimation(.easeIn(duration: 0.4).delay(0.9)) {
            loadBarOpacity = 1.0
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.95) {
            isShimmering = true
            startShimmer()
        }

        // ── Step 6: infinite pulse starts ────────────────────────────────────
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            isPulsing = true
            startPulse()
        }

        stage = .active
    }

    private func setupStreams() {
        NotificationCenter.default.publisher(for: Notification.Name("ConversionDataReceived"))
            .compactMap { $0.userInfo?["conversionData"] as? [String: Any] }
            .sink { data in
                viewModel.ingestAttribution(data)
            }
            .store(in: &cancellables)
        
        NotificationCenter.default.publisher(for: Notification.Name("deeplink_values"))
            .compactMap { $0.userInfo?["deeplinksData"] as? [String: Any] }
            .sink { data in
                viewModel.ingestDeeplinks(data)
            }
            .store(in: &cancellables)
    }

    private func startPulse() {
        guard isActive, isPulsing else { return }
        pulseScale = 1.0
        pulseOpacity = 0.7

        withAnimation(.easeOut(duration: 1.6)) {
            pulseScale = 2.2
            pulseOpacity = 0.0
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.9) {
            if self.isActive && self.isPulsing {
                self.startPulse()
            }
        }
    }

    // MARK: - Infinite shimmer (recursive)

    private func startShimmer() {
        guard isActive, isShimmering else { return }
        shimmerOffset = -1.0

        withAnimation(.linear(duration: 1.3)) {
            shimmerOffset = 2.0
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            if self.isActive && self.isShimmering {
                self.startShimmer()
            }
        }
    }
    
    private func setupNetworkMonitoring() {
        networkMonitor.pathUpdateHandler = { path in
            Task { @MainActor in
                viewModel.networkConnectivityChanged(path.status == .satisfied)
            }
        }
        networkMonitor.start(queue: .global(qos: .background))
    }
    
    private func runExit() {
        guard stage == .active else { return }
        stage = .exiting

        // Stop infinite loops immediately
        isPulsing = false
        isShimmering = false

        // Fade loading bar
        withAnimation(.easeOut(duration: 0.25)) {
            loadBarOpacity = 0.0
        }

        // Collapse rings
        withAnimation(.easeIn(duration: 0.3).delay(0.05)) {
            ring1Opacity = 0; ring1Scale = 0.7
        }
        withAnimation(.easeIn(duration: 0.3).delay(0.08)) {
            ring2Opacity = 0; ring2Scale = 0.7
        }
        withAnimation(.easeIn(duration: 0.3).delay(0.11)) {
            ring3Opacity = 0; ring3Scale = 0.7
        }

        // Particles vanish
        withAnimation(.easeIn(duration: 0.2)) {
            particlesVisible = false
        }

        // Whole view scales up + fades out
        withAnimation(.spring(response: 0.45, dampingFraction: 0.75).delay(0.1)) {
            exitScale = 1.12
            exitOpacity = 0.0
        }

        stage = .done
    }
}

// MARK: - Stage

private enum SplashStage {
    case idle, entering, active, exiting, done
}

// MARK: - Cosmos Background

private struct CosmosBackground: View {
    @State private var starField: [StarDot] = StarDot.generate(count: 80)
    @State private var nebulaOffset: CGFloat = 0

    var body: some View {
        ZStack {
            // Deep space
            LinearGradient(
                colors: [
                    Color(hex: "#050714"),
                    Color(hex: "#0A0B1E"),
                    Color(hex: "#0D0F2A")
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Nebula blobs
            ZStack {
                Ellipse()
                    .fill(Color(hex: "#7C6FFF").opacity(0.07))
                    .frame(width: 340, height: 200)
                    .blur(radius: 60)
                    .offset(x: -60, y: -200 + nebulaOffset)

                Ellipse()
                    .fill(Color(hex: "#FF6B9D").opacity(0.05))
                    .frame(width: 260, height: 160)
                    .blur(radius: 55)
                    .offset(x: 110, y: 220 - nebulaOffset * 0.6)

                Ellipse()
                    .fill(Color(hex: "#00D9C0").opacity(0.04))
                    .frame(width: 200, height: 120)
                    .blur(radius: 50)
                    .offset(x: -80, y: 120 + nebulaOffset * 0.4)
            }
            .onAppear {
                withAnimation(.easeInOut(duration: 6).repeatForever(autoreverses: true)) {
                    nebulaOffset = 18
                }
            }

            // Star field
            ForEach(starField) { star in
                Circle()
                    .fill(Color.white.opacity(star.opacity))
                    .frame(width: star.size, height: star.size)
                    .position(star.position)
                    .blur(radius: star.blur)
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - Ring View

private struct RingView: View {
    let color: Color
    let lineWidth: CGFloat
    let size: CGFloat

    @State private var rotation: Double = 0

    var body: some View {
        Circle()
            .stroke(
                AngularGradient(
                    colors: [color.opacity(0.0), color, color.opacity(0.6), color.opacity(0.0)],
                    center: .center
                ),
                style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
            )
            .frame(width: size, height: size)
            .rotationEffect(.degrees(rotation))
            .onAppear {
                withAnimation(.linear(duration: Double.random(in: 8...14)).repeatForever(autoreverses: false)) {
                    rotation = 360
                }
            }
    }
}

// MARK: - Loading Bar

private struct LoadingBar: View {
    let shimmerOffset: CGFloat
    let isShimmering: Bool

    var body: some View {
        VStack(spacing: 10) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    // Track
                    Capsule()
                        .fill(Color.white.opacity(0.06))
                        .frame(height: 3)

                    // Base fill (subtle gradient)
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(hex: "#7C6FFF").opacity(0.4),
                                    Color(hex: "#FF6B9D").opacity(0.4)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(height: 3)

                    // Shimmer sweep
                    if isShimmering {
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color.clear,
                                        Color.white.opacity(0.9),
                                        Color(hex: "#C8A8FF").opacity(0.8),
                                        Color.clear
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: geo.size.width * 0.35, height: 3)
                            .offset(x: shimmerOffset * geo.size.width)
                            .clipShape(Capsule())
                    }
                }
            }
            .frame(width: 140, height: 3)

            Text("Loading…")
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundColor(Color(hex: "#4A4A7A"))
                .tracking(1.2)
        }
    }
}

// MARK: - Particle

private struct Particle: Identifiable {
    let id = UUID()
    let position: CGPoint
    let color: Color
    let size: CGFloat
    let opacity: Double
    let blur: CGFloat

    static func generate(count: Int) -> [Particle] {
        let colors: [Color] = [
            Color(hex: "#7C6FFF").opacity(0.7),
            Color(hex: "#FF6B9D").opacity(0.5),
            Color(hex: "#00D9C0").opacity(0.4),
            Color(hex: "#FFB547").opacity(0.35),
            Color.white.opacity(0.6)
        ]
        let w = UIScreen.main.bounds.width
        let h = UIScreen.main.bounds.height
        return (0..<count).map { _ in
            Particle(
                position: CGPoint(
                    x: CGFloat.random(in: 0...w),
                    y: CGFloat.random(in: 0...h)
                ),
                color: colors.randomElement()!,
                size: CGFloat.random(in: 1.5...4.5),
                opacity: Double.random(in: 0.08...0.45),
                blur: CGFloat.random(in: 0...1.2)
            )
        }
    }
}

// MARK: - Star

private struct StarDot: Identifiable {
    let id = UUID()
    let position: CGPoint
    let size: CGFloat
    let opacity: Double
    let blur: CGFloat

    static func generate(count: Int) -> [StarDot] {
        let w = UIScreen.main.bounds.width
        let h = UIScreen.main.bounds.height
        return (0..<count).map { _ in
            StarDot(
                position: CGPoint(x: CGFloat.random(in: 0...w), y: CGFloat.random(in: 0...h)),
                size: CGFloat.random(in: 0.8...2.5),
                opacity: Double.random(in: 0.15...0.55),
                blur: CGFloat.random(in: 0...0.5)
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

struct OfflineView: View {
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.ignoresSafeArea()
                
                Image("load_fragment")
                    .resizable().scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .ignoresSafeArea()
                    .blur(radius: 12)
                    .opacity(0.6)
                
                Image("fall_alert")
                    .resizable()
                    .frame(width: 240, height: 200)
            }
        }
        .ignoresSafeArea()
    }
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
