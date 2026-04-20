import SwiftUI

// MARK: - Sorting Board List View

struct SortingBoardListView: View {
    @EnvironmentObject var dataStore: DataStore
    @EnvironmentObject var appState: AppState
    @State private var showCreateBoard = false
    @State private var selectedBoard: SortingBoard? = nil

    var body: some View {
        ZStack {
            LinearGradient.pfDarkGradient.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Text("Sorting Boards")
                        .font(PFFont.title(24))
                        .foregroundColor(.pfTextPrimary)
                    Spacer()
                    Button { showCreateBoard = true } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 18, weight: .semibold))
                    }
                    .buttonStyle(PFIconButtonStyle())
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 16)

                if dataStore.boards.isEmpty {
                    Spacer()
                    PFEmptyState(
                        icon: "square.stack.3d.up",
                        title: "No Boards Yet",
                        subtitle: "Create a sorting board to start organizing"
                    )
                    Spacer()
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 14) {
                            ForEach(dataStore.boards) { board in
                                BoardCard(board: board) {
                                    selectedBoard = board
                                } onDelete: {
                                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                                        dataStore.deleteBoard(board)
                                    }
                                    appState.triggerHaptic()
                                }
                            }
                            Spacer().frame(height: 100)
                        }
                        .padding(.horizontal, 20)
                    }
                }
            }
        }
        .sheet(isPresented: $showCreateBoard) {
            CreateBoardView()
                .environmentObject(dataStore)
                .environmentObject(appState)
        }
        .fullScreenCover(item: $selectedBoard) { board in
            SortingBoardView(board: board)
                .environmentObject(dataStore)
                .environmentObject(appState)
        }
    }
}

// MARK: - Board Card

struct BoardCard: View {
    let board: SortingBoard
    var onTap: () -> Void
    var onDelete: () -> Void
    @State private var appeared = false

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(board.mode.color.opacity(0.15))
                        .frame(width: 52, height: 52)
                    Image(systemName: board.mode.icon)
                        .font(.system(size: 22))
                        .foregroundColor(board.mode.color)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(board.name)
                        .font(PFFont.headline())
                        .foregroundColor(.pfTextPrimary)
                    Text("\(board.mode.rawValue) · \(board.containers.count) containers")
                        .font(PFFont.caption())
                        .foregroundColor(.pfTextSecondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 14))
                    .foregroundColor(.pfTextMuted)
            }
            .padding(16)
            .background(LinearGradient.pfCardGradient)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(board.mode.color.opacity(0.2), lineWidth: 1)
            )
        }
        .scalePress()
        .contextMenu {
            Button(role: .destructive) { onDelete() } label: {
                Label("Delete Board", systemImage: "trash")
            }
        }
        .scaleEffect(appeared ? 1.0 : 0.9)
        .opacity(appeared ? 1.0 : 0)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                appeared = true
            }
        }
    }
}

// MARK: - Container Frame Preference Key (for hit-testing drag drop)

struct ContainerFrame: Equatable {
    let id: UUID
    let frame: CGRect
}

struct ContainerFrameKey: PreferenceKey {
    static var defaultValue: [ContainerFrame] = []
    static func reduce(value: inout [ContainerFrame], nextValue: () -> [ContainerFrame]) {
        value.append(contentsOf: nextValue())
    }
}

// MARK: - Sorting Board View

struct SortingBoardView: View {
    let board: SortingBoard
    @EnvironmentObject var dataStore: DataStore
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    // VM has no-arg init, seeded via onAppear with the real dataStore
    @StateObject private var vm = SortingBoardViewModel()

    @State private var draggingItem: CardItem? = nil
    @State private var containerFrames: [ContainerFrame] = []
    @State private var highlightedContainerID: UUID? = nil
    @State private var showComplete = false
    @State private var showSuggestions = false

    var unsortedItems: [CardItem] {
        vm.unsortedItems.filter { vm.placements[$0.id] == nil }
    }

