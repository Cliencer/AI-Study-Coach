// SPDX-License-Identifier: AGPL-3.0-only
import SwiftUI

struct LessonScreen: View {
    let project: Project
    let lesson: Lesson
    let review: Bool
    @EnvironmentObject var workspace: Workspace
    @EnvironmentObject var router: Router
    @Environment(\.words) var t
    @Environment(\.dynamicTypeSize) var type
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @ObservedObject var draft: LessonDraft
    @FocusState private var keyboard: Bool

    var body: some View {
        GeometryReader { geo in
            // Use the actual detail-column width, including during iPad multitasking.
            if geo.size.width >= 760 && !type.isAccessibilitySize && !review {
                HStack(spacing: 0) {
                    StudyForm {
                        concept
                        Connections(lesson: lesson, plan: project.plan)
                    }.frame(width: geo.size.width * 0.45)
                    Divider()
                    questionForm(separate: true)
                }
            } else {
                questionForm(separate: false)
            }
        }
        .navigationTitle(review ? t("review") : lesson.title)
        .lessonChrome()
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    router.panel = .lessonNote
                } label: {
                    Label(t("lessonNote"), systemImage: "square.and.pencil")
                }
                .accessibilityIdentifier("lessonNote")
            }
            #if os(iOS)
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button(t("done")) { keyboard = false }
                }
            #endif
        }
    }

    private func questionForm(separate: Bool) -> some View {
        ScrollViewReader { reader in
            StudyForm {
                if !separate && !review { concept }
                if let result = draft.result {
                    feedback(result)
                    if review { concept }
                    if !separate { Connections(lesson: lesson, plan: project.plan) }
                } else {
                    exercise
                }
            }.onChange(of: draft.result) { _, answer in
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) {
                    reader.scrollTo(answer == nil ? "question" : "verdict", anchor: .top)
                }
            }
        }
    }

    @ViewBuilder private var concept: some View {
        let step = (project.plan.lessons.firstIndex { $0.id == lesson.id } ?? 0) + 1
        Section {
            VStack(alignment: .leading, spacing: 10) {
                Text(lesson.title).font(.title2.bold()).accessibilityAddTraits(.isHeader)
                Text(lesson.concept).lineSpacing(4).textSelection(.enabled)
            }.padding(.vertical, 6).frame(maxWidth: .infinity, alignment: .leading)
        } header: {
            Text("\(t("concept"))  ·  \(step) / \(project.plan.lessons.count)")
        }
        if lesson.experiment == .refraction {
            Section(t("experiment")) { RefractionLab(incident: $draft.incidentAngle) }
        }
        if !lesson.note.isEmpty {
            Section(t("lessonNote")) { Text(lesson.note).textSelection(.enabled) }
        }
    }

    @ViewBuilder private var exercise: some View {
        Section {
            Text(lesson.quiz.question).font(.headline).padding(.vertical, 5).id("question")
            let options = lesson.quiz.displayOptions(
                seed: project.id.uuidString + lesson.id + String(lesson.attempts.count))
            ForEach(options, id: \.self) { option in choice(option) }
        } header: {
            Text(t("question"))
        } footer: {
            if lesson.quiz.answers.count > 1 { Text(t("multi")) }
        }
        Section {
            VStack(alignment: .leading, spacing: 8) {
                LabeledContent(t("confidence"), value: "\(Int(draft.confidence))%").monospacedDigit()
                Slider(value: $draft.confidence, in: 0...100, step: 5)
                    .accessibilityLabel(t("confidence")).accessibilityValue("\(Int(draft.confidence))%")
            }.padding(.vertical, 5)
            TextField(t("thinking"), text: $draft.reasoning, axis: .vertical).lineLimit(2...6).focused($keyboard)
        }
        Section {
            PrimaryAction(t("submit"), "checkmark") { submit(draft.choices) }
                .disabled(draft.choices.isEmpty).accessibilityIdentifier("submit")
            Button(t("skip")) { submit(nil) }
                .frame(maxWidth: .infinity, minHeight: 36)
                .buttonStyle(.borderless).accessibilityIdentifier("skip")
        }
    }

    private func choice(_ option: String) -> some View {
        let selected = draft.choices.contains(option)
        return Button {
            if selected {
                draft.choices.remove(option)
            } else if lesson.quiz.answers.count == 1 {
                draft.choices = [option]
            } else {
                draft.choices.insert(option)
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.title3).foregroundStyle(selected ? Color.accentColor : .secondary)
                    .accessibilityHidden(true)
                Text(option).foregroundStyle(.primary).multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }.contentShape(Rectangle()).frame(minHeight: 40)
        }.buttonStyle(.plain)
            .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func submit(_ selection: Set<String>?) {
        keyboard = false
        var graded: Attempt?
        if workspace.save({ library in
            graded = try library.submit(
                project: project.id, lesson: lesson.id, choices: selection,
                confidence: Int(draft.confidence), thinking: draft.reasoning)
        }) {
            draft.result = graded
        }
    }

    @ViewBuilder private func feedback(_ answer: Attempt) -> some View {
        Section {
            Label(
                t(answer.correct ? "correct" : (answer.response.isEmpty ? "skipped" : "miss")),
                systemImage: answer.correct ? "checkmark.circle.fill" : "arrow.counterclockwise.circle.fill"
            )
            .font(.title3.bold()).foregroundStyle(answer.correct ? Color.green : .orange)
            .id("verdict").accessibilityIdentifier("verdict")
            Text(lesson.quiz.question).font(.headline)
            if !answer.correct && !answer.response.isEmpty {
                LabeledContent(t("answer"), value: answer.response.joined(separator: " · "))
            }
            LabeledContent(t("right"), value: lesson.quiz.answers.joined(separator: " · "))
        }
        Section(t("why")) {
            Text(lesson.quiz.explanation).lineSpacing(4).textSelection(.enabled)
            if !lesson.guidance.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Label(t("provider"), systemImage: "sparkles").font(.headline).foregroundStyle(.indigo)
                    Text(lesson.guidance).lineSpacing(4).textSelection(.enabled)
                }
            }
            TutorAction(key: "explain") { tutor in
                let guidance = try await tutor.explain(project, lesson, answer)
                try Task.checkCancellation()
                workspace.save { library in
                    try library.editLesson(project.id, lesson.id) { $0.guidance = guidance }
                }
            }
        }
        Section {
            if !answer.correct {
                PrimaryAction(t("retry"), "arrow.clockwise") {
                    draft.choices.removeAll()
                    draft.reasoning = ""
                    draft.result = nil
                }
            } else if let next = review ? project.plan.review(at: Date()).first : project.plan.next {
                PrimaryAction(t("nextLesson"), "arrow.right") { router.lesson = next.id }
            } else {
                PrimaryAction(t("done"), "checkmark") { router.lesson = nil }
            }
        }
    }
}
