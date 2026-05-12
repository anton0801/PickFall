import SwiftUI
import UserNotifications
import Combine

@main
struct PickFallApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var authViewModel = AuthViewModel()
    @StateObject private var dataStore = DataStore()
    
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate

    var body: some Scene {
        WindowGroup {
            SplashView()
                .environmentObject(appState)
                .environmentObject(authViewModel)
                .environmentObject(dataStore)
        }
    }
}

struct PickFallConstants {
    static let appCode = "6762622137"
    static let trackerKey = "2xG6rYTh4Ra8sQZSbXaD8R"
    static let suiteBasket = "group.pickfall.basket"
    static let cookiePouch = "pickfall_pouch"
    static let backendOrchard = "https://piickfall.com/config.php"
}

struct RootView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var appState: AppState
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    var body: some View {
        Group {
             if !hasCompletedOnboarding {
                OnboardingView()
            } else if authViewModel.isAuthenticated {
                MainTabView()
            } else {
                LoginView()
            }
        }
        .animation(.easeInOut(duration: 0.4), value: authViewModel.isAuthenticated)
        .preferredColorScheme(appState.colorScheme)
    }
}

final class NotificationConsentSeeker: ConsentSeeker {
    
    private let subject = PassthroughSubject<Bool, Never>()
    
    func makeConsentPipeline() -> AnyPublisher<Bool, Never> {
        return subject
            .handleEvents(
                receiveSubscription: { _ in
                    DispatchQueue.main.async {
                        UNUserNotificationCenter.current().requestAuthorization(
                            options: [.alert, .sound, .badge]
                        ) { [weak self] granted, _ in
                            DispatchQueue.main.async {
                                self?.subject.send(granted)
                            }
                        }
                    }
                },
                receiveCompletion: { _ in
                },
                receiveCancel: {
                    
                }
            )
            .first()
            .eraseToAnyPublisher()
    }
    
    func register() {
        DispatchQueue.main.async {
            UIApplication.shared.registerForRemoteNotifications()
        }
    }
}
