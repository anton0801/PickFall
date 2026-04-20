import SwiftUI

// MARK: - Focus Mode View

struct FocusModeView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var dataStore: DataStore
    @EnvironmentObject var appState: AppState
    @State private var currentIndex = 0
    @State private var cardOffset: CGSize = .zero
    @State private var rotation: Double = 0
    @State private var dismissed: [UUID: Bool] = [:]  // true = keep, false = skip

    var activeItems: [CardItem] { dataStore.unsortedItems.filter { dismissed[$0.id] == nil } }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: "#0A0B1E"), Color.pfSurface], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: 24) {
                // Header
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .foregroundColor(.pfTextSecondary)
                            .padding(10)
                            .background(Color.pfCard)
                            .clipShape(Circle())
                    }
                    Spacer()
                    VStack(spacing: 2) {
                        Text("Focus Mode")
                            .font(PFFont.headline())
                            .foregroundColor(.pfTextPrimary)
                        Text("\(activeItems.count) remaining")
                            .font(PFFont.caption())
                            .foregroundColor(.pfTextSecondary)
                    }
                    Spacer()
                    Color.clear.frame(width: 40)
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)

                // Instructions
                HStack(spacing: 24) {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.left.circle.fill").foregroundColor(.pfCrimson)
                        Text("Skip").font(PFFont.caption()).foregroundColor(.pfTextSecondary)
                    }
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.right.circle.fill").foregroundColor(.pfTertiary)
                        Text("Keep").font(PFFont.caption()).foregroundColor(.pfTextSecondary)
                    }
                }

                if activeItems.isEmpty {
                    Spacer()
                    VStack(spacing: 16) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.pfTertiary)
                        Text("Focus Complete!")
                            .font(PFFont.title())
                            .foregroundColor(.pfTextPrimary)
                        let kept = dismissed.values.filter { $0 }.count
                        let skipped = dismissed.values.filter { !$0 }.count
                        Text("Kept \(kept) · Skipped \(skipped)")
                            .font(PFFont.body())
                            .foregroundColor(.pfTextSecondary)
                        Button("Done") { dismiss() }.buttonStyle(PFPrimaryButtonStyle()).padding(.horizontal, 40)
                    }
                    Spacer()
                } else {
                    // Card stack
                    ZStack {
                        ForEach(Array(activeItems.prefix(3).reversed().enumerated()), id: \.element.id) { i, item in
                            let isTop = i == activeItems.prefix(3).count - 1
                            FocusCardView(item: item, isTop: isTop)
                                .offset(x: isTop ? cardOffset.width : CGFloat(i) * 4,
                                        y: isTop ? cardOffset.height : CGFloat(i) * -6)
                                .rotationEffect(.degrees(isTop ? rotation : 0))
                                .zIndex(Double(i))
                                .scaleEffect(isTop ? 1.0 : (1.0 - CGFloat(activeItems.prefix(3).count - 1 - i) * 0.04))
                                .gesture(
                                    isTop ? DragGesture()
                                        .onChanged { v in
                                            cardOffset = v.translation
                                            rotation = Double(v.translation.width / 20)
                                        }
                                        .onEnded { v in
                                            let thresh: CGFloat = 100
                                            if abs(v.translation.width) > thresh {
                                                let keep = v.translation.width > 0
                                                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                                                    cardOffset = CGSize(width: keep ? 500 : -500, height: 0)
                                                }
                                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                                                    dismissed[item.id] = keep
                                                    cardOffset = .zero
                                                    rotation = 0
                                                    if keep {
                                                        appState.triggerHaptic(.light)
                                                    }
                                                }
                                            } else {
                                                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                                                    cardOffset = .zero; rotation = 0
                                                }
                                            }
                                        } : nil
                                )
                        }
                    }
                    .frame(height: 280)

                    // Action buttons
                    HStack(spacing: 40) {
                        Button {
                            if let item = activeItems.first {
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                                    cardOffset = CGSize(width: -500, height: 0)
                                }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                                    dismissed[item.id] = false
                                    cardOffset = .zero
                                    rotation = 0
                                }
                            }
                        } label: {
                            VStack(spacing: 6) {
                                Image(systemName: "xmark")
                                    .font(.system(size: 24, weight: .semibold))
                                    .foregroundColor(.pfCrimson)
                                    .padding(18)
                                    .background(Color.pfCrimson.opacity(0.1))
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Color.pfCrimson.opacity(0.3), lineWidth: 2))
                                Text("Skip").font(PFFont.caption()).foregroundColor(.pfTextMuted)
                            }
                        }

                        Button {
                            if let item = activeItems.first {
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                                    cardOffset = CGSize(width: 500, height: 0)
                                }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                                    dismissed[item.id] = true
                                    cardOffset = .zero
                                    rotation = 0
                                    appState.triggerHaptic(.light)
                                }
                            }
                        } label: {
                            VStack(spacing: 6) {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 24, weight: .semibold))
                                    .foregroundColor(.pfTertiary)
                                    .padding(18)
                                    .background(Color.pfTertiary.opacity(0.1))
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Color.pfTertiary.opacity(0.3), lineWidth: 2))
                                Text("Keep").font(PFFont.caption()).foregroundColor(.pfTextMuted)
                            }
                        }
                    }
                }

                Spacer()
            }
        }
    }
}

