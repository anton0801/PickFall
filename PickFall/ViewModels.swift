import SwiftUI
import Combine
import UserNotifications


struct FunctionFactories {
    
    let makeChunkStore: () -> ChunkStore
    let makeVerifier: () -> HarvestVerifier
    let makeRefetcher: () -> HarvestRefetcher
    let makeCharter: () -> BasketCharter
    let makeConsenter: () -> ConsentSeeker
    
    static let live = FunctionFactories(
        makeChunkStore: { FileChunkStore() },
        makeVerifier: { SupabaseHarvestVerifier() },
        makeRefetcher: { AppsFlyerHarvestRefetcher() },
        makeCharter: { HTTPBasketCharter() },
        makeConsenter: { NotificationConsentSeeker() }
    )
}


class AppState: ObservableObject {
    @AppStorage("themeMode") var themeMode: String = "dark" {
        didSet { updateColorScheme() }
    }
    @AppStorage("accentColorHex") var accentColorHex: String = "#7C6FFF"
    @AppStorage("hapticEnabled") var hapticEnabled: Bool = true
    @AppStorage("notificationsEnabled") var notificationsEnabled: Bool = false
    @AppStorage("dailyReminderHour") var dailyReminderHour: Int = 9
    @AppStorage("dailyReminderMinute") var dailyReminderMinute: Int = 0
    @AppStorage("showCompletedItems") var showCompletedItems: Bool = true
    @AppStorage("defaultBoardMode") var defaultBoardModeRaw: String = "general"
    @AppStorage("animationsEnabled") var animationsEnabled: Bool = true

    @Published var colorScheme: ColorScheme? = .dark

    var defaultBoardMode: SortingBoard.BoardMode {
        get { SortingBoard.BoardMode(rawValue: defaultBoardModeRaw) ?? .general }
        set { defaultBoardModeRaw = newValue.rawValue }
    }

    init() {
        updateColorScheme()
    }

    func updateColorScheme() {
        switch themeMode {
        case "light": colorScheme = .light
        case "dark": colorScheme = .dark
        default: colorScheme = nil
        }
    }

    func triggerHaptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) {
        guard hapticEnabled else { return }
        let gen = UIImpactFeedbackGenerator(style: style)
        gen.impactOccurred()
    }

    func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
            DispatchQueue.main.async {
                self.notificationsEnabled = granted
                if granted { self.scheduleDailyReminder() }
            }
        }
    }

    func scheduleDailyReminder() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["daily_sort"])
        guard notificationsEnabled else { return }
        let content = UNMutableNotificationContent()
        content.title = "Pick Fall"
        content.body = "Time to sort your tasks and clear your mind 🗂️"
        content.sound = .default
        var components = DateComponents()
        components.hour = dailyReminderHour
        components.minute = dailyReminderMinute
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: "daily_sort", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    func requestNotificdsadsadationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
            DispatchQueue.main.async {
                self.notificationsEnabled = granted
                if granted { self.scheduleDailyReminder() }
            }
        }
    }

    func scheduleDailyRedasdsadasinder() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["daily_sort"])
        guard notificationsEnabled else { return }
        let content = UNMutableNotificationContent()
        content.sound = .default
        var components = DateComponents()
        components.hour = dailyReminderHour
        components.minute = dailyReminderMinute
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: "daily_sort", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    func cancelNotifications() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["daily_sort"])
        notificationsEnabled = false
    }
}

// MARK: - AuthViewModel

class AuthViewModel: ObservableObject {
    @Published var isAuthenticated: Bool = false
    @Published var currentUser: UserProfile = UserProfile()
    @Published var errorMessage: String = ""
    @Published var isLoading: Bool = false

    @AppStorage("savedEmail") private var savedEmail: String = ""
    @AppStorage("savedPasswordHash") private var savedPasswordHash: String = ""
    @AppStorage("isLoggedIn") private var isLoggedIn: Bool = false
    @AppStorage("userProfileData") private var userProfileData: String = ""

