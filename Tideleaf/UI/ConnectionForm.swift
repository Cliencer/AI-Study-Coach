// SPDX-License-Identifier: AGPL-3.0-only
import AuthenticationServices
import SwiftUI

struct ConnectionForm: View {
    let service: AIService?
    let account: Bool
    let finish: () -> Void
    @Environment(\.words) private var t
    @EnvironmentObject private var workspace: Workspace
    @Environment(\.openURL) private var openURL
    @Environment(\.webAuthenticationSession) private var authentication
    @State private var key = ""
    @State private var model = ""
    @State private var endpoint = ""
    @State private var code = ""
    @State private var pending: AccountLogin?
    @State private var granted: Provider?
    @State private var issue: StudyError?
    @State private var work: Task<Void, Never>?
    @State private var advanced = false
    private var showVerification: Bool { !handoff || pending != nil || granted != nil }
    @FocusState private var editing: Bool

    private var login: AccountLogin? {
        guard account, let service else { return nil }
        return AccountLogin.available(service)
    }
    private var handoff: Bool { account && service == .openrouter && login?.callback == nil }
    private var active: Bool { work != nil }
    private var ready: Bool {
        if granted != nil { return true }
        if login != nil { return !handoff || (pending != nil && !code.clean.isEmpty) }
        return !key.clean.isEmpty && (service != nil || (!model.clean.isEmpty && !endpoint.clean.isEmpty))
    }
    private var title: String { service?.name(t.code) ?? t("customService") }

    var body: some View {
        StudyForm {
            if let service {
                Section {
                    LabeledContent(
                        t("model"), value: advanced && !model.clean.isEmpty ? model.clean : service.preset.model)
                    Text(URL(string: service.preset.endpoint)?.host ?? "").font(.footnote).foregroundStyle(.secondary)
                } header: {
                    #if os(macOS)
                        Text(title)
                    #endif
                } footer: {
                    if account {
                        Text(t(service.rawValue + "Plan"))
                    } else if service == .openai || service == .claude || service == .gemini {
                        Text(t("apiBilling"))
                    }
                }
            }
            if granted == nil {
                if handoff { authorizationCode } else if login == nil { keyInput }
            }
            Section {
                if let issue {
                    Label(
                        t(issue == .invalidReply ? "probeFailed" : issue.rawValue),
                        systemImage: "exclamationmark.circle"
                    )
                    .foregroundStyle(.red).font(.subheadline).accessibilityIdentifier("connectIssue")
                }
                if active {
                    HStack {
                        ProgressView()
                        Text(t("connecting"))
                        Spacer()
                        Button(t("cancel")) { work?.cancel() }.buttonStyle(.borderless)
                    }
                } else if showVerification {
                    let useBrowser = login != nil && !handoff && granted == nil
                    PrimaryAction(
                        t(useBrowser ? "loginConnect" : "verifyConnect"),
                        useBrowser ? "person.crop.circle" : "checkmark.shield"
                    ) { connect() }
                    .disabled(!ready).accessibilityIdentifier("verifyConnect")
                    if granted != nil {
                        Button(t("startOver")) { resetLogin() }
                    }
                }
            } header: {
                if showVerification { Text(t("probeNotice")).textCase(nil).foregroundStyle(.secondary) }
            } footer: {
                VStack(alignment: .leading, spacing: 8) {
                    #if PREVIEW
                        Text(t(workspace.ephemeral ? "previewSession" : "keySafety"))
                    #else
                        Text(t("keySafety"))
                    #endif
                    if workspace.provider != nil { Text(t("replaceService")) }
                }
            }
        }
        .navigationTitle(title).inlineTitle()
        .onDisappear {
            work?.cancel()
            key = ""
            resetLogin()
        }
        .onAppear {
            if service == nil, let previous = workspace.provider, previous.service == nil {
                endpoint = previous.endpoint
                model = previous.model
            }
        }
    }