struct FocusCardView: View {
    let item: CardItem
    let isTop: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(LinearGradient(
                    colors: [Color.pfCard, Color.pfElevated],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
                .shadow(color: Color.black.opacity(0.4), radius: 20, y: 10)

            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.pfPrimary.opacity(isTop ? 0.3 : 0.1), lineWidth: 1)

            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    if item.priority != .none {
                        Circle().fill(item.priority.color).frame(width: 10, height: 10)
                        Text(item.priority.label)
                            .font(PFFont.caption())
                            .foregroundColor(item.priority.color)
                    }
                    Spacer()
                    Image(systemName: "line.3.horizontal")
                        .foregroundColor(.pfTextMuted)
                }
                Text(item.title)
                    .font(.system(size: 22, weight: .semibold, design: .rounded))
                    .foregroundColor(.pfTextPrimary)
                    .multilineTextAlignment(.leading)
                if !item.note.isEmpty {
                    Text(item.note)
                        .font(PFFont.body())
                        .foregroundColor(.pfTextSecondary)
                }
                Spacer()
                Text(item.createdAt.formatted(.dateTime.day().month()))
                    .font(PFFont.caption())
                    .foregroundColor(.pfTextMuted)
            }
            .padding(24)
        }
        .frame(width: UIScreen.main.bounds.width - 60, height: 260)
    }
}

// MARK: - Budget Mode View

