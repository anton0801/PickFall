import SwiftUI

@main
struct PickFallApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var authViewModel = AuthViewModel()
    @StateObject private var dataStore = DataStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appState)
                .environmentObject(authViewModel)
                .environmentObject(dataStore)
                .preferredColorScheme(appState.colorScheme)
        }
    }
}

// MARK: - Root View

struct RootView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var appState: AppState
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    var body: some View {
        Group {
            if appState.isShowingSplash {
                SplashView()
            } else if !hasCompletedOnboarding {
                OnboardingView()
            } else if authViewModel.isAuthenticated {
                MainTabView()
            } else {
                LoginView()
            }
        }
        .animation(.easeInOut(duration: 0.4), value: appState.isShowingSplash)
        .animation(.easeInOut(duration: 0.4), value: authViewModel.isAuthenticated)
    }
}
