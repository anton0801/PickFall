import SwiftUI
import WebKit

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

struct WebContainer: UIViewRepresentable {
    let url: URL
    func makeCoordinator() -> WebCoordinator { WebCoordinator() }
    func makeUIView(context: Context) -> WKWebView {
        let webView = buildWebView(coordinator: context.coordinator)
        context.coordinator.webView = webView
        context.coordinator.loadURL(url, in: webView)
        Task { await context.coordinator.loadCookies(in: webView) }
        return webView
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
    
    private func buildWebView(coordinator: WebCoordinator) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.processPool = WKProcessPool()
        let preferences = WKPreferences()
        preferences.javaScriptEnabled = true
        preferences.javaScriptCanOpenWindowsAutomatically = true
        configuration.preferences = preferences
        let contentController = WKUserContentController()
        let script = WKUserScript(
            source: """
            (function() {
                const meta = document.createElement('meta');
                meta.name = 'viewport';
                meta.content = 'width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no';
                document.head.appendChild(meta);
                const style = document.createElement('style');
                style.textContent = `body{touch-action:pan-x pan-y;-webkit-user-select:none;}input,textarea{font-size:16px!important;}`;
                document.head.appendChild(style);
                document.addEventListener('gesturestart', e => e.preventDefault());
                document.addEventListener('gesturechange', e => e.preventDefault());
            })();
            """,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: false
        )
        contentController.addUserScript(script)
        configuration.userContentController = contentController
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        let pagePreferences = WKWebpagePreferences()
        pagePreferences.allowsContentJavaScript = true
        configuration.defaultWebpagePreferences = pagePreferences
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.scrollView.minimumZoomScale = 1.0
        webView.scrollView.maximumZoomScale = 1.0
        webView.scrollView.bounces = false
        webView.scrollView.bouncesZoom = false
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.navigationDelegate = coordinator
        webView.uiDelegate = coordinator
        return webView
    }
}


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

final class WebCoordinator: NSObject {
    weak var webView: WKWebView?
    private var redirectCount = 0, maxRedirects = 70
    private var lastURL: URL?, checkpoint: URL?
    private var popups: [WKWebView] = []
    private let cookieJar = PickFallConstants.cookiePouch
    
    func loadURL(_ url: URL, in webView: WKWebView) {
        redirectCount = 0
        var request = URLRequest(url: url)
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        webView.load(request)
    }
    
    func loadCookies(in webView: WKWebView) async {
        guard let cookieData = UserDefaults.standard.object(forKey: cookieJar) as? [String: [String: [HTTPCookiePropertyKey: AnyObject]]] else { return }
        let cookieStore = webView.configuration.websiteDataStore.httpCookieStore
        let cookies = cookieData.values.flatMap { $0.values }.compactMap { HTTPCookie(properties: $0 as [HTTPCookiePropertyKey: Any]) }
        cookies.forEach { cookieStore.setCookie($0) }
    }
    
    private func saveCookies(from webView: WKWebView) {
        webView.configuration.websiteDataStore.httpCookieStore.getAllCookies { [weak self] cookies in
            guard let self = self else { return }
            var cookieData: [String: [String: [HTTPCookiePropertyKey: Any]]] = [:]
            for cookie in cookies {
                var domainCookies = cookieData[cookie.domain] ?? [:]
                if let properties = cookie.properties { domainCookies[cookie.name] = properties }
                cookieData[cookie.domain] = domainCookies
            }
            UserDefaults.standard.set(cookieData, forKey: self.cookieJar)
        }
    }
}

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

