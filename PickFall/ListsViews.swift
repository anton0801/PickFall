import SwiftUI

// MARK: - Lists View

struct ListsView: View {
    @EnvironmentObject var dataStore: DataStore
    @EnvironmentObject var appState: AppState
    @State private var showCreateList = false
    @State private var selectedList: SmartList? = nil
    @State private var searchText = ""

    var filteredLists: [SmartList] {
        if searchText.isEmpty { return dataStore.lists }
        return dataStore.lists.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        ZStack {
            LinearGradient.pfDarkGradient.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("My Lists")
                        .font(PFFont.title(24))
                        .foregroundColor(.pfTextPrimary)
                    Spacer()
                    Button { showCreateList = true } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 18, weight: .semibold))
                    }
                    .buttonStyle(PFIconButtonStyle())
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)

                // Search
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.pfTextMuted)
                    TextField("Search lists…", text: $searchText)
                        .font(PFFont.body())
                        .foregroundColor(.pfTextPrimary)
                    if !searchText.isEmpty {
                        Button { searchText = "" } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.pfTextMuted)
                        }
                    }
                }
                .padding(12)
                .background(Color.pfCard)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .padding(.horizontal, 20)
                .padding(.vertical, 12)

                if filteredLists.isEmpty {
                    Spacer()
                    PFEmptyState(
                        icon: "list.bullet.rectangle",
                        title: searchText.isEmpty ? "No Lists Yet" : "No Results",
                        subtitle: searchText.isEmpty ? "Create your first list to get organized" : "Try a different search term"
                    )
                    Spacer()
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 12) {
                            ForEach(filteredLists) { list in
                                ListCard(list: list) {
                                    selectedList = list
                                } onDelete: {
                                    withAnimation {
                                        dataStore.deleteList(list)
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
        .sheet(isPresented: $showCreateList) {
            CreateListView()
        }
        .fullScreenCover(item: $selectedList) { list in
            ListDetailView(list: list)
        }
    }
}

// MARK: - List Card

struct ListCard: View {
    let list: SmartList
    var onTap: () -> Void
    var onDelete: () -> Void

    var completedCount: Int { list.items.filter { $0.isCompleted }.count }
    var progress: Double {
        guard !list.items.isEmpty else { return 0 }
        return Double(completedCount) / Double(list.items.count)
    }

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(list.color.opacity(0.15))
                        .frame(width: 52, height: 52)
                    Image(systemName: list.icon)
                        .font(.system(size: 22))
                        .foregroundColor(list.color)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(list.name)
                        .font(PFFont.headline())
                        .foregroundColor(.pfTextPrimary)

                    HStack(spacing: 8) {
                        PFTag(title: list.type.rawValue, color: list.color)
                        Text("\(list.items.count) items")
                            .font(PFFont.caption())
                            .foregroundColor(.pfTextSecondary)
                    }

                    if !list.items.isEmpty {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.pfTextMuted.opacity(0.2)).frame(height: 4)
                                Capsule().fill(list.color).frame(width: geo.size.width * progress, height: 4)
                            }
                        }
                        .frame(height: 4)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13))
                    .foregroundColor(.pfTextMuted)
            }
            .padding(16)
            .background(LinearGradient.pfCardGradient)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(list.color.opacity(0.2), lineWidth: 1)
            )
        }
        .scalePress()
        .contextMenu {
            Button(role: .destructive) { onDelete() } label: {
                Label("Delete List", systemImage: "trash")
            }
        }
    }
}

// MARK: - List Detail View

struct ListDetailView: View {
    @EnvironmentObject var dataStore: DataStore
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    let list: SmartList

    @State private var newItemText = ""
    @State private var newItemNote = ""
    @State private var newItemPriority: CardItem.Priority = .none
    @State private var showAddItem = false
    @State private var showSortInBoard = false

    var currentList: SmartList? {
        dataStore.lists.first { $0.id == list.id }
    }

    var activeItems: [CardItem] {
        (currentList?.items ?? []).filter { !$0.isCompleted }
    }
    var doneItems: [CardItem] {
        (currentList?.items ?? []).filter { $0.isCompleted }
    }