    @ViewBuilder private var keyInput: some View {
        Section {
            if service == nil {
                TextField("https://…/v1/chat/completions", text: $endpoint, axis: .vertical)
                    .accessibilityLabel(t("endpoint")).accessibilityIdentifier("customEndpoint")
                    .onChange(of: endpoint) { _, _ in
                        key = ""
                        issue = nil
                    }
                    #if os(iOS)
                        .keyboardType(.URL)
                    #endif
                TextField(t("model"), text: $model).accessibilityIdentifier("customModel")
            }
            SecureField(t("pasteKey"), text: $key).focused($editing)
                .privacySensitive().accessibilityLabel(t("api")).accessibilityIdentifier("apiKey")
                .onChange(of: key) { _, _ in issue = nil }
            if let service {
                Link(destination: service.preset.console) {
                    Label(t(account ? "loginGetKey" : "getKey"), systemImage: "arrow.up.right.square")
                }
                .accessibilityIdentifier("keyPortal")
            }
        } header: {
            Text(t(service == nil ? "customService" : "api"))
        } footer: {
            if account { Text(t("accountKeyHelp")) } else if service == nil { Text(t("providerText")) }
        }
        .autocorrectionDisabled().disabled(active)
        #if os(iOS)
            .textInputAutocapitalization(.never)
        #endif
        if service != nil
            && (advanced || issue == .unavailableModel || issue == .accessDenied || issue == .invalidReply)
        {
            Section {
                DisclosureGroup(t("alternateModel"), isExpanded: $advanced) {
                    TextField(t("model"), text: $model).autocorrectionDisabled()
                        #if os(iOS)
                            .textInputAutocapitalization(.never)
                        #endif
                }
            }.disabled(active)
        }
    }

    private var authorizationCode: some View {
        Section {
            if pending == nil {
                PrimaryAction(t("openLogin"), "safari", action: openLogin)
                    .accessibilityIdentifier("browserLogin")
            } else {
                Button(t("reopenLogin"), action: openLogin).accessibilityIdentifier("browserLogin")
            }
            if pending != nil {
                SecureField(t("authCode"), text: $code).focused($editing).privacySensitive().autocorrectionDisabled()
                    .accessibilityIdentifier("authCode")
                    #if os(iOS)
                        .textInputAutocapitalization(.never)
                    #endif
            }
        } footer: {
            Text(t("openrouterCode"))
        }
        .disabled(active)
    }

    private func openLogin() {
        guard let attempt = login else { return }
        resetLogin()
        pending = attempt
        openURL(attempt.authorization) { accepted in
            if !accepted {
                pending = nil
                issue = .authFailed
            }
        }
    }

    private func resetLogin() {
        pending = nil
        code = ""
        granted = nil
        issue = nil
    }

    private func connect() {
        guard ready, !active else { return }
        editing = false
        issue = nil
        work = Task { @MainActor in
            defer { work = nil }
            do {
                let connection = try await candidate()
                try Task.checkCancellation()
                try await workspace.connect(connection)
                key = ""
                resetLogin()
                finish()
            } catch is CancellationError {
                return
            } catch let error as ASWebAuthenticationSessionError where error.code == .canceledLogin {
                return
            } catch {
                guard !Task.isCancelled else { return }
                issue = error as? StudyError ?? .authFailed
                if issue == .authFailed {
                    code = ""
                    pending = nil
                }
            }
        }
    }

    @MainActor private func candidate() async throws -> Provider {
        if let granted { return granted }
        if let attempt = pending ?? login {
            let userCode: String
            if let callback = attempt.callback {
                let url: URL
                if #available(iOS 17.4, macOS 14.4, *), callback.scheme == "https", let host = callback.host {
                    url = try await authentication.authenticate(
                        using: attempt.authorization,
                        callback: .https(host: host, path: callback.path), additionalHeaderFields: [:])
                } else if let scheme = callback.scheme, scheme == "app.tideleaf.study" {
                    url = try await authentication.authenticate(using: attempt.authorization, callbackURLScheme: scheme)
                } else {
                    throw StudyError.authFailed
                }
                userCode = try attempt.code(from: url)
            } else {
                userCode = code.clean
            }
            try Task.checkCancellation()
            let result = try await attempt.exchange(code: userCode)
            try Task.checkCancellation()
            code = ""
            pending = nil
            granted = result
            return result
        }
        if let service {
            var connection = service.connection(key: key)
            if advanced && !model.clean.isEmpty { connection.model = model.clean }
            return connection
        }
        return Provider(endpoint: endpoint.clean, model: model.clean, key: key.clean)
    }
}