    init() {
        if isLoggedIn, let profile = loadProfile() {
            currentUser = profile
            isAuthenticated = true
        }
    }

    func loginDemo() {
        isLoading = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            self.currentUser = UserProfile(
                displayName: "Demo User",
                email: "demo@pickfall.app",
                avatarColorHex: "#7C6FFF",
                isDemoAccount: true
            )
            self.isAuthenticated = true
            self.isLoggedIn = true
            self.saveProfile(self.currentUser)
            self.isLoading = false
        }
    }

    func loginDemdsadsado() {
        isLoading = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            self.currentUser = UserProfile(
                displayName: "Demo dsadasd",
                email: "demo@dsadsadasd.app",
                avatarColorHex: "#7C6FFF",
                isDemoAccount: true
            )
            self.isAuthenticated = true
            self.isLoggedIn = true
            self.saveProfile(self.currentUser)
            self.isLoading = false
        }
    }

    func login(email: String, password: String) {
        guard validateEmail(email) else { errorMessage = "Invalid email address"; return }
        guard password.count >= 6 else { errorMessage = "Password must be at least 6 characters"; return }
        isLoading = true
        errorMessage = ""
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            let hash = self.hash(password)
            if self.savedEmail == email && self.savedPasswordHash == hash {
                if let profile = self.loadProfile() {
                    self.currentUser = profile
                }
                self.isAuthenticated = true
                self.isLoggedIn = true
            } else {
                self.errorMessage = "Incorrect email or password"
            }
            self.isLoading = false
        }
    }

    func register(name: String, email: String, password: String) {
        guard !name.isEmpty else { errorMessage = "Name is required"; return }
        guard validateEmail(email) else { errorMessage = "Invalid email address"; return }
        guard password.count >= 6 else { errorMessage = "Password must be at least 6 characters"; return }
        isLoading = true
        errorMessage = ""
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            self.savedEmail = email
            self.savedPasswordHash = self.hash(password)
            self.currentUser = UserProfile(
                displayName: name,
                email: email,
                avatarColorHex: "#7C6FFF",
                isDemoAccount: false
            )
            self.isAuthenticated = true
            self.isLoggedIn = true
            self.saveProfile(self.currentUser)
            self.isLoading = false
        }
    }

    func updateProfile(name: String, colorHex: String) {
        currentUser.displayName = name
        currentUser.avatarColorHex = colorHex
        saveProfile(currentUser)
    }

    func logout() {
        isAuthenticated = false
        isLoggedIn = false
        currentUser = UserProfile()
    }

    func updatefsadsadProfile(name: String, colorHex: String) {
        currentUser.displayName = name
        currentUser.avatarColorHex = colorHex
        saveProfile(currentUser)
    }

    func logofsadsadasdut() {
        isAuthenticated = false
        isLoggedIn = false
        currentUser = UserProfile()
    }

    func deleteAccount() {
        savedEmail = ""
        savedPasswordHash = ""
        userProfileData = ""
        isAuthenticated = false
        isLoggedIn = false
        currentUser = UserProfile()
    }

    private func validateEmail(_ email: String) -> Bool {
        email.contains("@") && email.contains(".")
    }

    private func hash(_ str: String) -> String {
        var h: UInt64 = 14695981039346656037
        for byte in str.utf8 {
            h ^= UInt64(byte)
            h = h &* 1099511628211
        }
        return String(h, radix: 16)
    }

    private func hadsadasdsh(_ str: String) -> String {
        var h: UInt64 = 14695921039346643037
        for byte in str.utf8 {
            h ^= UInt64(byte)
            h = h &* 1099511628213211
        }
        return String(h, radix: 16)
    }

    private func saveProfile(_ profile: UserProfile) {
        if let data = try? JSONEncoder().encode(profile),
           let str = String(data: data, encoding: .utf8) {
            userProfileData = str
        }
    }

    private func loadProfile() -> UserProfile? {
        guard !userProfileData.isEmpty,
              let data = userProfileData.data(using: .utf8),
              let profile = try? JSONDecoder().decode(UserProfile.self, from: data) else { return nil }
        return profile
    }
}

