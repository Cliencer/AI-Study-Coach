// SPDX-License-Identifier: AGPL-3.0-only
import SwiftUI

struct Welcome: View {
    @Environment(\.words) var t
    @EnvironmentObject var workspace: Workspace
    @EnvironmentObject var purchases: Purchases
    @EnvironmentObject var router: Router

    var body: some View {
        GeometryReader { bounds in
            ScrollView {
                VStack(spacing: 0) {
                    Spacer(minLength: 18)
                    AppEmblem()
                    Text(t("brand")).font(.largeTitle.bold()).multilineTextAlignment(.center)
                        .accessibilityAddTraits(.isHeader).padding(.top, 18)
                    if workspace.mode != .firstUse {
                        Button {
                            router.panel = .provider
                        } label: {
                            Label(
                                workspace.tutorName(t),
                                systemImage: workspace.hasTutor ? "checkmark.circle.fill" : "gearshape")
                        }.buttonStyle(.borderless).padding(.top, 12)
                    }
                    Spacer(minLength: 34)
                    VStack(alignment: .leading, spacing: 24) {
                        benefit("introPlan", "sparkles", .blue)
                        benefit("introQuiz", "checkmark.circle.fill", .green)
                        benefit("introReview", "clock.arrow.circlepath", .orange)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                    Spacer(minLength: 40)
                    VStack(spacing: 6) {
                        PrimaryAction(t("new"), "plus") {
                            router.startProject(workspace.library, purchases.access)
                        }.accessibilityIdentifier("createProject")
                        Button {
                            if workspace.save({ try $0.insert(t.example, entitlement: purchases.access) }) {
                                router.go()
                            }
                        } label: {
                            Text(t("startExample")).font(.headline).frame(maxWidth: .infinity, minHeight: 44)
                        }.buttonStyle(.borderless).accessibilityIdentifier("createExample")
                        Text(t(purchases.access.active(at: Date()) ? "samplePaid" : "exampleInfo"))
                            .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    }.padding(.bottom, 24)
                }.padding(.horizontal, 28)
                    .frame(maxWidth: 510, minHeight: bounds.size.height)
                    .frame(maxWidth: .infinity)
            }
        }.inlineTitle()
    }

    private func benefit(_ key: String, _ symbol: String, _ color: Color) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: symbol).font(.title.weight(.medium)).foregroundStyle(color)
                .frame(width: 36).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                Text(t(key)).font(.headline)
                Text(t(key + "Body")).font(.subheadline).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }.accessibilityElement(children: .combine)
    }
}

struct Dashboard: View {
    let project: Project
    let tab: SectionTab
    @Environment(\.words) var t
    @EnvironmentObject var workspace: Workspace
    @EnvironmentObject var router: Router

    var body: some View {
        Group {
            switch tab {
            case .learn: learning
            case .review: ReviewList(project: project)
            case .notes: notes
            }
        }.id(project.id)
    }

    private var learning: some View {
        StudyForm {
            Section {
                ProjectSummary(project: project)
                if let next = project.plan.next {
                    Button {
                        router.lesson = next.id
                    } label: {
                        Label(
                            t(next.attempts.isEmpty && project.plan.countLearned == 0 ? "first" : "next"),
                            systemImage: "play.fill"
                        )
                        .font(.headline).frame(maxWidth: .infinity, minHeight: 28)
                    }
                    .buttonStyle(.borderedProminent).controlSize(.large)
                    .accessibilityIdentifier("continue")
                    .accessibilityHint(next.title)
                } else if !project.plan.lessons.isEmpty {
                    Button {
                        router.go(.review)
                    } label: {
                        Label(t("review"), systemImage: "clock.arrow.circlepath")
                    }
                }
            }
            if project.plan.lessons.isEmpty {
                Section {
                    TutorAction(key: "generate") { tutor in
                        let result = try await tutor.plan(
                            title: project.title, goal: project.goal, baseline: project.baseline)
                        try Task.checkCancellation()
                        workspace.save { library in
                            try library.edit(project.id) {
                                guard $0.plan.lessons.isEmpty else { throw StudyError.invalidPlan }
                                $0.plan = result
                            }
                        }
                    }
                    addButton
                } header: {
                    Text(t("path"))
                } footer: {
                    Text(t("emptyPath"))
                }
            } else {
                Section(t("path")) {
                    ForEach(Array(project.plan.lessons.enumerated()), id: \.element.id) { i, lesson in
                        LessonRow(index: i, plan: project.plan, lesson: lesson)
                    }
                    addButton
                }
            }
            if !project.baseline.isEmpty {
                Section(t("baseline")) { Text(project.baseline).textSelection(.enabled) }
            }
        }
    }

    private var addButton: some View {
        Button {
            router.panel = .add
        } label: {
            Label(t("add"), systemImage: "plus")
        }
        .accessibilityIdentifier("addLesson")
    }

