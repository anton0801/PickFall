import SwiftUI

// MARK: - Stats View

struct StatsView: View {
    @EnvironmentObject var dataStore: DataStore
    @State private var selectedSegment = 0
    let segments = ["Stats", "History"]

    var body: some View {
        ZStack {
            LinearGradient.pfDarkGradient.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                Text("Analytics")
                    .font(PFFont.title(24))
                    .foregroundColor(.pfTextPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                    .padding(.top, 16)

                // Segment
                HStack(spacing: 0) {
                    ForEach(Array(segments.enumerated()), id: \.offset) { i, seg in
                        Button {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                                selectedSegment = i
                            }
                        } label: {
                            Text(seg)
                                .font(PFFont.headline(14))
                                .foregroundColor(selectedSegment == i ? .white : .pfTextSecondary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(
                                    selectedSegment == i ?
                                        LinearGradient.pfPrimaryGradient :
                                        LinearGradient(colors: [.clear], startPoint: .leading, endPoint: .trailing)
                                )
                                .clipShape(Capsule())
                        }
                    }
                }
                .padding(4)
                .background(Color.pfCard)
                .clipShape(Capsule())
                .padding(.horizontal, 20)
                .padding(.vertical, 12)

                if selectedSegment == 0 {
                    StatsContentView()
                } else {
                    HistoryView()
                }
            }
        }
    }
}

struct StatsContentView: View {
    @EnvironmentObject var dataStore: DataStore
    @State private var appeared = false

    var stats: SortingStats { dataStore.stats }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                // Main ring
                PFCard {
                    VStack(spacing: 16) {
                        Text("Overall Progress")
                            .font(PFFont.headline())
                            .foregroundColor(.pfTextPrimary)

                        ZStack {
                            Circle()
                                .stroke(Color.pfTextMuted.opacity(0.2), lineWidth: 14)
                                .frame(width: 140, height: 140)

                            Circle()
                                .trim(from: 0, to: appeared ? dataStore.completionRate : 0)
                                .stroke(LinearGradient.pfPrimaryGradient, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                                .frame(width: 140, height: 140)
                                .rotationEffect(.degrees(-90))
                                .animation(.spring(response: 1.0, dampingFraction: 0.8).delay(0.3), value: appeared)

                            VStack(spacing: 2) {
                                Text("\(Int(dataStore.completionRate * 100))%")
                                    .font(.system(size: 28, weight: .bold, design: .rounded))
                                    .foregroundStyle(LinearGradient.pfPrimaryGradient)
                                Text("Completed")
                                    .font(PFFont.caption())
                                    .foregroundColor(.pfTextSecondary)
                            }
                        }

                        HStack(spacing: 20) {
                            StatPill(value: stats.totalSorted, label: "Sorted", color: .pfPrimary)
                            StatPill(value: stats.totalCompleted, label: "Done", color: .pfTertiary)
                            StatPill(value: stats.totalDeferred, label: "Deferred", color: .pfAmber)
                        }
                    }
                }

                // Sessions
                HStack(spacing: 12) {
                    StatCard(value: "\(stats.sessionsCount)", label: "Sessions", icon: "calendar.badge.clock", color: .pfSecondary)
                    StatCard(value: "\(stats.dailyGoal)", label: "Daily Goal", icon: "target", color: .pfAmber)
                }

                // Daily goal progress
                PFCard {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Daily Goal")
                                .font(PFFont.headline())
                                .foregroundColor(.pfTextPrimary)
                            Spacer()
                            Text("\(min(dataStore.unsortedItems.count, stats.dailyGoal))/\(stats.dailyGoal)")
                                .font(PFFont.mono())
                                .foregroundColor(.pfAmber)
                        }

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.pfTextMuted.opacity(0.2)).frame(height: 10)
                                Capsule()
                                    .fill(LinearGradient(colors: [.pfAmber, .pfSecondary], startPoint: .leading, endPoint: .trailing))
                                    .frame(
                                        width: appeared ? geo.size.width * min(1, Double(dataStore.stats.totalSorted % max(1, stats.dailyGoal)) / Double(max(1, stats.dailyGoal))) : 0,
                                        height: 10
                                    )
                                    .animation(.spring(response: 0.8, dampingFraction: 0.8).delay(0.5), value: appeared)
                            }
                        }
                        .frame(height: 10)

                        Text("Keep sorting to reach your daily goal!")
                            .font(PFFont.caption())
                            .foregroundColor(.pfTextSecondary)
                    }
                }

                // Last activity
                if let last = stats.lastSession {
                    PFCard {
                        HStack {
                            Image(systemName: "clock.badge.checkmark")
                                .font(.system(size: 20))
                                .foregroundColor(.pfTertiary)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Last Session")
                                    .font(PFFont.body())
                                    .foregroundColor(.pfTextPrimary)
                                Text(last.formatted(.relative(presentation: .named)))
                                    .font(PFFont.caption())
                                    .foregroundColor(.pfTextSecondary)
                            }
                            Spacer()
                        }
                    }
                }

                Spacer().frame(height: 100)
            }
            .padding(.horizontal, 20)
        }
        .onAppear {
            withAnimation { appeared = true }
        }
    }
}
struct PickFallConsentView: View {
    let viewModel: PickFallViewModel
    
    
    private var titleText: some View {
        Text("ALLOW NOTIFICATIONS ABOUT\nBONUSES AND PROMOS")
            .font(.system(size: 24, weight: .black, design: .rounded))
            .foregroundColor(.white)
            .padding(.horizontal, 12)
    }
    