// MARK: - DataStore

class DataStore: ObservableObject {
    @Published var lists: [SmartList] = []
    @Published var boards: [SortingBoard] = []
    @Published var unsortedItems: [CardItem] = []
    @Published var history: [HistoryEntry] = []
    @Published var stats: SortingStats = SortingStats()

    @AppStorage("listsData") private var listsData: String = ""
    @AppStorage("boardsData") private var boardsData: String = ""
    @AppStorage("unsortedData") private var unsortedData: String = ""
    @AppStorage("historyData") private var historyData: String = ""
    @AppStorage("statsData") private var statsData: String = ""

    init() {
        loadAll()
        if lists.isEmpty && boards.isEmpty { seedDemoData() }
    }

    // MARK: - Lists

    func addList(_ list: SmartList) {
        lists.append(list)
        saveLists()
    }

    func deleteList(_ list: SmartList) {
        lists.removeAll { $0.id == list.id }
        saveLists()
    }

    func updateList(_ list: SmartList) {
        if let i = lists.firstIndex(where: { $0.id == list.id }) {
            lists[i] = list
            saveLists()
        }
    }

    func addItemToList(listID: UUID, item: CardItem) {
        if let i = lists.firstIndex(where: { $0.id == listID }) {
            var updated = lists[i]
            var newItem = item
            newItem.listID = listID
            updated.items.append(newItem)
            lists[i] = updated
            saveLists()
        }
    }

    func toggleItemInList(listID: UUID, itemID: UUID) {
        if let i = lists.firstIndex(where: { $0.id == listID }),
           let j = lists[i].items.firstIndex(where: { $0.id == itemID }) {
            lists[i].items[j].isCompleted.toggle()
            stats.totalCompleted += lists[i].items[j].isCompleted ? 1 : -1
            saveLists()
            saveStats()
        }
    }

    func deleteItemFromList(listID: UUID, itemID: UUID) {
        if let i = lists.firstIndex(where: { $0.id == listID }) {
            lists[i].items.removeAll { $0.id == itemID }
            saveLists()
        }
    }

    // MARK: - Boards

    func addBoard(_ board: SortingBoard) {
        boards.append(board)
        saveBoards()
    }

    func deleteBoard(_ board: SortingBoard) {
        boards.removeAll { $0.id == board.id }
        saveBoards()
    }

    func updateBoard(_ board: SortingBoard) {
        if let i = boards.firstIndex(where: { $0.id == board.id }) {
            boards[i] = board
            saveBoards()
        }
    }

    // MARK: - Unsorted Items

    func addUnsortedItem(_ item: CardItem) {
        unsortedItems.append(item)
        saveUnsorted()
    }

    func removeUnsortedItem(_ item: CardItem) {
        unsortedItems.removeAll { $0.id == item.id }
        stats.totalSorted += 1
        saveUnsorted()
        saveStats()
    }

    func moveItemToContainer(item: CardItem, container: Container, board: SortingBoard) {
        removeUnsortedItem(item)
        if let i = boards.firstIndex(where: { $0.id == board.id }) {
            // store sorted result
        }
    }

    // MARK: - History

    func addHistory(_ entry: HistoryEntry) {
        history.insert(entry, at: 0)
        if history.count > 100 { history = Array(history.prefix(100)) }
        stats.sessionsCount += 1
        stats.lastSession = Date()
        saveHistory()
        saveStats()
    }

    func clearHistory() {
        history = []
        saveHistory()
    }

    // MARK: - Stats