    var body: some View {
        ZStack {
            LinearGradient.pfDarkGradient.ignoresSafeArea()

            VStack(spacing: 0) {
                // Nav
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .foregroundColor(.pfTextSecondary)
                            .padding(10)
                            .background(Color.pfCard)
                            .clipShape(Circle())
                    }
                    Spacer()
                    HStack(spacing: 8) {
                        Image(systemName: list.icon)
                            .foregroundColor(list.color)
                        Text(list.name)
                            .font(PFFont.headline())
                            .foregroundColor(.pfTextPrimary)
                    }
                    Spacer()
                    Button {
                        showSortInBoard = true
                        appState.triggerHaptic(.light)
                    } label: {
                        Image(systemName: "arrow.left.and.right.square")
                            .font(.system(size: 16))
                            .foregroundColor(.pfPrimary)
                            .padding(10)
                            .background(Color.pfPrimary.opacity(0.15))
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)

                // Quick add
                HStack(spacing: 10) {
                    Button { showAddItem = true } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 22))
                            .foregroundColor(list.color)
                    }
                    TextField("Add item…", text: $newItemText)
                        .font(PFFont.body())
                        .foregroundColor(.pfTextPrimary)
                        .submitLabel(.done)
                        .onSubmit { quickAddItem() }
                    if !newItemText.isEmpty {
                        Button { quickAddItem() } label: {
                            Image(systemName: "arrow.up.circle.fill")
                                .font(.system(size: 22))
                                .foregroundColor(list.color)
                        }
                    }
                }
                .padding(14)
                .background(Color.pfCard)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .padding(.horizontal, 20)
                .padding(.vertical, 12)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 8) {
                        // Active items
                        ForEach(activeItems) { item in
                            ListItemRow(
                                item: item,
                                accentColor: list.color,
                                onToggle: {
                                    dataStore.toggleItemInList(listID: list.id, itemID: item.id)
                                    appState.triggerHaptic(.light)
                                },
                                onDelete: {
                                    withAnimation {
                                        dataStore.deleteItemFromList(listID: list.id, itemID: item.id)
                                    }
                                }
                            )
                        }

                        // Done items
                        if !doneItems.isEmpty {
                            HStack {
                                Text("Completed (\(doneItems.count))")
                                    .font(PFFont.caption())
                                    .foregroundColor(.pfTextMuted)
                                Spacer()
                            }
                            .padding(.horizontal, 4)
                            .padding(.top, 8)

                            ForEach(doneItems) { item in
                                ListItemRow(
                                    item: item,
                                    accentColor: .pfTextMuted,
                                    onToggle: {
                                        dataStore.toggleItemInList(listID: list.id, itemID: item.id)
                                        appState.triggerHaptic(.light)
                                    },
                                    onDelete: {
                                        withAnimation {
                                            dataStore.deleteItemFromList(listID: list.id, itemID: item.id)
                                        }
                                    }
                                )
                                .opacity(0.6)
                            }
                        }

                        Spacer().frame(height: 100)
                    }
                    .padding(.horizontal, 20)
                }
            }
        }
        .sheet(isPresented: $showAddItem) {
            AddItemSheet(
                listID: list.id,
                accentColor: list.color
            )
        }
    }

    private func quickAddItem() {
        guard !newItemText.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        let item = CardItem(title: newItemText.trimmingCharacters(in: .whitespaces))
        dataStore.addItemToList(listID: list.id, item: item)
        newItemText = ""
        appState.triggerHaptic(.light)
    }
}

// MARK: - List Item Row

struct ListItemRow: View {
    let item: CardItem
    let accentColor: Color
    var onToggle: () -> Void
    var onDelete: () -> Void

    @State private var offset: CGFloat = 0

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onToggle) {
                ZStack {
                    Circle()
                        .stroke(item.isCompleted ? accentColor : accentColor.opacity(0.5), lineWidth: 2)
                        .frame(width: 24, height: 24)
                    if item.isCompleted {
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(accentColor)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(PFFont.body())
                    .foregroundColor(.pfTextPrimary)
                    .strikethrough(item.isCompleted, color: .pfTextMuted)
                if !item.note.isEmpty {
                    Text(item.note)
                        .font(PFFont.caption())
                        .foregroundColor(.pfTextMuted)
                }
            }

            Spacer()

            if item.priority != .none {
                Circle()
                    .fill(item.priority.color)
                    .frame(width: 8, height: 8)
            }
        }
        .padding(14)
        .background(Color.pfCard)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive, action: onDelete) {
                Label("Delete", systemImage: "trash")
            }
        }
        .offset(x: offset)
    }
}

// MARK: - Add Item Sheet

struct AddItemSheet: View {
    @EnvironmentObject var dataStore: DataStore
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    let listID: UUID
    let accentColor: Color

    @State private var title = ""
    @State private var note = ""
    @State private var priority: CardItem.Priority = .none
    @State private var amount = ""