    private var notes: some View {
        let history = project.plan.lessons.filter { !$0.attempts.isEmpty || !$0.note.isEmpty }
        return StudyForm {
            Section(t("journal")) {
                if !project.journal.isEmpty {
                    Text(project.journal).textSelection(.enabled)
                }
                Button {
                    router.panel = .journal
                } label: {
                    Label(t(project.journal.isEmpty ? "write" : "edit"), systemImage: "square.and.pencil")
                }
            }
            if history.isEmpty {
                Section {
                    ContentUnavailableView(t("noNotes"), systemImage: "note.text", description: Text(t("noHistory")))
                }
            } else {
                ForEach(history) { lesson in
                    Section {
                        NavigationLink(value: lesson.id) {
                            Label(lesson.title, systemImage: "book")
                        }
                        if !lesson.note.isEmpty { Text(lesson.note).textSelection(.enabled) }
                        if !lesson.guidance.isEmpty {
                            DisclosureGroup(t("provider")) { Text(lesson.guidance).textSelection(.enabled) }
                        }
                        ForEach(Array(lesson.attempts.reversed().enumerated()), id: \.offset) { _, attempt in
                            AttemptRow(attempt: attempt)
                        }
                    }
                }
            }
        }
    }
}

struct ProjectSummary: View {
    let project: Project
    @Environment(\.words) var t
    var body: some View {
        let total = project.plan.lessons.count
        let completed = project.plan.countLearned
        VStack(alignment: .leading, spacing: 12) {
            Label(t("current"), systemImage: "folder.fill").font(.subheadline.weight(.medium)).foregroundStyle(.tint)
            Text(project.title).font(.title2.bold()).accessibilityAddTraits(.isHeader)
            Text(project.goal).foregroundStyle(.secondary).textSelection(.enabled)
            if total > 0 {
                VStack(alignment: .leading, spacing: 7) {
                    ProgressView(value: Double(completed), total: Double(total))
                        .tint(total == completed ? .green : .accentColor)
                        .accessibilityLabel(t("studyProgress"))
                    HStack {
                        Text(t(total == completed ? "complete" : "progress"))
                        Spacer()
                        Text("\(completed) / \(total)").monospacedDigit()
                    }.font(.footnote).foregroundStyle(.secondary)
                }
            }
        }.padding(.vertical, 6).frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct LessonRow: View {
    let index: Int
    let plan: Plan
    let lesson: Lesson
    @Environment(\.words) var t

    var body: some View {
        if plan.available(lesson) {
            NavigationLink(value: lesson.id) { row }
        } else {
            row.accessibilityElement(children: .combine)
        }
    }

    private var row: some View {
        let next = plan.next?.id == lesson.id
        let enabled = plan.available(lesson)
        return HStack(spacing: 14) {
            ZStack {
                if lesson.learned {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                } else if next {
                    Image(systemName: "play.circle.fill").foregroundStyle(.tint)
                } else {
                    Image(systemName: enabled ? "circle" : "lock.circle").foregroundStyle(.secondary)
                }
            }.font(.title2).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(lesson.title)
                    .font(next ? .headline : .body)
                    .foregroundStyle(enabled ? .primary : .secondary)
                Text(t(lesson.learned ? "progress" : (next ? "onward" : (enabled ? "available" : "locked"))))
                    .font(.caption).foregroundStyle(next ? Color.accentColor : .secondary)
            }
        }.padding(.vertical, 5).accessibilityValue("\(index + 1) / \(plan.lessons.count)")
    }
}

struct AttemptRow: View {
    let attempt: Attempt
    @Environment(\.words) var t
    @Environment(\.locale) var locale
    var body: some View {
        DisclosureGroup {
            Text(attempt.response.isEmpty ? t("skipped") : attempt.response.joined(separator: " · "))
            if let level = attempt.confidence {
                LabeledContent(t("confidence"), value: "\(level)%")
            }
            if !attempt.thinking.isEmpty { Text(attempt.thinking).foregroundStyle(.secondary) }
        } label: {
            Label {
                Text(attempt.date.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened).locale(locale)))
                    .font(.subheadline)
            } icon: {
                Image(systemName: attempt.correct ? "checkmark.circle.fill" : "arrow.counterclockwise.circle.fill")
                    .foregroundStyle(attempt.correct ? Color.green : .orange)
                    .accessibilityLabel(t(attempt.correct ? "correct" : "skipped"))
            }
        }
    }
}

struct ReviewList: View {
    let project: Project
    @EnvironmentObject var router: Router
    @Environment(\.words) var t

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let due = project.plan.review(at: context.date)
            let upcoming = project.plan.lessons.filter { ($0.nextReview ?? .distantPast) > context.date }
                .sorted { ($0.nextReview ?? .distantFuture) < ($1.nextReview ?? .distantFuture) }
            StudyForm {
                Section {
                    if let first = due.first {
                        LabeledContent(t("reviewDue"), value: String(due.count))
                        PrimaryAction(t("reviewNow"), "play.fill") { router.lesson = first.id }
                    } else {
                        ContentUnavailableView(
                            t("allClear"), systemImage: "checkmark.circle",
                            description: Text(t(upcoming.isEmpty ? "reviewEmpty" : "reviewText")))
                    }
                } header: {
                    Text(project.title)
                } footer: {
                    if !due.isEmpty { Text(t("reviewText")) }
                }
                if !due.isEmpty {
                    Section(t("reviewDue")) {
                        ForEach(due) { node in
                            NavigationLink(value: node.id) { Label(node.title, systemImage: "clock.arrow.circlepath") }
                        }
                    }
                }
                if !upcoming.isEmpty {
                    Section(t("scheduled")) {
                        ForEach(upcoming) { node in
                            NavigationLink(value: node.id) {
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(node.title)
                                    if let date = node.nextReview {
                                        Text(date, format: .dateTime.month().day().hour().minute())
                                            .font(.subheadline).foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