extension WebCoordinator: WKNavigationDelegate {
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else { return decisionHandler(.allow) }
        lastURL = url
        let scheme = (url.scheme ?? "").lowercased()
        let path = url.absoluteString.lowercased()
        let allowedSchemes: Set<String> = ["http", "https", "about", "blob", "data", "javascript", "file"]
        let specialPaths = ["srcdoc", "about:blank", "about:srcdoc"]
        if allowedSchemes.contains(scheme) || specialPaths.contains(where: { path.hasPrefix($0) }) || path == "about:blank" {
            decisionHandler(.allow)
        } else {
            UIApplication.shared.open(url, options: [:])
            decisionHandler(.cancel)
        }
    }
    
    func webView(_ webView: WKWebView, didReceiveServerRedirectForProvisionalNavigation navigation: WKNavigation!) {
        redirectCount += 1
        if redirectCount > maxRedirects { webView.stopLoading(); if let recovery = lastURL { webView.load(URLRequest(url: recovery)) }; redirectCount = 0; return }
        lastURL = webView.url; saveCookies(from: webView)
    }
    
    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        if let current = webView.url { checkpoint = current }
    }
    
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        if let current = webView.url { checkpoint = current }; redirectCount = 0; saveCookies(from: webView)
    }
    
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        if (error as NSError).code == NSURLErrorHTTPTooManyRedirects, let recovery = lastURL { webView.load(URLRequest(url: recovery)) }
    }
    
    func webView(_ webView: WKWebView, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        if challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust, let trust = challenge.protectionSpace.serverTrust {
            completionHandler(.useCredential, URLCredential(trust: trust))
        } else {
            completionHandler(.performDefaultHandling, nil)
        }
    }
}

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

extension WebCoordinator: WKUIDelegate {
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        guard navigationAction.targetFrame == nil else { return nil }
        let popup = WKWebView(frame: webView.bounds, configuration: configuration)
        popup.navigationDelegate = self; popup.uiDelegate = self; popup.allowsBackForwardNavigationGestures = true
        guard let parentView = webView.superview else { return nil }
        parentView.addSubview(popup); popup.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([popup.topAnchor.constraint(equalTo: webView.topAnchor), popup.bottomAnchor.constraint(equalTo: webView.bottomAnchor), popup.leadingAnchor.constraint(equalTo: webView.leadingAnchor), popup.trailingAnchor.constraint(equalTo: webView.trailingAnchor)])
        let gesture = UIPanGestureRecognizer(target: self, action: #selector(handlePopupPan(_:))); gesture.delegate = self
        popup.scrollView.panGestureRecognizer.require(toFail: gesture); popup.addGestureRecognizer(gesture); popups.append(popup)
        if let url = navigationAction.request.url, url.absoluteString != "about:blank" { popup.load(navigationAction.request) }
        return popup
    }
    @objc private func handlePopupPan(_ recognizer: UIPanGestureRecognizer) {
        guard let popupView = recognizer.view else { return }
        let translation = recognizer.translation(in: popupView), velocity = recognizer.velocity(in: popupView)
        switch recognizer.state {
        case .changed: if translation.x > 0 { popupView.transform = CGAffineTransform(translationX: translation.x, y: 0) }
        case .ended, .cancelled:
            let shouldClose = translation.x > popupView.bounds.width * 0.4 || velocity.x > 800
            if shouldClose { UIView.animate(withDuration: 0.25, animations: { popupView.transform = CGAffineTransform(translationX: popupView.bounds.width, y: 0) }) { [weak self] _ in self?.dismissTopPopup() }
            } else { UIView.animate(withDuration: 0.2) { popupView.transform = .identity } }
        default: break
        }
    }
    private func dismissTopPopup() { guard let last = popups.last else { return }; last.removeFromSuperview(); popups.removeLast() }
    func webViewDidClose(_ webView: WKWebView) { if let index = popups.firstIndex(of: webView) { webView.removeFromSuperview(); popups.remove(at: index) } }
    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) { completionHandler() }
}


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

extension WebCoordinator: UIGestureRecognizerDelegate {
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool { return true }
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer, let view = pan.view else { return false }
        let velocity = pan.velocity(in: view), translation = pan.translation(in: view)
        return translation.x > 0 && abs(velocity.x) > abs(velocity.y)
    }
}
