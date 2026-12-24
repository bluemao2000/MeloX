import SwiftUI
import WebKit

struct NeteaseAccountSignInView: View {
    @Environment(\.dismiss) private var dismiss
    let saveAccount: (String) async -> Void
    @State private var method = Method.qr
    @State private var website = false
    @State private var finishing = false
    @State private var acceptedTerms = false

    private enum Method { case qr, sms, cookie }

    var body: some View {
        VStack(spacing: 0) {
            if website {
                NeteaseWebSignInView(sms: false, onSignIn: finish)
            } else {
                Picker("ui.netease.login.method", selection: $method) {
                    Text("ui.netease.login.qr").tag(Method.qr)
                    Text("ui.netease.login.sms").tag(Method.sms)
                    Text(verbatim: "Cookie").tag(Method.cookie)
                }
                .pickerStyle(.segmented)
                .padding()
                switch method {
                case .qr: NeteaseQRSignInView(onSignIn: finish)
                case .cookie: NeteaseCookieSignInView(onSignIn: finish)
                case .sms:
                    if acceptedTerms {
                        NeteaseWebSignInView(sms: true, onSignIn: finish)
                    } else {
                        VStack(spacing: 16) {
                            Text("ui.netease.login.terms")
                                .multilineTextAlignment(.center)
                            Button("ui.netease.login.agree") { acceptedTerms = true }
                                .buttonStyle(.borderedProminent)
                        }
                        .padding()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            }
            Button(website ? "ui.netease.login.back" : "ui.netease.login.website") { website.toggle() }
                .padding()
        }
        .disabled(finishing)
        .overlay { if finishing { ProgressView() } }
        .navigationTitle("ui.account.login_netease")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("ui.common.cancel", role: .cancel) { dismiss() }
            }
        }
    }

    private func finish(_ cookie: String) async {
        guard !finishing, !Task.isCancelled else { return }
        finishing = true
        await saveAccount(cookie)
        dismiss()
    }
}

// Clear cookies left by versions which opened the login website in the default WebKit store.
@MainActor
enum NeteaseWebCookieStore {
    static func clear() async {
        let store = WKWebsiteDataStore.default().httpCookieStore
        for cookie in await store.allCookies() {
            let host = cookie.domain.trimmingCharacters(in: CharacterSet(charactersIn: ".")).lowercased()
            if host == "163.com" || host.hasSuffix(".163.com") { await store.deleteCookie(cookie) }
        }
    }
}


struct NeteaseCookieSignInView: View {
    let onSignIn: (String) async -> Void
    @State private var text = ""
    @State private var message: String?
    @State private var busy = false

    var body: some View {
        VStack(spacing: 16) {
            Text(verbatim: "在电脑浏览器登录 music.163.com 后，按 F12 打开开发者工具，在 Application（应用程序）→ Cookies 里找到 MUSIC_U，把它的值粘贴到下面。")
                .multilineTextAlignment(.center)
            TextField("MUSIC_U", text: $text)
                .textFieldStyle(.roundedBorder)
                .autocorrectionDisabled()
            #if os(iOS)
                .textInputAutocapitalization(.never)
            #endif
            if let message {
                Text(verbatim: message).foregroundColor(.red).multilineTextAlignment(.center)
            }
            Button("登录") { Task { await submit() } }
                .buttonStyle(.borderedProminent)
                .disabled(busy || text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            if busy { ProgressView() }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func submit() async {
        busy = true
        message = nil
        defer { busy = false }
        var value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if let range = value.range(of: "MUSIC_U=") {
            value = String(value[range.upperBound...])
            if let semi = value.firstIndex(of: ";") { value = String(value[..<semi]) }
            value = value.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        do {
            let cookie = try await NeteaseLoginSession().verifiedCookie("MUSIC_U=\(value)")
            await onSignIn(cookie)
        } catch {
            message = error.localizedDescription
        }
    }
}
