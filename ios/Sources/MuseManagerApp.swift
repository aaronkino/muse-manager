import SwiftUI
import WebKit

struct Account: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
}

@MainActor
final class AccountStore: ObservableObject {
    @Published private(set) var accounts: [Account] = []
    private var sessions: [UUID: Workspace] = [:]
    private let key = "local.accounts.v1"
    private let lastKey = "local.lastAccount.v1"

    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let values = try? JSONDecoder().decode([Account].self, from: data) {
            accounts = values
        }
    }

    var lastAccount: UUID? {
        guard let id = UserDefaults.standard.string(forKey: lastKey).flatMap(UUID.init(uuidString:)),
              accounts.contains(where: { $0.id == id }) else { return nil }
        return id
    }

    func markSelected(_ id: UUID) {
        UserDefaults.standard.set(id.uuidString, forKey: lastKey)
    }

    @discardableResult
    func add(_ name: String) -> UUID? {
        let value = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty, value.count <= 60 else { return nil }
        let account = Account(id: UUID(), name: value)
        accounts.append(account)
        save()
        return account.id
    }

    func rename(_ id: UUID, _ name: String) {
        let value = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty, value.count <= 60,
              let index = accounts.firstIndex(where: { $0.id == id }) else { return }
        accounts[index].name = value
        save()
    }

    func remove(_ id: UUID) {
        sessions[id]?.stop()
        sessions.removeValue(forKey: id)
        accounts.removeAll { $0.id == id }
        if lastAccount == nil { UserDefaults.standard.removeObject(forKey: lastKey) }
        save()
        // Website data intentionally retained; no implicit sign-out or deletion.
    }

    func workspace(_ id: UUID) -> Workspace {
        if let existing = sessions[id] { return existing }
        let workspace = Workspace(id: id)
        sessions[id] = workspace
        return workspace
    }

    private func save() {
        if let data = try? JSONEncoder().encode(accounts) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}

@MainActor
final class Workspace: NSObject, ObservableObject, WKNavigationDelegate, WKUIDelegate {
    let webView: WKWebView
    let home = URL(string: "https://muse.ai/")!
    @Published var popup: WKWebView?
    @Published var canGoBack = false
    @Published var canGoForward = false
    @Published var errorMessage: String?
    private var observations: [NSKeyValueObservation] = []

    init(id: UUID) {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = WKWebsiteDataStore(forIdentifier: id)
        config.preferences.javaScriptCanOpenWindowsAutomatically = true
        webView = WKWebView(frame: .zero, configuration: config)
        super.init()
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        observations = [
            webView.observe(\.canGoBack, options: [.initial, .new]) { [weak self] view, _ in
                Task { @MainActor in self?.canGoBack = view.canGoBack }
            },
            webView.observe(\.canGoForward, options: [.initial, .new]) { [weak self] view, _ in
                Task { @MainActor in self?.canGoForward = view.canGoForward }
            }
        ]
        webView.load(URLRequest(url: home))
    }

    func stop() { webView.stopLoading(); popup?.stopLoading(); popup = nil }
    private func permitted(_ url: URL?) -> Bool {
        guard let url else { return false }
        return url.scheme == "https" || url.absoluteString == "about:blank"
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        decisionHandler(permitted(action.request.url) ? .allow : .cancel)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!,
                 withError error: Error) {
        guard (error as NSError).code != NSURLErrorCancelled else { return }
        errorMessage = "無法開啟頁面：" + error.localizedDescription
    }

    func webView(_ view: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        guard permitted(action.request.url), popup == nil else { return nil }
        configuration.websiteDataStore = webView.configuration.websiteDataStore
        let child = WKWebView(frame: .zero, configuration: configuration)
        child.navigationDelegate = self
        child.uiDelegate = self
        popup = child
        return child
    }

    func webViewDidClose(_ webView: WKWebView) {
        if webView === popup { popup = nil }
    }
}