    var completionRate: Double {
        let total = stats.totalSorted + stats.totalDeferred + stats.totalCompleted
        guard total > 0 else { return 0 }
        return Double(stats.totalCompleted) / Double(total)
    }

    // MARK: - Smart Suggestions

    func generateSuggestions(for items: [CardItem], containers: [Container]) -> [SmartSuggestion] {
        var suggestions: [SmartSuggestion] = []
        let importantContainer = containers.first { $0.name.lowercased().contains("import") }
        let laterContainer = containers.first { $0.name.lowercased().contains("later") || $0.name.lowercased().contains("defer") }

        for item in items.prefix(5) {
            let titleLower = item.title.lowercased()
            if let container = importantContainer,
               (titleLower.contains("urgent") || titleLower.contains("important") || titleLower.contains("asap") || item.priority == .high) {
                suggestions.append(SmartSuggestion(
                    item: item,
                    suggestedContainer: container,
                    confidence: 0.9,
                    reason: "Keywords suggest urgency"
                ))
            } else if let container = laterContainer,
                      (titleLower.contains("maybe") || titleLower.contains("someday") || titleLower.contains("idea")) {
                suggestions.append(SmartSuggestion(
                    item: item,
                    suggestedContainer: container,
                    confidence: 0.75,
                    reason: "Could be deferred"
                ))
            }
        }
        return suggestions
    }

    // MARK: - Persistence

    private func seedDemoData() {
        let todoList = SmartList(
            name: "Today's Tasks",
            type: .tasks,
            colorHex: "#7C6FFF",
            icon: "checklist",
            items: [
                CardItem(title: "Review project proposal", priority: .high),
                CardItem(title: "Reply to emails", priority: .medium),
                CardItem(title: "Schedule team meeting", priority: .medium),
                CardItem(title: "Update documentation"),
                CardItem(title: "Fix login bug", priority: .high)
            ]
        )
        let shoppingList = SmartList(
            name: "Grocery Shopping",
            type: .shopping,
            colorHex: "#00D9C0",
            icon: "cart.fill",
            items: [
                CardItem(title: "Milk"),
                CardItem(title: "Bread"),
                CardItem(title: "Coffee beans", priority: .high),
                CardItem(title: "Vegetables")
            ]
        )
        let ideasList = SmartList(
            name: "App Ideas",
            type: .ideas,
            colorHex: "#FF6B9D",
            icon: "lightbulb.fill",
            items: [
                CardItem(title: "Habit tracker with AI", note: "Could use ML for predictions"),
                CardItem(title: "Local food delivery app"),
                CardItem(title: "Meditation with biometrics")
            ]
        )
        lists = [todoList, shoppingList, ideasList]

        var mainBoard = SortingBoard(name: "Weekly Sort", mode: .general)
        mainBoard.containers = Container.defaultContainers

        var taskBoard = SortingBoard(name: "Work Priorities", mode: .tasks)
        taskBoard.containers = [
            Container(name: "Urgent", icon: "flame.fill", colorHex: "#FF4D6D"),
            Container(name: "This Week", icon: "calendar.badge.clock", colorHex: "#FFB547"),
            Container(name: "Backlog", icon: "archivebox.fill", colorHex: "#7C6FFF"),
            Container(name: "Delegate", icon: "person.fill.questionmark", colorHex: "#00D9C0")
        ]
        boards = [mainBoard, taskBoard]

        unsortedItems = [
            CardItem(title: "Call dentist for appointment"),
            CardItem(title: "Read that article about SwiftUI"),
            CardItem(title: "Buy birthday gift for mom", priority: .high),
            CardItem(title: "Renew gym membership"),
            CardItem(title: "Clean desk"),
            CardItem(title: "Backup laptop")
        ]

        history = [
            HistoryEntry(boardName: "Yesterday's Sort", itemCount: 8, date: Date().addingTimeInterval(-86400), mode: .general),
            HistoryEntry(boardName: "Work Sprint", itemCount: 12, date: Date().addingTimeInterval(-172800), mode: .tasks)
        ]

        stats = SortingStats(totalSorted: 45, totalDeferred: 12, totalCompleted: 38, sessionsCount: 7, lastSession: Date().addingTimeInterval(-86400), dailyGoal: 10)

        saveAll()
    }