    private var subtitleText: some View {
        Text("STAY TUNED WITH BEST OFFERS FROM\nOUR CASINO")
            .font(.system(size: 14, weight: .bold, design: .rounded))
            .foregroundColor(.white.opacity(0.7))
            .padding(.horizontal, 12)
    }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.ignoresSafeArea()
                
                Image("fall")
                    .resizable().scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .ignoresSafeArea().opacity(0.9)
                
                if geometry.size.width < geometry.size.height {
                    VStack(spacing: 12) {
                        Spacer()
                        titleText
                            .multilineTextAlignment(.center)
                        subtitleText
                            .multilineTextAlignment(.center)
                        actionButtons
                    }
                    .padding(.bottom, 24)
                } else {
                    HStack {
                        Spacer()
                        VStack(alignment: .leading, spacing: 12) {
                            Spacer()
                            titleText
                            subtitleText
                        }
                        Spacer()
                        VStack {
                            Spacer()
                            actionButtons
                        }
                        Spacer()
                    }
                    .padding(.bottom, 24)
                }
            }
        }
        .ignoresSafeArea()
        .preferredColorScheme(.dark)
    }
    
    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button {
                viewModel.acceptConsent()
            } label: {
                Image("fall_btn")
                    .resizable()
                    .frame(width: 300, height: 55)
            }
            
            Button {
                viewModel.skipConsent()
            } label: {
                Image("fall_btn_2")
                    .resizable()
                    .frame(width: 280, height: 39)
            }
        }
        .padding(.horizontal, 12)
    }
}


struct StatPill: View {
    let value: Int
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundColor(color)
            Text(label)
                .font(PFFont.caption(10))
                .foregroundColor(.pfTextSecondary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct StatCard: View {
    let value: String
    let label: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundColor(color)
            Text(value)
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundColor(.pfTextPrimary)
            Text(label)
                .font(PFFont.caption())
                .foregroundColor(.pfTextSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .background(color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(color.opacity(0.2), lineWidth: 1))
    }
}

// MARK: - History View

struct HistoryView: View {
    @EnvironmentObject var dataStore: DataStore
    @EnvironmentObject var appState: AppState
    @State private var showClearConfirm = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                HStack {
                    Text("\(dataStore.history.count) sessions")
                        .font(PFFont.caption())
                        .foregroundColor(.pfTextSecondary)
                    Spacer()
                    if !dataStore.history.isEmpty {
                        Button {
                            showClearConfirm = true
                        } label: {
                            Text("Clear All")
                                .font(PFFont.caption())
                                .foregroundColor(.pfCrimson)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 12)

                if dataStore.history.isEmpty {
                    PFEmptyState(icon: "clock.arrow.circlepath", title: "No History", subtitle: "Your sorting sessions will appear here")
                } else {
                    LazyVStack(spacing: 10) {
                        ForEach(dataStore.history) { entry in
                            HistoryRow(entry: entry)
                        }
                    }
                    .padding(.horizontal, 20)
                }

                Spacer().frame(height: 100)
            }
        }
        .confirmationDialog("Clear History", isPresented: $showClearConfirm, titleVisibility: .visible) {
            Button("Clear All History", role: .destructive) {
                dataStore.clearHistory()
                appState.triggerHaptic()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will permanently delete all sorting history.")
        }
    }
}

struct HistoryRow: View {
    let entry: HistoryEntry

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(entry.mode.color.opacity(0.15))
                    .frame(width: 44, height: 44)
                Image(systemName: entry.mode.icon)
                    .font(.system(size: 18))
                    .foregroundColor(entry.mode.color)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(entry.boardName)
                    .font(PFFont.body())
                    .foregroundColor(.pfTextPrimary)
                Text("\(entry.itemCount) items · \(entry.date.formatted(.dateTime.day().month().hour().minute()))")
                    .font(PFFont.caption())
                    .foregroundColor(.pfTextSecondary)
            }
            Spacer()
            PFTag(title: entry.mode.rawValue, color: entry.mode.color)
        }
        .padding(14)
        .background(Color.pfCard)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

// MARK: - Settings View

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var dataStore: DataStore
    @State private var showDeleteConfirm = false
    @State private var showLogoutConfirm = false
    @State private var showEditProfile = false
    @State private var notifTime = Date()

