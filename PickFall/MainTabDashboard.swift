import SwiftUI

// MARK: - Main Tab View

struct MainTabView: View {
    @State private var selectedTab = 0
    @EnvironmentObject var appState: AppState

    var body: some View {
        ZStack(alignment: .bottom) {
            // Content
            Group {
                switch selectedTab {
                case 0: DashboardView()
                case 1: SortingBoardListView()
                case 2: ListsView()
                case 3: StatsView()
                case 4: SettingsView()
                default: DashboardView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Custom Tab Bar
            CustomTabBar(selectedTab: $selectedTab)
        }
        .ignoresSafeArea(.keyboard)
    }
}

// MARK: - Custom Tab Bar

struct CustomTabBar: View {
    @Binding var selectedTab: Int

    let tabs: [(icon: String, label: String)] = [
        ("square.grid.2x2.fill", "Today"),
        ("arrow.left.and.right.square.fill", "Sort"),
        ("list.bullet.rectangle", "Lists"),
        ("chart.bar.fill", "Stats"),
        ("gearshape.fill", "Settings")
    ]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(tabs.enumerated()), id: \.offset) { index, tab in
                Button {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                        selectedTab = index
                    }
                } label: {
                    VStack(spacing: 4) {
                        ZStack {
                            if selectedTab == index {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Color.pfPrimary.opacity(0.15))
                                    .frame(width: 44, height: 32)
                            }
                            Image(systemName: tab.icon)
                                .font(.system(size: 20))
                                .foregroundColor(selectedTab == index ? .pfPrimary : .pfTextMuted)
                                .scaleEffect(selectedTab == index ? 1.1 : 1.0)
                        }
                        Text(tab.label)
                            .font(PFFont.caption(10))
                            .foregroundColor(selectedTab == index ? .pfPrimary : .pfTextMuted)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 12)
        .padding(.bottom, 28)
        .background(
            ZStack {
                Color.pfSurface
                    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(Color.pfPrimary.opacity(0.15), lineWidth: 1)
            }
        )
        .shadow(color: Color.black.opacity(0.4), radius: 20, y: -4)
        .padding(.horizontal, 16)
        .padding(.bottom, 4)
    }
}

// MARK: - Dashboard View

struct DashboardView: View {
    @EnvironmentObject var dataStore: DataStore
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var appState: AppState
    @State private var showQuickAdd = false
    @State private var quickAddText = ""
    @State private var greeting = "Good morning"

    var body: some View {
        ZStack {
            LinearGradient.pfDarkGradient.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    // Header
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(greeting)
                                .font(PFFont.body())
                                .foregroundColor(.pfTextSecondary)
                            Text(authViewModel.currentUser.displayName.isEmpty ? "Sorter" : authViewModel.currentUser.displayName)
                                .font(PFFont.title(26))
                                .foregroundColor(.pfTextPrimary)
                        }
                        Spacer()
                        // Avatar
                        ZStack {
                            Circle()
                                .fill(authViewModel.currentUser.avatarColor)
                                .frame(width: 46, height: 46)
                            Text(authViewModel.currentUser.initials.isEmpty ? "U" : authViewModel.currentUser.initials)
                                .font(PFFont.headline(16))
                                .foregroundColor(.white)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)

                    // Quick stats row
                    HStack(spacing: 12) {
                        QuickStatCard(
                            value: "\(dataStore.unsortedItems.count)",
                            label: "To Sort",
                            icon: "tray.fill",
                            color: .pfPrimary
                        )
                        QuickStatCard(
                            value: "\(dataStore.stats.totalSorted)",
                            label: "Sorted",
                            icon: "checkmark.circle.fill",
                            color: .pfTertiary
                        )
                        QuickStatCard(
                            value: "\(dataStore.lists.count)",
                            label: "Lists",
                            icon: "list.bullet",
                            color: .pfSecondary
                        )
                    }
                    .padding(.horizontal, 20)

                    // Quick Add
                    PFCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Quick Add")
                                .font(PFFont.headline())
                                .foregroundColor(.pfTextPrimary)

                            HStack(spacing: 10) {
                                Image(systemName: "plus.circle.fill")
                                    .foregroundColor(.pfPrimary)
                                TextField("Add item to sort…", text: $quickAddText)
                                    .font(PFFont.body())
                                    .foregroundColor(.pfTextPrimary)
                                    .submitLabel(.done)
                                    .onSubmit { quickAddItem() }

                                if !quickAddText.isEmpty {
                                    Button { quickAddItem() } label: {
                                        Image(systemName: "arrow.up.circle.fill")
                                            .font(.system(size: 24))
                                            .foregroundColor(.pfPrimary)
                                    }
                                }
                            }
                            .padding(12)
                            .background(Color.pfBackground.opacity(0.5))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                    .padding(.horizontal, 20)

                    // Today's unsorted
                    if !dataStore.unsortedItems.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("Inbox")
                                    .font(PFFont.headline())
                                    .foregroundColor(.pfTextPrimary)
                                Spacer()
                                Text("\(dataStore.unsortedItems.count) items")
                                    .font(PFFont.caption())
                                    .foregroundColor(.pfTextSecondary)
                            }

