// SPDX-License-Identifier: AGPL-3.0-only
import StoreKit
import SwiftUI

struct SettingsView: View {
    @Environment(\.words) var t
    @EnvironmentObject var workspace: Workspace
    @EnvironmentObject var purchases: Purchases
    @AppStorage("language") private var language = ""

    var body: some View {
        StudyForm {
            Section {
                NavigationLink {
                    Paywall()
                } label: {
                    HStack(spacing: 14) {
                        AppEmblem().scaleEffect(0.62).frame(width: 62, height: 68)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(t("plus")).font(.headline)
                            Text(t(purchases.access.active(at: Date()) ? "active" : "upgrade"))
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                }.accessibilityIdentifier("plusSettings")
            }
            Section {
                NavigationLink {
                    AISettings()
                } label: {
                    LabeledContent {
                        Text(workspace.tutorName(t)).lineLimit(1)
                    } label: {
                        Label(t("provider"), systemImage: "sparkles")
                    }
                }
                .accessibilityIdentifier("configureAI")
                Picker(selection: $language) {
                    Text(t("system")).tag("")
                    ForEach(Words.languages.indices, id: \.self) { i in
                        Text(Words.names[i]).tag(Words.languages[i])
                    }
                } label: {
                    Label(t("language"), systemImage: "globe")
                }
                .accessibilityIdentifier("language")
            } footer: {
                Text(t("languageNote"))
            }
            LegalLinks()
        }.navigationTitle(t("settings")).inlineTitle()
    }
}

struct Paywall: View {
    @Environment(\.words) var t
    @EnvironmentObject var purchases: Purchases

    var body: some View {
        StudyForm {
            Section {
                VStack(spacing: 12) {
                    AppEmblem()
                    Text(t(purchases.access.active(at: Date()) ? "active" : "upgrade")).font(.title2.bold())
                    Text(t("benefits")).font(.subheadline).foregroundStyle(.secondary)
                        .accessibilityIdentifier("plusBenefits")
                }.multilineTextAlignment(.center).padding(.vertical, 12).frame(maxWidth: .infinity)
            }
            #if PREVIEW
                Section { Text(t("plusPreview")).foregroundStyle(.secondary) }
            #else
                Section {
                    if purchases.access.active(at: Date()) {
                        Label(t(purchases.access.lifetime ? "lifetime" : "monthly"), systemImage: "checkmark.seal.fill")
                            .foregroundStyle(.green)
                    } else {
                        ForEach(Offer.allCases, id: \.self) { offer in
                            if let product = purchases.products[offer] {
                                Button {
                                    Task { await purchases.buy(offer) }
                                } label: {
                                    LabeledContent {
                                        Text(product.displayPrice).font(.headline).foregroundStyle(.tint)
                                    } label: {
                                        Label(
                                            t(offer == .monthly ? "monthly" : "lifetime"),
                                            systemImage: offer == .monthly ? "calendar" : "infinity")
                                    }
                                    .frame(minHeight: 44)
                                }
                                .disabled(purchases.busy || !purchases.ready)
                                .accessibilityIdentifier(offer == .monthly ? "monthly" : "lifetime")
                            }
                        }
                    }
                    if purchases.busy { ProgressView().frame(maxWidth: .infinity) }
                    if let key = purchases.message {
                        Text(t(key)).font(.subheadline)
                        if key == "noProducts" || key == "storeError" {
                            Button(t("retry")) { Task { await purchases.load() } }.disabled(purchases.busy)
                        }
                    }
                } header: {
                    Text(t("plans"))
                } footer: {
                    Text(t("renew"))
                }
                Section {
                    Button(t("restore")) { Task { await purchases.restore() } }.disabled(purchases.busy)
                    Link(t("manage"), destination: URL(string: "https://apps.apple.com/account/subscriptions")!)
                }
            #endif
            LegalLinks()
        }.navigationTitle(t("plus")).inlineTitle()
            #if !PREVIEW
                .task { await purchases.load() }
            #endif
    }
}

struct LegalLinks: View {
    @Environment(\.words) var t
    var body: some View {
        Section {
            NavigationLink {
                LegalPage(key: "privacy")
            } label: {
                Label(t("privacy"), systemImage: "hand.raised")
            }
            NavigationLink {
                LegalPage(key: "terms")
            } label: {
                Label(t("terms"), systemImage: "doc.text")
            }
            NavigationLink {
                LegalPage(key: "source")
            } label: {
                Label(t("source"), systemImage: "chevron.left.forwardslash.chevron.right")
            }
        }
    }
}

struct LegalPage: View {
    var key: String
    @Environment(\.words) var t
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if key == "privacy" {
                    Text(t("privacyBody"))
                    Text(t("connectionPrivacy"))
                    Text(t("remoteWarning"))
                } else {
                    if key == "terms" {
                        Text(t("slot"))
                        Text(t("benefits"))
                        Text(t("renew"))
                    }
                    Text(t("licenseNote")).font(.headline)
                    if let path = Bundle.main.url(forResource: "AIStudyCoach-Source", withExtension: "zip") {
                        ShareLink(item: path) { Label(t("export"), systemImage: "square.and.arrow.up") }
                            .buttonStyle(.bordered)
                    }
                    ForEach(["NOTICE", "LICENSE"], id: \.self) { name in
                        if let url = Bundle.main.url(forResource: name, withExtension: nil),
                            let text = try? String(contentsOf: url, encoding: .utf8)
                        {
                            Text(verbatim: text).font(.system(.footnote, design: .monospaced))
                        }
                    }
                }
            }.lineSpacing(4).textSelection(.enabled).padding(22)
        }.navigationTitle(t(key)).inlineTitle()
    }
}