    var body: some View {
        ZStack {
            LinearGradient.pfDarkGradient.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    Text("Settings")
                        .font(PFFont.title(24))
                        .foregroundColor(.pfTextPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 16)

                    // Profile card
                    Button { showEditProfile = true } label: {
                        HStack(spacing: 14) {
                            ZStack {
                                Circle()
                                    .fill(authViewModel.currentUser.avatarColor)
                                    .frame(width: 56, height: 56)
                                Text(authViewModel.currentUser.initials.isEmpty ? "U" : authViewModel.currentUser.initials)
                                    .font(PFFont.headline(20))
                                    .foregroundColor(.white)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(authViewModel.currentUser.displayName.isEmpty ? "User" : authViewModel.currentUser.displayName)
                                        .font(PFFont.headline())
                                        .foregroundColor(.pfTextPrimary)
                                    if authViewModel.currentUser.isDemoAccount {
                                        PFTag(title: "Demo", color: .pfTertiary)
                                    }
                                }
                                Text(authViewModel.currentUser.email)
                                    .font(PFFont.caption())
                                    .foregroundColor(.pfTextSecondary)
                            }
                            Spacer()
                            Image(systemName: "pencil.circle.fill")
                                .font(.system(size: 22))
                                .foregroundColor(.pfPrimary)
                        }
                        .padding(16)
                        .background(LinearGradient.pfCardGradient)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(Color.pfPrimary.opacity(0.2), lineWidth: 1)
                        )
                    }
                    .scalePress()

                    // Appearance
                    SettingsSection(title: "Appearance") {
                        SettingsPicker(
                            icon: "moon.fill",
                            iconColor: .pfPrimary,
                            title: "Theme",
                            options: ["dark", "light", "system"],
                            labels: ["Dark", "Light", "System"],
                            selection: $appState.themeMode
                        )

                        SettingsToggle(
                            icon: "wand.and.stars",
                            iconColor: .pfSecondary,
                            title: "Animations",
                            isOn: $appState.animationsEnabled
                        )

                        SettingsToggle(
                            icon: "eye",
                            iconColor: .pfTertiary,
                            title: "Show Completed Items",
                            isOn: $appState.showCompletedItems
                        )
                    }