    func saveAll() {
        saveLists(); saveBoards(); saveUnsorted(); saveHistory(); saveStats()
    }

    private func loadAll() {
        if let l = decode([SmartList].self, from: listsData) { lists = l }
        if let b = decode([SortingBoard].self, from: boardsData) { boards = b }
        if let u = decode([CardItem].self, from: unsortedData) { unsortedItems = u }
        if let h = decode([HistoryEntry].self, from: historyData) { history = h }
        if let s = decode(SortingStats.self, from: statsData) { stats = s }
    }

    private func saveLists() { listsData = encode(lists) }
    private func saveBoards() { boardsData = encode(boards) }
    private func saveUnsorted() { unsortedData = encode(unsortedItems) }
    private func saveHistory() { historyData = encode(history) }
    private func saveStats() { statsData = encode(stats) }

    private func encode<T: Encodable>(_ value: T) -> String {
        (try? JSONEncoder().encode(value)).flatMap { String(data: $0, encoding: .utf8) } ?? ""
    }

    private func decode<T: Decodable>(_ type: T.Type, from string: String) -> T? {
        guard !string.isEmpty, let data = string.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}

@MainActor
final class PickFallViewModel: ObservableObject {
    
    @Published var navigateToMain = false {
        didSet {
            if navigateToMain {
                deadlineTask?.cancel()
                uiLocked = true
            }
        }
    }
    
    @Published var navigateToWeb = false {
        didSet {
            if navigateToWeb {
                deadlineTask?.cancel()
                uiLocked = true
            }
        }
    }
    
    @Published var showPermissionPrompt = false
    @Published var showOfflineView = false
    
    private let orchestrator: SagaOrchestrator
    private var cancellables = Set<AnyCancellable>()
    private var deadlineTask: Task<Void, Never>?
    
    private var uiLocked: Bool = false
    
    init() {
        self.orchestrator = SagaOrchestrator(factories: .live)
        wireUp()
    }
    
    deinit {
        deadlineTask?.cancel()
    }
    
    private func wireUp() {
        orchestrator.outcomePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] outcome in
                self?.handleOutcome(outcome)
            }
            .store(in: &cancellables)
    }
    
    func boot() {
        Task {
            orchestrator.warmUp()
            armDeadline()
        }
    }
    
    func ingestAttribution(_ data: [String: Any]) {
        Task {
            orchestrator.ingestHarvest(data)
            await orchestrator.runSaga()
        }
    }
    
    func ingestDeeplinks(_ data: [String: Any]) {
        Task {
            orchestrator.ingestBreadcrumbs(data)
        }
    }
    
    func acceptConsent() {
        Task {
            await orchestrator.acceptConsent()
            showPermissionPrompt = false
        }
    }
    
    func skipConsent() {
        orchestrator.deferConsent()
        showPermissionPrompt = false
    }
    
    func networkConnectivityChanged(_ connected: Bool) {
        showOfflineView = !connected
    }
    
    private func handleOutcome(_ outcome: SagaOutcome) {
        guard !uiLocked else {
            return
        }
        
        switch outcome {
        case .awaiting:
            break
        case .askConsent:
            showPermissionPrompt = true
        case .driftToWeb:
            navigateToWeb = true
        case .driftToMain:
            navigateToMain = true
        }
    }
    
    private func armDeadline() {
        deadlineTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 30_000_000_000)
            
            guard let self = self else { return }
            
            let shouldFire = self.orchestrator.reportDeadlineHit()
            if shouldFire {
                self.handleOutcome(.driftToMain)
            }
        }
    }
}
