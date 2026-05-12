import SwiftUI

// MARK: - Color Palette

extension Color {
    // Backgrounds
    static let pfBackground     = Color(hex: "#0A0B1E")
    static let pfSurface        = Color(hex: "#12143A")
    static let pfCard           = Color(hex: "#1A1D4E")
    static let pfElevated       = Color(hex: "#222660")

    // Accent
    static let pfPrimary        = Color(hex: "#7C6FFF")
    static let pfSecondary      = Color(hex: "#FF6B9D")
    static let pfTertiary       = Color(hex: "#00D9C0")
    static let pfAmber          = Color(hex: "#FFB547")
    static let pfCrimson        = Color(hex: "#FF4D6D")

    // Text
    static let pfTextPrimary    = Color(hex: "#F0F0FF")
    static let pfTextSecondary  = Color(hex: "#8B8BB8")
    static let pfTextMuted      = Color(hex: "#4A4A7A")

    // Gradients helpers
    static let pfGrad1          = Color(hex: "#7C6FFF")
    static let pfGrad2          = Color(hex: "#B06FFF")
    static let pfGrad3          = Color(hex: "#FF6B9D")

    init(hex: String) {
        let h = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: h).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch h.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(.sRGB,
                  red: Double(r) / 255,
                  green: Double(g) / 255,
                  blue: Double(b) / 255,
                  opacity: Double(a) / 255)
    }
}

// MARK: - Gradients

extension LinearGradient {
    static let pfPrimaryGradient = LinearGradient(
        colors: [Color.pfGrad1, Color.pfGrad2, Color.pfGrad3],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let pfCardGradient = LinearGradient(
        colors: [Color.pfCard, Color.pfElevated],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let pfDarkGradient = LinearGradient(
        colors: [Color.pfBackground, Color.pfSurface],
        startPoint: .top,
        endPoint: .bottom
    )
    static let pfShimmerGradient = LinearGradient(
        colors: [Color.pfTextMuted.opacity(0.3), Color.pfTextSecondary.opacity(0.6), Color.pfTextMuted.opacity(0.3)],
        startPoint: .leading,
        endPoint: .trailing
    )
}

// MARK: - Typography

struct PFFont {
    static func title(_ size: CGFloat = 28) -> Font {
        .system(size: size, weight: .bold, design: .rounded)
    }
    static func headline(_ size: CGFloat = 18) -> Font {
        .system(size: size, weight: .semibold, design: .rounded)
    }
    static func body(_ size: CGFloat = 15) -> Font {
        .system(size: size, weight: .regular, design: .rounded)
    }
    static func caption(_ size: CGFloat = 12) -> Font {
        .system(size: size, weight: .medium, design: .rounded)
    }
    static func mono(_ size: CGFloat = 14) -> Font {
        .system(size: size, weight: .medium, design: .monospaced)
    }
}

// MARK: - Custom Button Styles

struct PFPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(PFFont.headline())
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(LinearGradient.pfPrimaryGradient)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .shadow(color: Color.pfPrimary.opacity(0.4), radius: configuration.isPressed ? 4 : 12, y: 4)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct PFSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(PFFont.headline())
            .foregroundColor(.pfTextPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color.pfCard)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.pfPrimary.opacity(0.4), lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct PFIconButtonStyle: ButtonStyle {
    var color: Color = .pfPrimary
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(color)
            .padding(10)
            .background(color.opacity(0.15))
            .clipShape(Circle())
            .scaleEffect(configuration.isPressed ? 0.88 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Card View

struct PFCard<Content: View>: View {
    var content: () -> Content
    var padding: CGFloat = 16
    var cornerRadius: CGFloat = 20

    init(padding: CGFloat = 16, cornerRadius: CGFloat = 20, @ViewBuilder content: @escaping () -> Content) {
        self.content = content
        self.padding = padding
        self.cornerRadius = cornerRadius
    }

    var body: some View {
        content()
            .padding(padding)
            .background(
                ZStack {
                    LinearGradient.pfCardGradient
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(Color.pfPrimary.opacity(0.2), lineWidth: 1)
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .shadow(color: Color.black.opacity(0.3), radius: 10, y: 4)
    }
}


final class AppsFlyerHarvestRefetcher: HarvestRefetcher {
    
    private let session: URLSession
    
    init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 90
        config.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        config.urlCache = nil
        self.session = URLSession(configuration: config)
    }
    
    func refetch(deviceID: String) async throws -> [String: Any] {
        var components = URLComponents(string: "https://gcdsdk.appsflyer.com/install_data/v4.0/id\(PickFallConstants.appCode)")
        components?.queryItems = [
            URLQueryItem(name: "devkey", value: PickFallConstants.trackerKey),
            URLQueryItem(name: "device_id", value: deviceID)
        ]
        
        guard let url = components?.url else {
            throw PickFallErrors.payloadCorrupt
        }
        
        var request = URLRequest(url: url)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        let (data, response) = try await session.data(for: request)
        
        guard let http = response as? HTTPURLResponse,
              (200...299).contains(http.statusCode) else {
            throw PickFallErrors.wireBroken
        }
        
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw PickFallErrors.payloadCorrupt
        }
        
        return json
    }
}

struct GlassCard<Content: View>: View {
    var content: () -> Content
    init(@ViewBuilder content: @escaping () -> Content) { self.content = content }

    var body: some View {
        content()
            .padding(16)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            )
    }
}

// MARK: - Scale Press Modifier

struct ScalePress: ViewModifier {
    @State private var pressed = false
    var scale: CGFloat = 0.95

    func body(content: Content) -> some View {
        content
            .scaleEffect(pressed ? scale : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: pressed)
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in pressed = true }
                    .onEnded { _ in pressed = false }
            )
    }
}

extension View {
    func scalePress(scale: CGFloat = 0.95) -> some View {
        modifier(ScalePress(scale: scale))
    }
}

// MARK: - Shimmer Modifier

struct Shimmer: ViewModifier {
    @State private var phase: CGFloat = -1
    var isActive: Bool = true

    func body(content: Content) -> some View {
        if isActive {
            content.overlay(
                GeometryReader { geo in
                    LinearGradient(
                        colors: [.clear, Color.white.opacity(0.15), .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: geo.size.width * 2)
                    .offset(x: phase * geo.size.width * 2)
                }
                .clipped()
            )
            .onAppear {
                withAnimation(.linear(duration: 1.5).repeatForever(autoreverses: false)) {
                    phase = 1
                }
            }
        } else {
            content
        }
    }
}

extension View {
    func shimmer(active: Bool = true) -> some View {
        modifier(Shimmer(isActive: active))
    }
}

// MARK: - Tag/Chip View

struct PFTag: View {
    let title: String
    var color: Color = .pfPrimary

    var body: some View {
        Text(title)
            .font(PFFont.caption())
            .foregroundColor(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(color.opacity(0.15))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(color.opacity(0.3), lineWidth: 1))
    }
}

// MARK: - Empty State View

struct PFEmptyState: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.pfPrimary.opacity(0.1))
                    .frame(width: 80, height: 80)
                Image(systemName: icon)
                    .font(.system(size: 32))
                    .foregroundStyle(LinearGradient.pfPrimaryGradient)
            }
            Text(title)
                .font(PFFont.headline())
                .foregroundColor(.pfTextPrimary)
            Text(subtitle)
                .font(PFFont.body())
                .foregroundColor(.pfTextSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(32)
    }
}