    var body: some View {
        ZStack {
            LinearGradient.pfDarkGradient.ignoresSafeArea()

            VStack(spacing: 0) {
                // ── Header ───────────────────────────────────────────────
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
                    VStack(spacing: 2) {
                        Text(board.name)
                            .font(PFFont.headline())
                            .foregroundColor(.pfTextPrimary)
                        Text("\(vm.sortedCount) of \(vm.totalCount) sorted")
                            .font(PFFont.caption())
                            .foregroundColor(.pfTextSecondary)
                    }
                    Spacer()
                    HStack(spacing: 8) {
                        if !vm.suggestions.isEmpty {
                            Button {
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                    showSuggestions.toggle()
                                }
                                appState.triggerHaptic(.light)
                            } label: {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 16))
                                    .foregroundColor(.pfAmber)
                                    .padding(10)
                                    .background(Color.pfAmber.opacity(0.15))
                                    .clipShape(Circle())
                            }
                        }
                        Button {
                            vm.undoLastPlacement()
                            appState.triggerHaptic(.light)
                        } label: {
                            Image(systemName: "arrow.uturn.backward")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.pfTextSecondary)
                                .padding(10)
                                .background(Color.pfCard)
                                .clipShape(Circle())
                        }
                        .disabled(vm.placements.isEmpty)
                        .opacity(vm.placements.isEmpty ? 0.4 : 1)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)

                // ── Progress bar ─────────────────────────────────────────
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.pfTextMuted.opacity(0.2)).frame(height: 4)
                        Capsule()
                            .fill(LinearGradient.pfPrimaryGradient)
                            .frame(
                                width: vm.totalCount > 0
                                    ? geo.size.width * min(1.0, Double(vm.sortedCount) / Double(vm.totalCount))
                                    : 0,
                                height: 4
                            )
                            .animation(.spring(response: 0.5, dampingFraction: 0.7), value: vm.sortedCount)
                    }
                }
                .frame(height: 4)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)

                // ── Suggestions panel ────────────────────────────────────
                if showSuggestions && !vm.suggestions.isEmpty {
                    SuggestionsPanel(suggestions: vm.suggestions) { suggestion in
                        vm.placeItem(suggestion.item, in: suggestion.suggestedContainer, dataStore: dataStore)
                        appState.triggerHaptic()
                        checkComplete()
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                }

                // ── Main content ─────────────────────────────────────────
                if unsortedItems.isEmpty {
                    Spacer()
                    VStack(spacing: 20) {
                        Image(systemName: "tray.full.fill")
                            .font(.system(size: 44))
                            .foregroundStyle(LinearGradient.pfPrimaryGradient)
                        Text("All items sorted!")
                            .font(PFFont.headline())
                            .foregroundColor(.pfTextPrimary)
                        Button("Finish Session") { finishSession() }
                            .buttonStyle(PFPrimaryButtonStyle())
                            .padding(.horizontal, 60)
                    }
                    Spacer()
                } else {
                    // Cards row
                    Text("Drag a card into a container")
                        .font(PFFont.caption(11))
                        .foregroundColor(.pfTextMuted)
                        .padding(.bottom, 2)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(unsortedItems) { item in
                                DraggableCardView(
                                    item: item,
                                    isBeingDragged: draggingItem?.id == item.id
                                ) { globalLocation in
                                    draggingItem = item
                                    highlightedContainerID = containerFrames
                                        .first { $0.frame.contains(globalLocation) }?.id
                                } onDragEnd: { globalLocation in
                                    if let item = draggingItem,
                                       let hit = containerFrames.first(where: { $0.frame.contains(globalLocation) }),
                                       let container = board.containers.first(where: { $0.id == hit.id }) {
                                        vm.placeItem(item, in: container, dataStore: dataStore)
                                        appState.triggerHaptic()
                                        checkComplete()
                                    }
                                    draggingItem = nil
                                    highlightedContainerID = nil
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 8)
                    }
                    .frame(height: 165)

                    Text("or tap a container to place the top card")
                        .font(PFFont.caption(11))
                        .foregroundColor(.pfTextMuted)
                        .padding(.vertical, 2)

                    // Containers grid
                    ScrollView(showsIndicators: false) {
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            ForEach(board.containers) { container in
                                ContainerDropView(
                                    container: container,
                                    placedItems: vm.unsortedItems.filter { vm.placements[$0.id] == container.id },
                                    isHighlighted: highlightedContainerID == container.id
                                ) {
                                    // Tap-to-place: places top unsorted card
                                    if let item = unsortedItems.first {
                                        vm.placeItem(item, in: container, dataStore: dataStore)
                                        appState.triggerHaptic()
                                        checkComplete()
                                    }
                                }
                                .background(
                                    GeometryReader { geo in
                                        Color.clear.preference(
                                            key: ContainerFrameKey.self,
                                            value: [ContainerFrame(id: container.id, frame: geo.frame(in: .global))]
                                        )
                                    }
                                )
                            }
                        }
                        .padding(.horizontal, 20)
                        .onPreferenceChange(ContainerFrameKey.self) { frames in
                            containerFrames = frames
                        }
                        Spacer().frame(height: 100)
                    }
                }
            }
        }
        .onAppear {
            vm.setup(board: board, dataStore: dataStore)
        }
        .sheet(isPresented: $showComplete) {
            SortCompleteView(sortedCount: vm.sortedCount) {
                dismiss()
            }
        }
    }

    private func checkComplete() {
        let remaining = vm.unsortedItems.filter { vm.placements[$0.id] == nil }
        if remaining.isEmpty {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                showComplete = true
            }
        }
    }

    private func finishSession() {
        let entry = HistoryEntry(boardName: board.name, itemCount: vm.sortedCount, mode: board.mode)
        dataStore.addHistory(entry)
        dismiss()
    }
}