struct BrowserView: UIViewRepresentable {
    let webView: WKWebView
    func makeUIView(context: Context) -> WKWebView { webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

struct WorkspaceScreen: View {
    @ObservedObject var workspace: Workspace
    var name: String
    var body: some View {
        BrowserView(webView: workspace.webView)
            .navigationTitle(name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .bottomBar) {
                    Button { workspace.webView.goBack() } label: { Image(systemName: "chevron.left") }
                        .disabled(!workspace.canGoBack).accessibilityLabel("返回")
                    Button { workspace.webView.goForward() } label: { Image(systemName: "chevron.right") }
                        .disabled(!workspace.canGoForward).accessibilityLabel("前進")
                    Spacer()
                    Button { workspace.webView.reload() } label: { Image(systemName: "arrow.clockwise") }
                        .accessibilityLabel("重新整理")
                    Button { workspace.webView.load(URLRequest(url: workspace.home)) } label: { Image(systemName: "house") }
                        .accessibilityLabel("Muse 首頁")
                }
            }
            .sheet(isPresented: Binding(get: { workspace.popup != nil }, set: { if !$0 { workspace.popup = nil } })) {
                NavigationStack {
                    if let popup = workspace.popup {
                        BrowserView(webView: popup)
                            .navigationTitle("登入或外部頁面").navigationBarTitleDisplayMode(.inline)
                            .toolbar {
                                ToolbarItem(placement: .cancellationAction) {
                                    Button("關閉") { workspace.popup = nil }
                                }
                            }
                    }
                }
            }
            .alert("無法載入", isPresented: Binding(get: { workspace.errorMessage != nil }, set: { if !$0 { workspace.errorMessage = nil } })) {
                Button("好") { workspace.errorMessage = nil }
            } message: { Text(workspace.errorMessage ?? "") }
    }
}

struct AccountList: View {
    @StateObject var store = AccountStore()
    @State private var path: [UUID] = []
    @State private var restored = false
    @State private var showEditor = false
    @State private var editID: UUID?
    @State private var name = ""
    @State private var removeID: UUID?

    var body: some View {
        NavigationStack(path: $path) {
            List {
                if store.accounts.isEmpty {
                    ContentUnavailableView("還沒有帳號", systemImage: "person.crop.circle.badge.plus", description: Text("新增帳號後，直接在官方頁面登入。每個帳號在本機獨立保存。"))
                }
                Section("本機工作區") {
                    ForEach(store.accounts) { account in
                        NavigationLink(value: account.id) {
                            HStack(spacing: 12) {
                                Image(systemName: "person.crop.circle.fill")
                                    .font(.title2).foregroundStyle(.tint)
                                Text(account.name).font(.body)
                            }
                            .frame(minHeight: 44)
                        }
                        .contextMenu {
                            Button("重新命名", systemImage: "pencil") {
                                editID = account.id; name = account.name; showEditor = true
                            }
                            Button("移除", systemImage: "trash", role: .destructive) { removeID = account.id }
                        }
                    }
                }
                Section { Text("登入資料只保存在此裝置，不與 Windows 或 GitHub 同步。").font(.footnote).foregroundStyle(.secondary) }
            }
            .navigationTitle("Muse Manager")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { editID = nil; name = ""; showEditor = true } label: {
                        Image(systemName: "plus")
                    }.accessibilityLabel("新增帳號")
                }
            }
            .navigationDestination(for: UUID.self) { id in
                if let account = store.accounts.first(where: { $0.id == id }) {
                    WorkspaceScreen(workspace: store.workspace(id), name: account.name)
                        .onAppear { store.markSelected(id) }
                }
            }
            .onAppear {
                if !restored { restored = true; if let id = store.lastAccount { path = [id] } }
            }
            .sheet(isPresented: $showEditor) {
                NavigationStack {
                    Form {
                        TextField("帳號顯示名稱", text: $name)
                            .autocorrectionDisabled()
                        Text("名稱不必是登入 Email。").font(.footnote).foregroundStyle(.secondary)
                    }
                    .navigationTitle(editID == nil ? "新增帳號" : "重新命名")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) { Button("取消") { showEditor = false } }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("儲存") {
                                if let id = editID { store.rename(id, name) }
                                else if let id = store.add(name) { path.append(id) }
                                showEditor = false
                            }.disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || name.count > 60)
                        }
                    }
                }
                .presentationDetents([.medium])
            }
            .confirmationDialog("移除帳號名稱？", isPresented: Binding(get: { removeID != nil }, set: { if !$0 { removeID = nil } }), titleVisibility: .visible) {
                Button("移除", role: .destructive) { if let id = removeID { store.remove(id) }; removeID = nil }
                Button("取消", role: .cancel) { removeID = nil }
            } message: { Text("原有網站資料不會自動刪除。") }
        }
    }
}

@main
struct MuseManagerApp: App {
    var body: some Scene { WindowGroup { AccountList() } }
}