                    // Notifications
                    SettingsSection(title: "Notifications") {
                        SettingsToggle(
                            icon: "bell.fill",
                            iconColor: .pfAmber,
                            title: "Daily Reminder",
                            isOn: Binding(
                                get: { appState.notificationsEnabled },
                                set: { newVal in
                                    if newVal {
                                        appState.requestNotificationPermission()
                                    } else {
                                        appState.cancelNotifications()
                                    }
                                }
                            )
                        )

                        if appState.notificationsEnabled {
                            HStack {
                                HStack(spacing: 10) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .fill(Color.pfAmber.opacity(0.15))
                                            .frame(width: 32, height: 32)
                                        Image(systemName: "clock.fill")
                                            .font(.system(size: 14))
                                            .foregroundColor(.pfAmber)
                                    }
                                    Text("Reminder Time")
                                        .font(PFFont.body())
                                        .foregroundColor(.pfTextPrimary)
                                }
                                Spacer()
                                DatePicker("", selection: $notifTime, displayedComponents: .hourAndMinute)
                                    .labelsHidden()
                                    .colorScheme(.dark)
                                    .onChange(of: notifTime) { _ in
                                        let comps = Calendar.current.dateComponents([.hour, .minute], from: notifTime)
                                        appState.dailyReminderHour = comps.hour ?? 9
                                        appState.dailyReminderMinute = comps.minute ?? 0
                                        appState.scheduleDailyReminder()
                                    }
                            }
                            .padding(12)
                            .background(Color.pfBackground.opacity(0.4))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }

                    // Behavior
                    SettingsSection(title: "Behavior") {
                        SettingsToggle(
                            icon: "iphone.radiowaves.left.and.right",
                            iconColor: .pfTertiary,
                            title: "Haptic Feedback",
                            isOn: $appState.hapticEnabled
                        )

                        SettingsPicker(
                            icon: "square.stack.3d.up",
                            iconColor: .pfPrimary,
                            title: "Default Board Mode",
                            options: SortingBoard.BoardMode.allCases.map { $0.rawValue },
                            labels: SortingBoard.BoardMode.allCases.map { $0.rawValue },
                            selection: $appState.defaultBoardModeRaw
                        )
                    }

                    // Data
                    SettingsSection(title: "Data") {
                        HStack {
                            HStack(spacing: 10) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(Color.pfTextMuted.opacity(0.15))
                                        .frame(width: 32, height: 32)
                                    Image(systemName: "tray.fill")
                                        .font(.system(size: 14))
                                        .foregroundColor(.pfTextMuted)
                                }
                                Text("Unsorted Items")
                                    .font(PFFont.body())
                                    .foregroundColor(.pfTextPrimary)
                            }
                            Spacer()
                            Text("\(dataStore.unsortedItems.count)")
                                .font(PFFont.mono())
                                .foregroundColor(.pfTextSecondary)
                        }
                        .padding(12)
                        .background(Color.pfBackground.opacity(0.4))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                        Button {
                            dataStore.clearHistory()
                            appState.triggerHaptic()
                        } label: {
                            HStack(spacing: 10) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(Color.pfAmber.opacity(0.15))
                                        .frame(width: 32, height: 32)
                                    Image(systemName: "clock.arrow.circlepath")
                                        .font(.system(size: 14))
                                        .foregroundColor(.pfAmber)
                                }
                                Text("Clear History")
                                    .font(PFFont.body())
                                    .foregroundColor(.pfTextPrimary)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12))
                                    .foregroundColor(.pfTextMuted)
                            }
                            .padding(12)
                            .background(Color.pfBackground.opacity(0.4))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }

                    // Account Actions
                    SettingsSection(title: "Account") {
                        Button {
                            showLogoutConfirm = true
                        } label: {
                            HStack(spacing: 10) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(Color.pfAmber.opacity(0.15))
                                        .frame(width: 32, height: 32)
                                    Image(systemName: "rectangle.portrait.and.arrow.right")
                                        .font(.system(size: 14))
                                        .foregroundColor(.pfAmber)
                                }
                                Text("Log Out")
                                    .font(PFFont.body())
                                    .foregroundColor(.pfTextPrimary)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12))
                                    .foregroundColor(.pfTextMuted)
                            }
                            .padding(12)
                            .background(Color.pfBackground.opacity(0.4))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }

                        Button {
                            showDeleteConfirm = true
                        } label: {
                            HStack(spacing: 10) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(Color.pfCrimson.opacity(0.15))
                                        .frame(width: 32, height: 32)
                                    Image(systemName: "person.crop.circle.badge.minus")
                                        .font(.system(size: 14))
                                        .foregroundColor(.pfCrimson)
                                }
                                Text("Delete Account")
                                    .font(PFFont.body())
                                    .foregroundColor(.pfCrimson)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12))
                                    .foregroundColor(.pfTextMuted)
                            }
                            .padding(12)
                            .background(Color.pfCrimson.opacity(0.05))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(Color.pfCrimson.opacity(0.2), lineWidth: 1)
                            )
                        }
                    }

                    // Version
                    Text("Pick Fall v1.0.0")
                        .font(PFFont.caption())
                        .foregroundColor(.pfTextMuted)

                    Spacer().frame(height: 100)
                }
                .padding(.horizontal, 20)
            }
        }
        .confirmationDialog("Log Out", isPresented: $showLogoutConfirm, titleVisibility: .visible) {
            Button("Log Out", role: .destructive) {
                authViewModel.logout()
                appState.triggerHaptic()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You'll need to sign in again.")
        }
        .confirmationDialog("Delete Account", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("Delete Account", role: .destructive) {
                authViewModel.deleteAccount()
                appState.triggerHaptic(.heavy)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will permanently delete your account and all data. This cannot be undone.")
        }
        .sheet(isPresented: $showEditProfile) {
            EditProfileView()
        }
        .onAppear {
            var comps = DateComponents()
            comps.hour = appState.dailyReminderHour
            comps.minute = appState.dailyReminderMinute
            if let d = Calendar.current.date(from: comps) { notifTime = d }
        }
    }
}