// MARK: - SortingBoardViewModel

class SortingBoardViewModel: ObservableObject {
    @Published var unsortedItems: [CardItem] = []
    @Published var placements: [UUID: UUID] = [:]   // itemID → containerID
    @Published var suggestions: [SmartSuggestion] = []

    private var board: SortingBoard = SortingBoard(name: "", mode: .general)

    var sortedCount: Int { placements.count }
    var totalCount: Int { unsortedItems.count }

    /// Called from SortingBoardView.onAppear with the real injected DataStore
    func setup(board: SortingBoard, dataStore: DataStore) {
        self.board = board
        self.unsortedItems = dataStore.unsortedItems
        regenerateSuggestions(dataStore: dataStore)
    }

    func placeItem(_ item: CardItem, in container: Container, dataStore: DataStore) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            placements[item.id] = container.id
        }
        // Persist removal in dataStore
        dataStore.unsortedItems.removeAll { $0.id == item.id }
        dataStore.stats.totalSorted += 1
        dataStore.saveAll()
        regenerateSuggestions(dataStore: dataStore)
    }

    func undoLastPlacement() {
        guard let lastID = Array(placements.keys).last else { return }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            placements.removeValue(forKey: lastID)
        }
    }

    private func regenerateSuggestions(dataStore: DataStore) {
        let remaining = unsortedItems.filter { placements[$0.id] == nil }
        suggestions = dataStore.generateSuggestions(for: remaining, containers: board.containers)
    }
}

// MARK: - Draggable Card View

struct DraggableCardView: View {
    let item: CardItem
    let isBeingDragged: Bool
    var onDragChanged: (CGPoint) -> Void
    var onDragEnd: (CGPoint) -> Void