    var body: some View {
        NavigationView {
            ZStack {
                Color.pfBackground.ignoresSafeArea()
                VStack(spacing: 16) {
                    PFTextField(icon: "text.alignleft", placeholder: "Item title", text: $title)
                    PFTextField(icon: "note.text", placeholder: "Note (optional)", text: $note)
                    PFTextField(icon: "dollarsign.circle", placeholder: "Amount (optional)", text: $amount, keyboardType: .decimalPad)

                    // Priority
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Priority").font(PFFont.headline()).foregroundColor(.pfTextPrimary)
                        HStack(spacing: 8) {
                            ForEach(CardItem.Priority.allCases, id: \.self) { p in
                                Button {
                                    priority = p
                                    appState.triggerHaptic(.light)
                                } label: {
                                    Text(p.label)
                                        .font(PFFont.caption())
                                        .foregroundColor(priority == p ? .white : p.color)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(priority == p ? p.color : p.color.opacity(0.1))
                                        .clipShape(Capsule())
                                }
                            }
                        }
                    }

                    Button {
                        guard !title.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                        var item = CardItem(title: title.trimmingCharacters(in: .whitespaces), note: note, priority: priority)
                        if let a = Double(amount) { item.amount = a }
                        dataStore.addItemToList(listID: listID, item: item)
                        appState.triggerHaptic()
                        dismiss()
                    } label: {
                        Text("Add Item")
                    }
                    .buttonStyle(PFPrimaryButtonStyle())
                    .disabled(title.isEmpty)
                    .opacity(title.isEmpty ? 0.5 : 1)

                    Spacer()
                }
                .padding(20)
            }
            .navigationTitle("New Item")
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

// MARK: - Create List View

struct CreateListView: View {
    @EnvironmentObject var dataStore: DataStore
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    @State private var name = ""
    @State private var selectedType: SmartList.ListType = .tasks
    @State private var selectedColorHex = "#7C6FFF"

    let colors = ["#7C6FFF","#FF6B9D","#00D9C0","#FFB547","#FF4D6D","#9C87FF","#4ECDC4","#FF6348"]

    var body: some View {
        NavigationView {
            ZStack {
                Color.pfBackground.ignoresSafeArea()
                VStack(spacing: 20) {
                    // Preview
                    ZStack {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(Color(hex: selectedColorHex).opacity(0.15))
                            .frame(width: 72, height: 72)
                        Image(systemName: selectedType.icon)
                            .font(.system(size: 30))
                            .foregroundColor(Color(hex: selectedColorHex))
                    }

                    PFTextField(icon: "list.bullet", placeholder: "List name", text: $name)

                    // Type
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Type").font(PFFont.headline()).foregroundColor(.pfTextPrimary)
                        HStack(spacing: 8) {
                            ForEach(SmartList.ListType.allCases, id: \.self) { t in
                                Button {
                                    selectedType = t
                                    appState.triggerHaptic(.light)
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: t.icon).font(.system(size: 12))
                                        Text(t.rawValue).font(PFFont.caption())
                                    }
                                    .foregroundColor(selectedType == t ? .white : .pfTextSecondary)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(selectedType == t ? Color(hex: selectedColorHex) : Color.pfCard)
                                    .clipShape(Capsule())
                                }
                            }
                        }
                    }

                    // Color
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Color").font(PFFont.headline()).foregroundColor(.pfTextPrimary)
                        HStack(spacing: 10) {
                            ForEach(colors, id: \.self) { c in
                                Button {
                                    selectedColorHex = c
                                    appState.triggerHaptic(.light)
                                } label: {
                                    Circle()
                                        .fill(Color(hex: c))
                                        .frame(width: 34, height: 34)
                                        .overlay(Circle().stroke(Color.white, lineWidth: selectedColorHex == c ? 3 : 0))
                                }
                            }
                        }
                    }

                    Button {
                        guard !name.isEmpty else { return }
                        let list = SmartList(
                            name: name,
                            type: selectedType,
                            colorHex: selectedColorHex,
                            icon: selectedType.icon
                        )
                        dataStore.addList(list)
                        appState.triggerHaptic()
                        dismiss()
                    } label: {
                        Text("Create List")
                    }
                    .buttonStyle(PFPrimaryButtonStyle())
                    .disabled(name.isEmpty)
                    .opacity(name.isEmpty ? 0.5 : 1)

                    Spacer()
                }
                .padding(20)
            }
            .navigationTitle("New List")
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