// MARK: - Settings Components

struct SettingsSection<Content: View>: View {
    let title: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(PFFont.caption())
                .foregroundColor(.pfTextMuted)
                .textCase(.uppercase)
                .padding(.horizontal, 4)

            VStack(spacing: 2) {
                content()
            }
            .padding(8)
            .background(Color.pfCard)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }
}

struct SettingsToggle: View {
    let icon: String
    let iconColor: Color
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(iconColor.opacity(0.15))
                    .frame(width: 32, height: 32)
                Image(systemName: icon)
                    .font(.system(size: 14))
                    .foregroundColor(iconColor)
            }
            Text(title)
                .font(PFFont.body())
                .foregroundColor(.pfTextPrimary)
            Spacer()
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .tint(Color.pfPrimary)
        }
        .padding(12)
        .background(Color.pfBackground.opacity(0.4))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct SettingsPicker: View {
    let icon: String
    let iconColor: Color
    let title: String
    let options: [String]
    let labels: [String]
    @Binding var selection: String

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(iconColor.opacity(0.15))
                    .frame(width: 32, height: 32)
                Image(systemName: icon)
                    .font(.system(size: 14))
                    .foregroundColor(iconColor)
            }
            Text(title)
                .font(PFFont.body())
                .foregroundColor(.pfTextPrimary)
            Spacer()
            Picker("", selection: $selection) {
                ForEach(Array(zip(options, labels)), id: \.0) { opt, label in
                    Text(label).tag(opt)
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .accentColor(.pfPrimary)
        }
        .padding(12)
        .background(Color.pfBackground.opacity(0.4))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

// MARK: - Edit Profile View

struct EditProfileView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    @State private var name: String = ""
    @State private var selectedColor = "#7C6FFF"

    let colors = ["#7C6FFF","#FF6B9D","#00D9C0","#FFB547","#FF4D6D","#9C87FF","#4ECDC4","#FF6348","#A8E6CF","#FFD3B6"]

    var body: some View {
        NavigationView {
            ZStack {
                Color.pfBackground.ignoresSafeArea()
                VStack(spacing: 24) {
                    // Avatar preview
                    ZStack {
                        Circle()
                            .fill(Color(hex: selectedColor))
                            .frame(width: 90, height: 90)
                            .shadow(color: Color(hex: selectedColor).opacity(0.4), radius: 16)
                        Text(
                            name.split(separator: " ").compactMap { $0.first }.prefix(2).map { String($0) }.joined().uppercased().isEmpty ?
                                "U" :
                                name.split(separator: " ").compactMap { $0.first }.prefix(2).map { String($0) }.joined().uppercased()
                        )
                        .font(PFFont.title(32))
                        .foregroundColor(.white)
                    }

                    PFTextField(icon: "person.fill", placeholder: "Full name", text: $name)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Avatar Color").font(PFFont.headline()).foregroundColor(.pfTextPrimary)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 12) {
                            ForEach(colors, id: \.self) { c in
                                Button {
                                    selectedColor = c
                                    appState.triggerHaptic(.light)
                                } label: {
                                    Circle()
                                        .fill(Color(hex: c))
                                        .frame(width: 40, height: 40)
                                        .overlay(Circle().stroke(Color.white, lineWidth: selectedColor == c ? 3 : 0))
                                        .scaleEffect(selectedColor == c ? 1.1 : 1.0)
                                        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: selectedColor)
                                }
                            }
                        }
                    }

                    Button {
                        authViewModel.updateProfile(name: name, colorHex: selectedColor)
                        appState.triggerHaptic()
                        dismiss()
                    } label: {
                        Text("Save Changes")
                    }
                    .buttonStyle(PFPrimaryButtonStyle())

                    Spacer()
                }
                .padding(24)
            }
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }.foregroundColor(.pfTextSecondary)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            name = authViewModel.currentUser.displayName
            selectedColor = authViewModel.currentUser.avatarColorHex
        }
    }
}