    @State private var offset: CGSize = .zero
    @State private var isDraggingLocal = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(LinearGradient(
                    colors: [Color.pfCard, Color.pfElevated],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
                .shadow(
                    color: isDraggingLocal ? Color.pfPrimary.opacity(0.45) : Color.black.opacity(0.3),
                    radius: isDraggingLocal ? 22 : 8,
                    y: isDraggingLocal ? 10 : 3
                )

            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(
                    isDraggingLocal ? Color.pfPrimary.opacity(0.7) : Color.pfPrimary.opacity(0.15),
                    lineWidth: 1
                )

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    if item.priority != .none {
                        Circle()
                            .fill(item.priority.color)
                            .frame(width: 8, height: 8)
                        Text(item.priority.label)
                            .font(PFFont.caption(10))
                            .foregroundColor(item.priority.color)
                    }
                    Spacer()
                    Image(systemName: "line.3.horizontal")
                        .font(.system(size: 12))
                        .foregroundColor(.pfTextMuted)
                }
                Text(item.title)
                    .font(PFFont.body())
                    .foregroundColor(.pfTextPrimary)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
                if !item.note.isEmpty {
                    Text(item.note)
                        .font(PFFont.caption())
                        .foregroundColor(.pfTextMuted)
                        .lineLimit(1)
                }
                if let amount = item.amount {
                    Text(String(format: "$%.2f", amount))
                        .font(PFFont.mono())
                        .foregroundColor(.pfAmber)
                }
            }
            .padding(14)
        }
        .frame(width: 160, height: 130)
        .offset(offset)
        .rotationEffect(
            .degrees(isDraggingLocal ? Double(offset.width / 20).clamped(to: -12...12) : 0)
        )
        .scaleEffect(isDraggingLocal ? 1.08 : 1.0)
        .zIndex(isDraggingLocal ? 99 : 0)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isDraggingLocal)
        .gesture(
            DragGesture(coordinateSpace: .global)
                .onChanged { value in
                    offset = value.translation
                    if !isDraggingLocal { isDraggingLocal = true }
                    onDragChanged(value.location)
                }
                .onEnded { value in
                    let endLoc = value.location
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                        offset = .zero
                        isDraggingLocal = false
                    }
                    onDragEnd(endLoc)
                }
        )
    }
}

// MARK: - Container Drop View

struct ContainerDropView: View {
    let container: Container
    let placedItems: [CardItem]
    let isHighlighted: Bool
    var onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(container.color.opacity(isHighlighted ? 0.35 : 0.2))
                            .frame(width: 32, height: 32)
                        Image(systemName: container.icon)
                            .font(.system(size: 14))
                            .foregroundColor(container.color)
                    }
                    Text(container.name)
                        .font(PFFont.headline(13))
                        .foregroundColor(.pfTextPrimary)
                        .lineLimit(1)
                    Spacer()
                    Text("\(placedItems.count)")
                        .font(PFFont.mono(12))
                        .foregroundColor(container.color)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(container.color.opacity(0.15))
                        .clipShape(Capsule())
                }

                if placedItems.isEmpty {
                    VStack(spacing: 4) {
                        Image(systemName: isHighlighted ? "arrow.down.circle.fill" : "arrow.down.circle")
                            .font(.system(size: isHighlighted ? 24 : 20))
                            .foregroundColor(isHighlighted ? container.color : .pfTextMuted)
                        Text(isHighlighted ? "Release!" : "Drop here")
                            .font(PFFont.caption())
                            .foregroundColor(isHighlighted ? container.color : .pfTextMuted)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isHighlighted)
                } else {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(placedItems.prefix(3)) { placed in
                            Text("• \(placed.title)")
                                .font(PFFont.caption(11))
                                .foregroundColor(.pfTextSecondary)
                                .lineLimit(1)
                        }
                        if placedItems.count > 3 {
                            Text("+\(placedItems.count - 3) more")
                                .font(PFFont.caption(10))
                                .foregroundColor(.pfTextMuted)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(minHeight: 52, alignment: .top)
                }
            }
            .padding(14)
            .background(isHighlighted ? container.color.opacity(0.15) : Color.pfCard)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(
                        isHighlighted ? container.color : container.color.opacity(0.2),
                        lineWidth: isHighlighted ? 2 : 1
                    )
            )
            .scaleEffect(isHighlighted ? 1.04 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isHighlighted)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Suggestions Panel

struct SuggestionsPanel: View {
    let suggestions: [SmartSuggestion]
    var onApply: (SmartSuggestion) -> Void