struct BudgetModeView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var dataStore: DataStore
    @EnvironmentObject var appState: AppState
    @State private var showAdd = false
    @State private var newTitle = ""
    @State private var newAmount = ""
    @State private var newCategory = "Food"

    let categories = ["Food", "Transport", "Shopping", "Entertainment", "Health", "Other"]
    let categoryColors: [String: Color] = [
        "Food": .pfTertiary,
        "Transport": .pfPrimary,
        "Shopping": .pfSecondary,
        "Entertainment": .pfAmber,
        "Health": Color(hex: "#FF4D6D"),
        "Other": .pfTextMuted
    ]

    var budgetItems: [CardItem] { dataStore.unsortedItems.filter { $0.amount != nil } }

    var totalSpend: Double { budgetItems.compactMap { $0.amount }.reduce(0, +) }

    var byCategory: [String: Double] {
        var dict: [String: Double] = [:]
        for item in budgetItems {
            dict[item.tag, default: 0] += item.amount ?? 0
        }
        return dict
    }

    var body: some View {
        ZStack {
            LinearGradient.pfDarkGradient.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").foregroundColor(.pfTextSecondary).padding(10).background(Color.pfCard).clipShape(Circle())
                    }
                    Spacer()
                    Text("Budget Mode").font(PFFont.headline()).foregroundColor(.pfTextPrimary)
                    Spacer()
                    Button {
                        showAdd = true
                    } label: {
                        Image(systemName: "plus").font(.system(size: 16, weight: .semibold))
                    }
                    .buttonStyle(PFIconButtonStyle())
                }
                .padding(.horizontal, 20).padding(.top, 12)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        // Total card
                        PFCard {
                            VStack(spacing: 8) {
                                Text("Total Tracked")
                                    .font(PFFont.caption()).foregroundColor(.pfTextSecondary)
                                Text("$\(totalSpend, specifier: "%.2f")")
                                    .font(.system(size: 36, weight: .bold, design: .rounded))
                                    .foregroundStyle(LinearGradient.pfPrimaryGradient)
                            }
                            .frame(maxWidth: .infinity)
                        }

                        // Category breakdown
                        if !byCategory.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("By Category").font(PFFont.headline()).foregroundColor(.pfTextPrimary)
                                ForEach(byCategory.sorted(by: { $0.value > $1.value }), id: \.key) { cat, amount in
                                    let color = categoryColors[cat] ?? .pfPrimary
                                    let percent = totalSpend > 0 ? amount / totalSpend : 0
                                    HStack(spacing: 12) {
                                        Circle().fill(color).frame(width: 10, height: 10)
                                        Text(cat).font(PFFont.body()).foregroundColor(.pfTextPrimary)
                                        Spacer()
                                        Text("$\(amount, specifier: "%.2f")").font(PFFont.mono()).foregroundColor(color)
                                    }
                                    GeometryReader { geo in
                                        ZStack(alignment: .leading) {
                                            Capsule().fill(Color.pfTextMuted.opacity(0.2)).frame(height: 6)
                                            Capsule().fill(color).frame(width: geo.size.width * percent, height: 6)
                                        }
                                    }
                                    .frame(height: 6)
                                }
                            }
                            .padding(16)
                            .background(Color.pfCard)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }

                        // Items
                        ForEach(budgetItems) { item in
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle().fill((categoryColors[item.tag] ?? .pfPrimary).opacity(0.15)).frame(width: 36, height: 36)
                                    Text(item.tag.prefix(1)).font(PFFont.headline(14)).foregroundColor(categoryColors[item.tag] ?? .pfPrimary)
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.title).font(PFFont.body()).foregroundColor(.pfTextPrimary)
                                    if !item.tag.isEmpty { Text(item.tag).font(PFFont.caption()).foregroundColor(.pfTextMuted) }
                                }
                                Spacer()
                                Text("$\(item.amount ?? 0, specifier: "%.2f")").font(PFFont.mono()).foregroundColor(.pfAmber)
                            }
                            .padding(14)
                            .background(Color.pfCard)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }

                        if budgetItems.isEmpty {
                            PFEmptyState(icon: "dollarsign.circle", title: "No Expenses", subtitle: "Add expenses to track your budget")
                        }

                        Spacer().frame(height: 100)
                    }
                    .padding(.horizontal, 20).padding(.top, 12)
                }
            }
        }
        .sheet(isPresented: $showAdd) {
            NavigationView {
                ZStack {
                    Color.pfBackground.ignoresSafeArea()
                    VStack(spacing: 16) {
                        PFTextField(icon: "text.alignleft", placeholder: "Expense name", text: $newTitle)
                        PFTextField(icon: "dollarsign.circle", placeholder: "Amount", text: $newAmount, keyboardType: .decimalPad)

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Category").font(PFFont.headline()).foregroundColor(.pfTextPrimary)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(categories, id: \.self) { cat in
                                        Button {
                                            newCategory = cat
                                        } label: {
                                            Text(cat)
                                                .font(PFFont.caption())
                                                .foregroundColor(newCategory == cat ? .white : (categoryColors[cat] ?? .pfPrimary))
                                                .padding(.horizontal, 14)
                                                .padding(.vertical, 8)
                                                .background(newCategory == cat ? (categoryColors[cat] ?? .pfPrimary) : (categoryColors[cat] ?? .pfPrimary).opacity(0.1))
                                                .clipShape(Capsule())
                                        }
                                    }
                                }
                            }
                        }

                        Button {
                            guard !newTitle.isEmpty, let amt = Double(newAmount) else { return }
                            var item = CardItem(title: newTitle)
                            item.amount = amt
                            item.tag = newCategory
                            dataStore.addUnsortedItem(item)
                            appState.triggerHaptic()
                            showAdd = false
                        } label: { Text("Add Expense") }
                        .buttonStyle(PFPrimaryButtonStyle())
                        .disabled(newTitle.isEmpty || newAmount.isEmpty)

                        Spacer()
                    }
                    .padding(20)
                }
                .navigationTitle("Add Expense")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("Cancel") { showAdd = false }.foregroundColor(.pfTextSecondary)
                    }
                }
            }
            .preferredColorScheme(.dark)
        }
    }
}

// MARK: - Decision Mode View

