// SPDX-License-Identifier: AGPL-3.0-only
import SwiftUI

private struct WordsKey: EnvironmentKey { static let defaultValue = Words() }
extension EnvironmentValues {
    var words: Words {
        get { self[WordsKey.self] }
        set { self[WordsKey.self] = newValue }
    }
}

enum SectionTab: String, CaseIterable, Identifiable {
    case learn, review, notes
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .learn: return "book"
        case .review: return "clock.arrow.circlepath"
        case .notes: return "note.text"
        }
    }
}

enum Panel: String, Identifiable {
    case projects, new, edit, add, journal, lessonNote, settings, plus, provider
    var id: String { rawValue }
}

// Keep an in-progress response when a size class change rebuilds the navigation shell.
final class LessonDraft: ObservableObject {
    @Published var choices = Set<String>()
    @Published var confidence: Double = 70
    @Published var reasoning = ""
    @Published var result: Attempt?
    @Published var incidentAngle: Double = 42
}

final class Router: ObservableObject {
    @Published var tab: SectionTab = .learn
    @Published var panel: Panel?
    private(set) var draft = LessonDraft()
    @Published var lesson: String? {
        willSet { if newValue != lesson { draft = LessonDraft() } }
    }
    @Published var deletion: Project?

    func go(_ tab: SectionTab = .learn) {
        lesson = nil
        self.tab = tab
    }

    // A lesson is one level down. "Next" replaces the current lesson. The system back
    // gesture therefore always returns to the originating tab instead of replaying the course.
    func path(for section: SectionTab) -> Binding<[String]> {
        Binding(
            get: {
                guard self.tab == section, let lesson = self.lesson else { return [] }
                return [lesson]
            },
            set: { path in
                if self.tab == section { self.lesson = path.last }
            })
    }

    func closePanel() { panel = nil }

    func startProject(_ library: Library, _ entitlement: Entitlement) {
        panel = entitlement.mayCreate(count: library.projects.count) ? .new : .plus
    }
}

extension View {
    @ViewBuilder func inlineTitle() -> some View {
        #if os(iOS)
            self.navigationBarTitleDisplayMode(.inline)
        #else
            self
        #endif
    }

    @ViewBuilder func lessonChrome() -> some View {
        #if os(iOS)
            self.navigationBarTitleDisplayMode(.inline).toolbar(.hidden, for: .tabBar)
        #else
            self
        #endif
    }
}

// SwiftUI supplies the grouped backgrounds, row separators, colors and keyboard behavior.
struct StudyForm<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var body: some View {
        Form { content() }
            .formStyle(.grouped)
            .scrollDismissesKeyboard(.interactively)
    }
}

struct PrimaryAction: View {
    let title: String
    let icon: String
    let action: () -> Void

    init(_ title: String, _ icon: String, action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.action = action
    }
    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon).font(.headline).frame(maxWidth: .infinity, minHeight: 28)
        }.buttonStyle(.borderedProminent).controlSize(.large)
    }
}

struct ClosePanel: ToolbarContent {
    @Environment(\.words) var t
    @EnvironmentObject var router: Router
    var body: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button(action: router.closePanel) {
                Label(t("close"), systemImage: "xmark")
            }.keyboardShortcut(.cancelAction).accessibilityIdentifier("closePanel")
        }
    }
}

struct EditActions: ViewModifier {
    @Environment(\.words) var t
    @EnvironmentObject var router: Router
    @State private var discard = false
    let changed: Bool
    let valid: Bool
    let save: () -> Void

    func body(content: Content) -> some View {
        content.inlineTitle().interactiveDismissDisabled(changed).toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(t("cancel")) {
                    if changed { discard = true } else { router.closePanel() }
                }.keyboardShortcut(.cancelAction)
                    .confirmationDialog(t("unsaved"), isPresented: $discard, titleVisibility: .visible) {
                        Button(t("discard"), role: .destructive, action: router.closePanel)
                        Button(t("keepEditing"), role: .cancel) {}
                    }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(t("save"), action: save).keyboardShortcut(.defaultAction)
                    .disabled(!valid).accessibilityIdentifier("saveForm")
            }
        }
    }
}

struct TutorAction: View {
    @Environment(\.words) var t
    @EnvironmentObject var workspace: Workspace
    @EnvironmentObject var router: Router
    let key: String
    let action: (Tutor) async throws -> Void
    @State private var confirm = false
    @State private var error: StudyError?
    @State private var work: Task<Void, Never>?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if work != nil {
                HStack {
                    ProgressView().controlSize(.small)
                    Text(t(key))
                    Spacer()
                    Button(t("cancel")) { work?.cancel() }
                }
            } else if workspace.hasTutor {
                Button {
                    if workspace.provider == nil { run() } else { confirm = true }
                } label: {
                    Label(t(key), systemImage: "sparkles")
                }
                Text(t("aiNotice")).font(.footnote).foregroundStyle(.secondary)
            } else {
                Button {
                    router.panel = .provider
                } label: {
                    Label(t("connect"), systemImage: "sparkles")
                }
            }
            if let error {
                Text(t(error.rawValue)).foregroundStyle(.red)
                if workspace.provider != nil {
                    Button(t("connect")) { router.panel = .provider }
                }
            }
        }
        .buttonStyle(.borderless)
        .onDisappear { work?.cancel() }
        .alert(t("provider"), isPresented: $confirm) {
            Button(t("send")) { run() }
            Button(t("cancel"), role: .cancel) {}
        } message: {
            Text(t("remoteWarning") + "\n" + (workspace.provider?.endpoint ?? ""))
        }
    }

    func run() {
        error = nil
        work = Task { @MainActor in
            defer { work = nil }
            do { try await action(Tutor(provider: workspace.provider, language: t.code)) } catch {
                if !Task.isCancelled { self.error = error as? StudyError ?? .modelFailed }
            }
        }
    }
}