    var body: some View {
        PFCard(padding: 12) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles").foregroundColor(.pfAmber)
                    Text("Smart Suggestions")
                        .font(PFFont.headline(13))
                        .foregroundColor(.pfTextPrimary)
                }
                ForEach(suggestions) { suggestion in
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(suggestion.item.title)
                                .font(PFFont.body(13))
                                .foregroundColor(.pfTextPrimary)
                                .lineLimit(1)
                            Text("→ \(suggestion.suggestedContainer.name) · \(suggestion.reason)")
                                .font(PFFont.caption(11))
                                .foregroundColor(.pfTextMuted)
                        }
                        Spacer()
                        Button {
                            onApply(suggestion)
                        } label: {
                            Text("Apply")
                                .font(PFFont.caption(11))
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(suggestion.suggestedContainer.color)
                                .clipShape(Capsule())
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Sort Complete View

struct SortCompleteView: View {
    let sortedCount: Int
    var onDismiss: () -> Void
    @State private var scale: CGFloat = 0.5
    @State private var opacity: Double = 0

    var body: some View {
        ZStack {
            Color.pfBackground.ignoresSafeArea()
            VStack(spacing: 28) {
                ZStack {
                    Circle()
                        .fill(Color.pfTertiary.opacity(0.15))
                        .frame(width: 120, height: 120)
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 64))
                        .foregroundColor(.pfTertiary)
                }
                .scaleEffect(scale)
                .shadow(color: Color.pfTertiary.opacity(0.4), radius: 30)

                VStack(spacing: 12) {
                    Text("Session Complete! 🎉")
                        .font(PFFont.title())
                        .foregroundColor(.pfTextPrimary)
                    Text("You sorted \(sortedCount) item\(sortedCount == 1 ? "" : "s")")
                        .font(PFFont.body())
                        .foregroundColor(.pfTextSecondary)
                }

                Button("Done") { onDismiss() }
                    .buttonStyle(PFPrimaryButtonStyle())
                    .padding(.horizontal, 40)
            }
            .opacity(opacity)
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.6)) {
                scale = 1.0
                opacity = 1.0
            }
        }
    }
}

// MARK: - Create Board View

struct CreateBoardView: View {
    @EnvironmentObject var dataStore: DataStore
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    @State private var name = ""
    @State private var selectedMode: SortingBoard.BoardMode = .general
    @State private var containers: [Container] = Container.defaultContainers
    @State private var showAddContainer = false
    @State private var newContainerName = ""
    @State private var newContainerIcon = "folder.fill"
    @State private var newContainerColor = "#7C6FFF"

    let iconOptions = [
        "folder.fill","flame.fill","clock.fill","checkmark.circle.fill","xmark.circle.fill",
        "star.fill","heart.fill","bookmark.fill","tag.fill","flag.fill",
        "cart.fill","lightbulb.fill","dollarsign.circle.fill","person.fill","archivebox.fill"
    ]