struct DecisionModeView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var appState: AppState
    @State private var options: [DecisionOption] = []
    @State private var newOption = ""
    @State private var isRevealing = false
    @State private var winner: DecisionOption? = nil
    @State private var shuffling = false

    struct DecisionOption: Identifiable {
        let id = UUID()
        var title: String
        var weight: Int = 1
    }

    var body: some View {
        ZStack {
            LinearGradient.pfDarkGradient.ignoresSafeArea()
            VStack(spacing: 20) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").foregroundColor(.pfTextSecondary).padding(10).background(Color.pfCard).clipShape(Circle())
                    }
                    Spacer()
                    Text("Decision Mode").font(PFFont.headline()).foregroundColor(.pfTextPrimary)
                    Spacer()
                    Color.clear.frame(width: 40)
                }
                .padding(.horizontal, 20).padding(.top, 12)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        // Add option
                        HStack(spacing: 10) {
                            TextField("Add an option…", text: $newOption)
                                .font(PFFont.body())
                                .foregroundColor(.pfTextPrimary)
                                .padding(14)
                                .background(Color.pfCard)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .submitLabel(.done)
                                .onSubmit { addOption() }
                            Button { addOption() } label: {
                                Image(systemName: "plus.circle.fill").font(.system(size: 36)).foregroundColor(.pfPrimary)
                            }
                            .disabled(newOption.isEmpty)
                            .opacity(newOption.isEmpty ? 0.4 : 1)
                        }

                        // Options list
                        ForEach(options) { option in
                            HStack(spacing: 12) {
                                Circle()
                                    .fill(winner?.id == option.id ? Color.pfTertiary : Color.pfPrimary.opacity(0.3))
                                    .frame(width: 10, height: 10)
                                Text(option.title)
                                    .font(PFFont.body())
                                    .foregroundColor(winner?.id == option.id ? .pfTertiary : .pfTextPrimary)
                                    .fontWeight(winner?.id == option.id ? .bold : .regular)
                                Spacer()
                                Button {
                                    options.removeAll { $0.id == option.id }
                                    if winner?.id == option.id { winner = nil }
                                } label: {
                                    Image(systemName: "xmark").font(.system(size: 12)).foregroundColor(.pfTextMuted)
                                }
                            }
                            .padding(14)
                            .background(winner?.id == option.id ? Color.pfTertiary.opacity(0.1) : Color.pfCard)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(winner?.id == option.id ? Color.pfTertiary.opacity(0.4) : Color.clear, lineWidth: 1)
                            )
                        }

                        if options.count >= 2 {
                            // Winner display
                            if let w = winner {
                                PFCard {
                                    VStack(spacing: 12) {
                                        Image(systemName: "trophy.fill")
                                            .font(.system(size: 32))
                                            .foregroundColor(.pfAmber)
                                        Text("The answer is…")
                                            .font(PFFont.caption())
                                            .foregroundColor(.pfTextSecondary)
                                        Text(w.title)
                                            .font(PFFont.title(26))
                                            .foregroundColor(.pfTextPrimary)
                                            .multilineTextAlignment(.center)
                                    }
                                    .frame(maxWidth: .infinity)
                                }
                            }

                            // Decide button
                            Button {
                                decide()
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: shuffling ? "arrow.triangle.2.circlepath" : "scale.3d")
                                        .rotationEffect(.degrees(shuffling ? 360 : 0))
                                        .animation(shuffling ? .linear(duration: 0.5).repeatForever(autoreverses: false) : .default, value: shuffling)
                                    Text(winner == nil ? "Make the Decision!" : "Decide Again")
                                }
                            }
                            .buttonStyle(PFPrimaryButtonStyle())
                        } else if options.isEmpty {
                            PFEmptyState(icon: "scale.3d", title: "Add Options", subtitle: "Add at least 2 options to make a decision")
                        } else {
                            Text("Add one more option to continue")
                                .font(PFFont.body())
                                .foregroundColor(.pfTextMuted)
                                .frame(maxWidth: .infinity, alignment: .center)
                        }

                        Spacer().frame(height: 100)
                    }
                    .padding(.horizontal, 20)
                }
            }
        }
    }

    private func addOption() {
        guard !newOption.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        options.append(DecisionOption(title: newOption.trimmingCharacters(in: .whitespaces)))
        newOption = ""
        winner = nil
        appState.triggerHaptic(.light)
    }

    private func decide() {
        guard options.count >= 2 else { return }
        shuffling = true
        winner = nil

        // Animate through options
        var count = 0
        let timer = Timer.scheduledTimer(withTimeInterval: 0.12, repeats: true) { t in
            winner = options.randomElement()
            count += 1
            if count > 12 {
                t.invalidate()
                shuffling = false
                winner = options.randomElement()
                appState.triggerHaptic(.heavy)
            }
        }
        RunLoop.main.add(timer, forMode: .common)
    }
}
