// SPDX-License-Identifier: AGPL-3.0-only
// Runs on macOS with Command Line Tools. No Apple ID, credentials or network involved.
import Foundation

@main
struct Checks {
    @MainActor static func main() async throws {
        var count = 0
        func check(_ result: Bool, _ message: String) {
            precondition(result, message)
            count += 1
        }
        func rejects(_ reason: StudyError, _ operation: () throws -> Void) {
            do {
                try operation()
                fatalError("Expected \(reason)")
            } catch { check(error as? StudyError == reason, "Unexpected error: \(error)") }
        }

        for language in Words.languages {
            let t = Words(language)
            let project = t.example
            try project.validate()
            check(project.title != "optics.title" && t("new") != "new", "Locale missing")
            check(project.plan.lessons.count == 4, "Bad example")
            check(project.plan.next?.id == "light-1", "First step")
            check(!project.plan.available(project.plan.lessons[1]), "Prerequisite")
        }

        var sample = Words("zh-Hans").example
        check(sample.title == "光为什么会拐弯？", "Wrong content language")
        var bad = sample.plan
        bad.lessons[0].requires = ["light-4"]
        rejects(.invalidPlan) { try bad.validate() }
        bad.lessons[0].requires = ["light-1"]
        rejects(.invalidPlan) { try bad.validate() }
        bad.lessons[0].requires = ["ghost"]
        rejects(.invalidPlan) { try bad.validate() }
        bad.lessons[0].requires = []
        bad.lessons[2].requires = ["light-1", "light-1"]
        rejects(.invalidPlan) { try bad.validate() }
        bad.lessons[2].requires = ["light-1", "light-2"]
        try bad.validate()
        bad.lessons[2].id = "light-1"
        rejects(.invalidPlan) { try bad.validate() }
        var q = Quiz(question: "?", options: ["a", "b", "c", "d", "e", "f"], answers: ["a", "c"], explanation: "why")
        // Fixtures produced by LearnHarness v0.8.0 seededRandom + shuffleOptions.
        check(q.displayOptions(seed: "test") == ["c", "d", "a", "f", "b", "e"], "Upstream fixture")
        check(q.displayOptions(seed: "光🌞") == ["a", "e", "d", "b", "c", "f"], "UTF16 shuffle")
        let response = try q.grade(selected: ["c", "a"], confidence: 150, thinking: " reason ")
        check(response.correct && response.confidence == 100 && response.thinking == "reason", "Verdict")
        let partial = try q.grade(selected: ["a"], confidence: -20, thinking: "")
        check(!partial.correct && partial.confidence == 0, "Exact answer set")
        let skipped = try q.grade(selected: nil, confidence: 90, thinking: "")
        check(skipped.confidence == nil && !skipped.correct, "No confidence on skipped answer")
        rejects(.invalidQuestion) { _ = try q.grade(selected: [], confidence: 0, thinking: "") }
        rejects(.invalidQuestion) { _ = try q.grade(selected: ["x"], confidence: 0, thinking: "") }
        q.options.append(" a ")
        rejects(.invalidQuestion) { try q.validate() }
        q.options.removeLast()
        q.answers = ["unknown"]
        rejects(.invalidQuestion) { try q.validate() }

        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let end = now.addingTimeInterval(3600)
        var paid = Entitlement()
        for (verified, revoked, upgraded) in [(false, false, false), (true, true, false), (true, false, true)] {
            paid.accept(
                productID: Offer.lifetime.rawValue, verified: verified, revoked: revoked, upgraded: upgraded, until: nil
            )
            check(!paid.active(at: now), "Invalid entitlement accepted")
        }
        paid.accept(productID: "foreign", verified: true, revoked: false, upgraded: false, until: end)
        check(!paid.active(at: now), "Unexpected product")
        paid.accept(productID: Offer.monthly.rawValue, verified: true, revoked: false, upgraded: false, until: end)
        check(paid.active(at: now) && !paid.active(at: end), "Subscription boundary")
        var library = Library()
        let free = Entitlement()
        let second = Words("en").example
        try library.insert(sample, entitlement: free)
        rejects(.quota) { try library.insert(second, entitlement: free) }
        check(library.projects == [sample], "Quota failure must not mutate data")
        try library.insert(second, entitlement: paid, now: now)
        rejects(.quota) { try library.insert(Words("en").example, entitlement: paid, now: end) }
        try library.select(sample.id)
        try library.edit(second.id) { $0.journal = "kept after expiry" }
        check(library.projects.count == 2 && library.current?.id == sample.id, "Expiry should preserve projects")
        var lifetime = Entitlement()
        lifetime.accept(productID: Offer.lifetime.rawValue, verified: true, revoked: false, upgraded: false, until: nil)
        try library.insert(Words("ja").example, entitlement: lifetime, now: .distantFuture)
        check(library.projects.count == 3, "Lifetime access")
        library.remove(library.current!.id)
        library.remove(second.id)
        library.remove(sample.id)
        try library.insert(sample, entitlement: free)
        check(library.current == sample, "Free slot after deletion")

        let router = Router()
        router.panel = .projects
        router.startProject(library, free)
        check(router.panel == .plus, "Second project must open paywall")
        router.closePanel()
        check(router.panel == nil && router.tab == .learn, "Leave paywall without changing workspace")
        router.startProject(library, lifetime)
        check(router.panel == .new, "Paid user can start another project")
        router.closePanel()
        router.go(.review)
        router.panel = .settings
        router.closePanel()
        check(router.panel == nil && router.tab == .review, "Closing settings restores the original tab")

        let reviewPath = router.path(for: .review)
        reviewPath.wrappedValue = ["light-1"]
        check(router.lesson == "light-1", "Native navigation pushes lesson")
        router.draft.reasoning = "Water slows light"
        router.draft.choices.insert("Water")
        router.draft.incidentAngle = 12
        router.path(for: .review).wrappedValue = ["light-1"]
        check(router.draft.incidentAngle == 12, "Changing layout keeps the experiment settings")
        check(
            router.draft.reasoning == "Water slows light" && router.draft.choices == ["Water"],
            "Rebuild restores the response")
        router.lesson = "light-2"
        check(router.draft.incidentAngle == 42, "Reset the experiment on a new lesson")
        check(router.draft.reasoning.isEmpty && router.draft.choices.isEmpty, "Next lesson must have a fresh response")
        check(reviewPath.wrappedValue == ["light-2"], "Next does not stack every lesson")
        router.path(for: .notes).wrappedValue = []
        check(router.lesson == "light-2", "Inactive stacks must not change a live lesson")
        reviewPath.wrappedValue = []
        check(router.lesson == nil && router.tab == .review, "System back respects the source tab")
        router.go()
        check(router.path(for: .learn).wrappedValue.isEmpty, "Dashboard opens at the root")

        let node = sample.plan.lessons[0]
        rejects(.missing) {
            _ = try library.submit(project: sample.id, lesson: "light-2", choices: nil, confidence: 30, thinking: "")
        }
        let unknown = try library.submit(
            project: sample.id, lesson: node.id, choices: nil, confidence: 25, thinking: "")
        check(library.current!.plan.review(at: unknown.date).first?.id == node.id, "Miss is due immediately")
        let right = try library.submit(
            project: sample.id, lesson: node.id, choices: Set(node.quiz.answers),
            confidence: 80, thinking: "ok")
        check(right.correct && library.current!.plan.next?.id == "light-2", "Unlock")
        check(library.current!.plan.review(at: right.date).isEmpty, "No immediate review")
        check(library.current!.plan.review(at: right.date.addingTimeInterval(86400)).count == 1, "First interval")
        let hesitant = try library.submit(
            project: sample.id, lesson: node.id, choices: Set(node.quiz.answers),
            confidence: 40, thinking: "")
        check(
            library.current!.plan.lessons[0].nextReview == hesitant.date.addingTimeInterval(21600), "Hesitant interval")

        let dir = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let disk = DiskStore(file: dir.appending(path: "projects.json"))
        try disk.write(library)
        check(try disk.read() == library, "Round trip")
        try Data("bad".utf8).write(to: disk.file)
        check((try? disk.read()) == nil, "Damaged data must not reset")
        check(try Data(contentsOf: disk.file) == Data("bad".utf8), "Original preserved")

        let sampleJSON = String(decoding: try JSONEncoder().encode(library.current!.plan), as: UTF8.self)
        let generated = try Tutor.decodePlan("Response\n" + sampleJSON + "\n")
        check(
            generated.lessons.allSatisfy { $0.experiment == nil && $0.attempts.isEmpty },
            "Model cannot inject grades or labs")
        check(Experiment.waterAngle(0) == 0, "Normal incidence")
        check(abs(Experiment.waterAngle(40) - 28.82) < 0.02, "Refraction")
        rejects(.invalidReply) { _ = try Tutor.decodePlan("{\"lessons\":[]}") }
        rejects(.invalidReply) { _ = try Tutor.decodePlan("not json") }
        sample.plan.lessons[0].requires = ["light-2"]
        rejects(.invalidReply) {
            _ = try Tutor.decodePlan(String(decoding: try JSONEncoder().encode(sample.plan), as: UTF8.self))
        }
        for endpoint in ["http://insecure.test", "https://a:b@test.com", "https://test.com/?key=a", "file:///local"] {
            rejects(.badProvider) { _ = try Provider(endpoint: endpoint, model: "m", key: "k").url() }
        }
        let provider = Provider(endpoint: "https://model.example/v1/chat/completions", model: "m", key: "k")
        check(try provider.url().host == "model.example", "Valid endpoint")
        count += try await ProviderChecks.run()
        print("PASS – \(count) assertions, 5 localizations")
    }
}