    var body: some View {
        NavigationView {
            ZStack {
                Color.pfBackground.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        PFTextField(icon: "square.stack.3d.up", placeholder: "Board name", text: $name)

                        VStack(alignment: .leading, spacing: 10) {
                            Text("Mode")
                                .font(PFFont.headline())
                                .foregroundColor(.pfTextPrimary)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    ForEach(SortingBoard.BoardMode.allCases, id: \.self) { mode in
                                        Button {
                                            selectedMode = mode
                                            appState.triggerHaptic(.light)
                                        } label: {
                                            HStack(spacing: 6) {
                                                Image(systemName: mode.icon).font(.system(size: 13))
                                                Text(mode.rawValue).font(PFFont.caption())
                                            }
                                            .foregroundColor(selectedMode == mode ? .white : mode.color)
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 8)
                                            .background(selectedMode == mode ? mode.color : mode.color.opacity(0.12))
                                            .clipShape(Capsule())
                                        }
                                    }
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Containers")
                                    .font(PFFont.headline())
                                    .foregroundColor(.pfTextPrimary)
                                Spacer()
                                Button {
                                    showAddContainer = true
                                } label: {
                                    Label("Add", systemImage: "plus")
                                        .font(PFFont.caption())
                                        .foregroundColor(.pfPrimary)
                                }
                            }
                            ForEach(containers) { container in
                                HStack(spacing: 12) {
                                    ZStack {
                                        Circle().fill(container.color.opacity(0.2)).frame(width: 34, height: 34)
                                        Image(systemName: container.icon).font(.system(size: 14)).foregroundColor(container.color)
                                    }
                                    Text(container.name).font(PFFont.body()).foregroundColor(.pfTextPrimary)
                                    Spacer()
                                    Button {
                                        containers.removeAll { $0.id == container.id }
                                    } label: {
                                        Image(systemName: "xmark").font(.system(size: 12)).foregroundColor(.pfTextMuted)
                                    }
                                }
                                .padding(12)
                                .background(Color.pfCard)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                        }

                        Button {
                            guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                            var board = SortingBoard(name: name.trimmingCharacters(in: .whitespaces), mode: selectedMode)
                            board.containers = containers
                            dataStore.addBoard(board)
                            appState.triggerHaptic()
                            dismiss()
                        } label: {
                            Text("Create Board")
                        }
                        .buttonStyle(PFPrimaryButtonStyle())
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || containers.isEmpty)
                        .opacity(name.trimmingCharacters(in: .whitespaces).isEmpty || containers.isEmpty ? 0.5 : 1)
                    }
                    .padding(20)
                }
            }
            .navigationTitle("New Board")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }.foregroundColor(.pfTextSecondary)
                }
            }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showAddContainer) {
            AddContainerSheet(
                name: $newContainerName,
                icon: $newContainerIcon,
                colorHex: $newContainerColor,
                iconOptions: iconOptions
            ) {
                guard !newContainerName.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                let c = Container(
                    name: newContainerName.trimmingCharacters(in: .whitespaces),
                    icon: newContainerIcon,
                    colorHex: newContainerColor
                )
                containers.append(c)
                newContainerName = ""
                showAddContainer = false
            }
        }
    }
}

// MARK: - Add Container Sheet

struct AddContainerSheet: View {
    @Binding var name: String
    @Binding var icon: String
    @Binding var colorHex: String
    let iconOptions: [String]
    var onAdd: () -> Void
    @Environment(\.dismiss) var dismiss

    let colorOptions = ["#7C6FFF","#FF6B9D","#00D9C0","#FFB547","#FF4D6D","#9C87FF","#4ECDC4","#FF6348"]

    var body: some View {
        NavigationView {
            ZStack {
                Color.pfBackground.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        PFTextField(icon: "folder", placeholder: "Container name", text: $name)

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Icon").font(PFFont.headline()).foregroundColor(.pfTextPrimary)
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 10) {
                                ForEach(iconOptions, id: \.self) { i in
                                    Button {
                                        icon = i
                                    } label: {
                                        Image(systemName: i)
                                            .font(.system(size: 18))
                                            .foregroundColor(icon == i ? .white : .pfTextSecondary)
                                            .frame(width: 44, height: 44)
                                            .background(icon == i ? Color.pfPrimary : Color.pfCard)
                                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    }
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Color").font(PFFont.headline()).foregroundColor(.pfTextPrimary)
                            HStack(spacing: 10) {
                                ForEach(colorOptions, id: \.self) { c in
                                    Button {
                                        colorHex = c
                                    } label: {
                                        Circle()
                                            .fill(Color(hex: c))
                                            .frame(width: 32, height: 32)
                                            .overlay(Circle().stroke(Color.white, lineWidth: colorHex == c ? 2 : 0))
                                    }
                                }
                            }
                        }

                        Button("Add Container") { onAdd() }
                            .buttonStyle(PFPrimaryButtonStyle())
                            .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                            .opacity(name.trimmingCharacters(in: .whitespaces).isEmpty ? 0.5 : 1)

                        Spacer()
                    }
                    .padding(20)
                }
            }
            .navigationTitle("New Container")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }.foregroundColor(.pfTextSecondary)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - Clamp helper

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        Swift.min(Swift.max(self, range.lowerBound), range.upperBound)
    }
}
