// SPDX-License-Identifier: AGPL-3.0-only
import SwiftUI

struct AISettings: View {
    @EnvironmentObject private var router: Router
    var body: some View {
        AISetup(firstUse: false, finish: router.closePanel)
    }
}

// Used by the first launch, the AI settings page, and the connection sheet in a lesson.
struct AISetup: View {
    let firstUse: Bool
    let finish: () -> Void
    @Environment(\.words) private var t
    @EnvironmentObject private var workspace: Workspace
    @AppStorage("language") private var language = ""
    @State private var switchTo: TutorMode?

    var body: some View {
        StudyForm {
            if firstUse {
                Section {
                    VStack(spacing: 12) {
                        AppEmblem()
                        Text(t("setupTitle")).font(.title.bold()).accessibilityAddTraits(.isHeader)
                        Text(t("setupIntro")).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }.multilineTextAlignment(.center).padding(.vertical, 8).frame(maxWidth: .infinity)
                }.listRowBackground(Color.clear)
            } else {
                Section(t("currentService")) {
                    Label(workspace.tutorName(t), systemImage: workspace.hasTutor ? "checkmark.circle.fill" : "book")
                    if let provider = workspace.provider {
                        LabeledContent(t("model"), value: provider.model)
                        Text(provider.endpoint).font(.footnote).foregroundStyle(.secondary).textSelection(.enabled)
                        if let expiry = provider.validUntil, expiry <= Date() {
                            Text(t("expiredAuth")).foregroundStyle(.red)
                        }
                        Button(t("disconnect"), role: .destructive) { switchTo = .offline }
                    }
                }
            }
            Section {
                NavigationLink {
                    ServiceDirectory(finish: finish)
                } label: {
                    SetupOption(symbol: "key.fill", title: t("useKey"), detail: t("keySummary"))
                }.accessibilityIdentifier("chooseKey")
                NavigationLink {
                    AccountDirectory(finish: finish)
                } label: {
                    SetupOption(symbol: "person.crop.circle", title: t("useAccount"), detail: t("accountSummary"))
                }.accessibilityIdentifier("chooseAccount")
            } footer: {
                Text(t("providerBilling"))
            }
            Section {
                if Tutor.onDevice && workspace.mode != .device {
                    Button {
                        choose(.device)
                    } label: {
                        SetupOption(symbol: "iphone", title: t("localAI"), detail: t("localSummary"))
                    }.accessibilityIdentifier("useDevice")
                }
                if firstUse || workspace.mode == .device {
                    Button {
                        choose(.offline)
                    } label: {
                        Label(t(firstUse ? "skipSetup" : "offline"), systemImage: "book")
                    }.accessibilityIdentifier("skipSetup")
                }
            }
            #if PREVIEW
                if workspace.ephemeral {
                    Section {
                        Label(t("previewSession"), systemImage: "info.circle").font(.footnote).foregroundStyle(
                            .secondary)
                    }
                }
            #endif
            if firstUse { LegalLinks() }
        }
        .navigationTitle(firstUse ? "" : t("provider")).inlineTitle()
        .toolbar {
            if firstUse {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Picker(t("language"), selection: $language) {
                            Text(t("system")).tag("")
                            ForEach(Words.languages.indices, id: \.self) { i in
                                Text(Words.names[i]).tag(Words.languages[i])
                            }
                        }
                    } label: {
                        Label(t("language"), systemImage: "globe")
                    }
                    .accessibilityIdentifier("setupLanguage")
                }
            }
        }
        .confirmationDialog(
            t("disconnect"),
            isPresented: Binding(
                get: { switchTo != nil },
                set: { if !$0 { switchTo = nil } }), titleVisibility: .visible, presenting: switchTo
        ) { selection in
            Button(t("disconnect"), role: .destructive) { commit(selection) }
            Button(t("cancel"), role: .cancel) {}
        } message: { _ in
            Text(t("disconnectNote"))
        }
    }

    private func choose(_ selection: TutorMode) {
        if workspace.provider != nil { switchTo = selection } else { commit(selection) }
    }

    private func commit(_ selection: TutorMode) {
        do {
            try workspace.useLocal(selection)
            finish()
        } catch { workspace.problem = error as? StudyError ?? .keychain }
    }
}

private struct SetupOption: View {
    let symbol: String
    let title: String
    let detail: String
    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline).foregroundStyle(.primary)
                Text(detail).font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.leading).padding(.vertical, 5)
        } icon: {
            Image(systemName: symbol).foregroundStyle(.tint).font(.title3)
        }
    }
}

struct ServiceDirectory: View {
    let finish: () -> Void
    @Environment(\.words) private var t
    @EnvironmentObject private var workspace: Workspace
    @State private var query = ""
    var groups: [ServiceGroup] {
        t.code.hasPrefix("zh") ? [.mainland, .international, .platforms] : [.international, .platforms, .mainland]
    }

    var body: some View {
        List {
            ForEach(groups, id: \.self) { group in
                let matches = AIService.allCases.filter { $0.preset.group == group && $0.matches(query) }
                if !matches.isEmpty {
                    Section(t(group.rawValue)) {
                        ForEach(matches) { service in
                            NavigationLink {
                                ConnectionForm(service: service, account: false, finish: finish)
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(service.name(t.code))
                                        Text(service.preset.model).font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    if workspace.provider?.service == service {
                                        Image(systemName: "checkmark").foregroundStyle(.tint)
                                            .accessibilityLabel(t("currentService"))
                                    }
                                }
                            }.accessibilityIdentifier("service-" + service.rawValue)
                        }
                    }
                }
            }
            Section {
                NavigationLink {
                    ConnectionForm(service: nil, account: false, finish: finish)
                } label: {
                    Label(t("customService"), systemImage: "slider.horizontal.3")
                }.accessibilityIdentifier("service-custom")
            } footer: {
                Text(t("providerText"))
            }
        }
        .navigationTitle(t("selectService"))
        .searchable(text: $query, prompt: t("searchService"))
    }
}

struct AccountDirectory: View {
    let finish: () -> Void
    @Environment(\.words) private var t

    var body: some View {
        StudyForm {
            Section {
                ForEach(AccountLogin.choices) { service in
                    NavigationLink {
                        ConnectionForm(service: service, account: true, finish: finish)
                    } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(service.name(t.code)).font(.headline)
                            Text(t(service.rawValue + "Plan")).font(.subheadline).foregroundStyle(.secondary)
                            Text(t(AccountLogin.available(service) == nil ? "keyFromPortal" : "webLogin"))
                                .font(.caption).foregroundStyle(.tint)
                        }.padding(.vertical, 4)
                    }.accessibilityIdentifier("account-" + service.rawValue)
                }
            } footer: {
                Text(t("accountNote"))
            }
        }.navigationTitle(t("useAccount")).inlineTitle()
    }
}
