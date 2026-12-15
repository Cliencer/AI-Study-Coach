// SPDX-License-Identifier: AGPL-3.0-only
import SwiftUI

struct PanelView: View {
    let panel: Panel
    @EnvironmentObject var router: Router
    @EnvironmentObject var workspace: Workspace
    @EnvironmentObject var purchases: Purchases
    @Environment(\.words) var t

    var body: some View {
        NavigationStack {
            switch panel {
            case .settings:
                SettingsView().toolbar { ClosePanel() }
            case .plus:
                Paywall().toolbar { ClosePanel() }
            case .provider:
                AISetup(firstUse: false, finish: router.closePanel).toolbar { ClosePanel() }
            case .projects:
                List {
                    ProjectRows()
                    Section {
                        Button {
                            router.startProject(workspace.library, purchases.access)
                        } label: {
                            Label(t("new"), systemImage: "plus")
                        }.accessibilityIdentifier("sheetCreate")
                    }
                }
                #if os(iOS)
                    .listStyle(.insetGrouped)
                #endif
                .navigationTitle(t("projects")).inlineTitle().toolbar { ClosePanel() }
            case .new, .edit:
                ProjectForm(item: panel == .edit ? workspace.library.current : nil)
            case .journal, .lessonNote:
                if let project = workspace.library.current {
                    let node = panel == .lessonNote ? project.plan.lessons.first { $0.id == router.lesson } : nil
                    NoteForm(project: project, node: node)
                }
            case .add:
                if let project = workspace.library.current { AddLesson(project: project) }
            }
        }
        #if os(macOS)
            .frame(minWidth: 430, idealWidth: 490, minHeight: 520, idealHeight: 630)
        #else
            .presentationDetents(panel == .projects ? [.medium, .large] : [.large])
            .presentationDragIndicator(.automatic)
        #endif
        .alert(
            t("error"),
            isPresented: Binding(get: { workspace.problem != nil }, set: { if !$0 { workspace.problem = nil } })
        ) {
            Button(t("close"), role: .cancel) {}
        } message: {
            Text(t(workspace.problem?.rawValue ?? "error"))
        }
    }
}

struct ProjectForm: View {
    let item: Project?
    @State private var title: String
    @State private var goal: String
    @State private var baseline: String
    @Environment(\.words) var t
    @EnvironmentObject var workspace: Workspace
    @EnvironmentObject var router: Router
    @EnvironmentObject var purchases: Purchases
    @FocusState private var focus: Field?
    private enum Field { case name, goal }

    init(item: Project?) {
        self.item = item
        _title = State(initialValue: item?.title ?? "")
        _goal = State(initialValue: item?.goal ?? "")
        _baseline = State(initialValue: item?.baseline ?? "")
    }
    private var changed: Bool {
        title != (item?.title ?? "") || goal != (item?.goal ?? "") || baseline != (item?.baseline ?? "")
    }
    var body: some View {
        StudyForm {
            Section(t("name")) {
                TextField(t("nameHint"), text: $title)
                    .focused($focus, equals: .name).accessibilityLabel(t("name"))
                    .accessibilityIdentifier("projectName")
                    .submitLabel(.next).onSubmit { focus = .goal }
            }
            Section(t("goal")) {
                TextField(t("goalHint"), text: $goal, axis: .vertical).lineLimit(3...8)
                    .focused($focus, equals: .goal).accessibilityLabel(t("goal"))
                    .accessibilityIdentifier("projectGoal")
            }
            Section {
                TextField(t("optional"), text: $baseline, axis: .vertical).lineLimit(2...6)
                    .accessibilityLabel(t("baseline"))
            } header: {
                Text(t("baseline"))
            } footer: {
                if item == nil && !purchases.access.active(at: Date()) { Text(t("slot")) }
            }
        }.navigationTitle(t(item == nil ? "new" : "editProject"))
            .modifier(EditActions(changed: changed, valid: !title.clean.isEmpty && !goal.clean.isEmpty, save: save))
    }

    private func save() {
        let ok = workspace.save { library in
            if let item {
                try library.edit(item.id) {
                    $0.title = title.clean
                    $0.goal = goal.clean
                    $0.baseline = baseline.clean
                }
            } else {
                let project = Project(
                    title: title.clean, goal: goal.clean, baseline: baseline.clean, plan: Plan(lessons: []))
                try library.insert(project, entitlement: purchases.access)
            }
        }
        if ok {
            router.go()
            router.closePanel()
        }
    }
}

struct NoteForm: View {
    let project: Project
    let node: Lesson?
    @EnvironmentObject var workspace: Workspace
    @EnvironmentObject var router: Router
    @Environment(\.words) var t
    @State private var text: String

    init(project: Project, node: Lesson?) {
        self.project = project
        self.node = node
        _text = State(initialValue: node?.note ?? project.journal)
    }

    var body: some View {
        StudyForm {
            Section {
                TextEditor(text: $text).frame(minHeight: 250)
                    .accessibilityLabel(t("notes"))
            } header: {
                Text(node?.title ?? project.title)
            } footer: {
                if text.isEmpty { Text(t("journalHint")) }
            }
        }
        .navigationTitle(t(node == nil ? "journal" : "lessonNote"))
        .modifier(EditActions(changed: text != (node?.note ?? project.journal), valid: true, save: save))
    }

    private func save() {
        if workspace.save({ library in
            if let node {
                try library.editLesson(project.id, node.id) { $0.note = text.clean }
            } else {
                try library.edit(project.id) { $0.journal = text.clean }
            }
        }) {
            router.closePanel()
        }
    }
}

struct AddLesson: View {
    let project: Project
    @EnvironmentObject var workspace: Workspace
    @EnvironmentObject var router: Router
    @Environment(\.words) var t
    @State private var title = ""
    @State private var concept = ""
    @State private var question = ""
    @State private var right = ""
    @State private var wrong = ""
    @State private var reason = ""
    @State private var dependency = ""

    var fields: [String] { [title, concept, question, right, wrong, reason] }
    var body: some View {
        StudyForm {
            Section(t("addToPath")) {
                TextField(t("lessonName"), text: $title)
                if !project.plan.lessons.isEmpty {
                    Picker(t("prerequisite"), selection: $dependency) {
                        Text(t("none")).tag("")
                        ForEach(project.plan.lessons) { node in Text(node.title).tag(node.id) }
                    }
                }
                TextField(t("concept"), text: $concept, axis: .vertical).lineLimit(3...8)
            }
            Section(t("selfTest")) {
                TextField(t("question"), text: $question, axis: .vertical).lineLimit(2...5)
                TextField(t("right"), text: $right, axis: .vertical)
                TextField(t("wrong"), text: $wrong, axis: .vertical)
                TextField(t("why"), text: $reason, axis: .vertical).lineLimit(2...6)
            }
        }.navigationTitle(t("add"))
            .modifier(
                EditActions(
                    changed: fields.contains { !$0.isEmpty } || !dependency.isEmpty,
                    valid: fields.allSatisfy { !$0.clean.isEmpty }, save: save))
    }
    private func save() {
        let quiz = Quiz(
            question: question.clean, options: [right.clean, wrong.clean],
            answers: [right.clean], explanation: reason.clean)
        let node = Lesson(
            id: UUID().uuidString, title: title.clean, requires: dependency.isEmpty ? [] : [dependency],
            concept: concept.clean, quiz: quiz)
        if workspace.save({ library in
            try library.edit(project.id) { $0.plan.lessons.append(node) }
        }) {
            router.closePanel()
        }
    }
}