                            ForEach(dataStore.unsortedItems.prefix(5)) { item in
                                DashboardItemRow(item: item) {
                                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                                        dataStore.unsortedItems.removeAll { $0.id == item.id }
                                        dataStore.saveAll()
                                    }
                                    appState.triggerHaptic(.light)
                                }
                            }

                            if dataStore.unsortedItems.count > 5 {
                                Text("+ \(dataStore.unsortedItems.count - 5) more items")
                                    .font(PFFont.caption())
                                    .foregroundColor(.pfTextMuted)
                                    .frame(maxWidth: .infinity, alignment: .center)
                            }
                        }
                        .padding(.horizontal, 20)
                    }

                    // Recent Lists
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Recent Lists")
                                .font(PFFont.headline())
                                .foregroundColor(.pfTextPrimary)
                            Spacer()
                        }

                        if dataStore.lists.isEmpty {
                            PFEmptyState(icon: "list.bullet", title: "No lists yet", subtitle: "Create a list to get started")
                        } else {
                            ForEach(dataStore.lists.prefix(3)) { list in
                                DashboardListRow(list: list)
                            }
                        }
                    }
                    .padding(.horizontal, 20)

                    Spacer().frame(height: 100)
                }
            }
        }
        .onAppear { updateGreeting() }
    }

    private func quickAddItem() {
        guard !quickAddText.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        let item = CardItem(title: quickAddText.trimmingCharacters(in: .whitespaces))
        dataStore.addUnsortedItem(item)
        quickAddText = ""
        appState.triggerHaptic(.light)
    }

    private func updateGreeting() {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: greeting = "Good morning"
        case 12..<17: greeting = "Good afternoon"
        case 17..<22: greeting = "Good evening"
        default: greeting = "Good night"
        }
    }
}

// MARK: - Dashboard Components

struct QuickStatCard: View {
    let value: String
    let label: String
    let icon: String
    let color: Color

    @State private var appeared = false

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(color)
            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundColor(.pfTextPrimary)
            Text(label)
                .font(PFFont.caption(10))
                .foregroundColor(.pfTextSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(color.opacity(0.2), lineWidth: 1)
        )
        .scaleEffect(appeared ? 1.0 : 0.8)
        .opacity(appeared ? 1.0 : 0)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                appeared = true
            }
        }
    }
}

struct DashboardItemRow: View {
    let item: CardItem
    var onComplete: () -> Void

    @State private var offset: CGFloat = 0

    var body: some View {
        HStack(spacing: 12) {
            Button { onComplete() } label: {
                Circle()
                    .stroke(item.priority.color, lineWidth: 2)
                    .frame(width: 22, height: 22)
                    .overlay(
                        item.isCompleted ?
                            Image(systemName: "checkmark").font(.system(size: 10, weight: .bold)).foregroundColor(item.priority.color) : nil
                    )
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(PFFont.body())
                    .foregroundColor(.pfTextPrimary)
                    .strikethrough(item.isCompleted)
                if !item.note.isEmpty {
                    Text(item.note)
                        .font(PFFont.caption())
                        .foregroundColor(.pfTextMuted)
                }
            }
            Spacer()
            if item.priority != .none {
                PFTag(title: item.priority.label, color: item.priority.color)
            }
        }
        .padding(14)
        .background(Color.pfCard)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .offset(x: offset)
    }
}

struct DashboardListRow: View {
    let list: SmartList

    var completedCount: Int { list.items.filter { $0.isCompleted }.count }
    var progress: Double {
        guard !list.items.isEmpty else { return 0 }
        return Double(completedCount) / Double(list.items.count)
    }

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(list.color.opacity(0.15))
                    .frame(width: 44, height: 44)
                Image(systemName: list.icon)
                    .font(.system(size: 18))
                    .foregroundColor(list.color)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(list.name)
                    .font(PFFont.body())
                    .foregroundColor(.pfTextPrimary)
                Text("\(list.items.count) items · \(completedCount) done")
                    .font(PFFont.caption())
                    .foregroundColor(.pfTextSecondary)

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.pfTextMuted.opacity(0.2))
                            .frame(height: 4)
                        Capsule()
                            .fill(list.color)
                            .frame(width: geo.size.width * progress, height: 4)
                    }
                }
                .frame(height: 4)
            }
        }
        .padding(14)
        .background(Color.pfCard)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
