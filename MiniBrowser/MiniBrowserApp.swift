
import SwiftUI
import WebKit

@main
struct MiniBrowserApp: App {
    var body: some Scene {
        WindowGroup {
            BrowserView()
                .preferredColorScheme(.dark)
        }
    }
}

struct BrowserView: View {
    @State private var address = "https://www.google.com"
    @State private var currentURL = URL(string: "https://www.google.com")!
    @State private var reloadID = UUID()
    @State private var tabs = ["https://www.google.com"]
    @State private var selectedTab = 0

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Image(systemName: "globe")
                    .foregroundColor(.red)

                TextField("Адрес или поиск", text: $address)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    .submitLabel(.go)
                    .onSubmit { navigate() }

                Button(action: navigate) {
                    Image(systemName: "arrow.right.circle.fill")
                        .font(.title2)
                        .foregroundColor(.red)
                }
            }
            .padding(12)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .padding(10)

            BrowserWebView(url: currentURL, reloadID: reloadID)
                .id(selectedTab)

            HStack {
                Button {
                    NotificationCenter.default.post(name: .goBack, object: nil)
                } label: {
                    Image(systemName: "chevron.left")
                }

                Spacer()

                Button {
                    NotificationCenter.default.post(name: .goForward, object: nil)
                } label: {
                    Image(systemName: "chevron.right")
                }

                Spacer()

                Button {
                    reloadID = UUID()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }

                Spacer()

                Button {
                    tabs.append("https://www.google.com")
                    selectedTab = tabs.count - 1
                    currentURL = URL(string: tabs[selectedTab])!
                    address = tabs[selectedTab]
                    reloadID = UUID()
                } label: {
                    Image(systemName: "plus.square")
                }
            }
            .font(.title2)
            .padding(18)
            .background(Color(.secondarySystemBackground))
        }
        .background(Color.black)
    }

    func navigate() {
        let value = address.trimmingCharacters(in: .whitespaces)

        guard !value.isEmpty else { return }

        let target: URL

        if value.contains(" ") || (!value.contains(".") && !value.contains("://")) {
            let query = value.addingPercentEncoding(
                withAllowedCharacters: .urlQueryAllowed
            ) ?? value

            target = URL(string: "https://www.google.com/search?q=" + query)!
        } else {
            let formatted = value.contains("://") ? value : "https://" + value

            guard let url = URL(string: formatted),
                  ["https", "http"].contains(url.scheme?.lowercased() ?? "") else {
                return
            }

            target = url
        }

        currentURL = target
        address = target.absoluteString

        if tabs.indices.contains(selectedTab) {
            tabs[selectedTab] = target.absoluteString
        }

        reloadID = UUID()
    }
}

extension Notification.Name {
    static let goBack = Notification.Name("goBack")
    static let goForward = Notification.Name("goForward")
}

struct BrowserWebView: UIViewRepresentable {
    let url: URL
    let reloadID: UUID

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let web = WKWebView()
        web.allowsBackForwardNavigationGestures = true

        context.coordinator.web = web

        NotificationCenter.default.addObserver(
            context.coordinator,
            selector: #selector(Coordinator.back),
            name: .goBack,
            object: nil
        )

        NotificationCenter.default.addObserver(
            context.coordinator,
            selector: #selector(Coordinator.forward),
            name: .goForward,
            object: nil
        )

        web.load(URLRequest(url: url))
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {
        if context.coordinator.lastID != reloadID {
            context.coordinator.lastID = reloadID

            if web.url != url {
                web.load(URLRequest(url: url))
            } else {
                web.reload()
            }
        }
    }

    class Coordinator: NSObject {
        weak var web: WKWebView?
        var lastID = UUID()

        @objc func back() {
            if web?.canGoBack == true {
                web?.goBack()
            }
        }

        @objc func forward() {
            if web?.canGoForward == true {
                web?.goForward()
            }
        }

        deinit {
            NotificationCenter.default.removeObserver(self)
        }
    }
}
