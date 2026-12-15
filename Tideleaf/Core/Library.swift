// SPDX-License-Identifier: AGPL-3.0-only
import Foundation

enum Offer: String, CaseIterable, Codable {
    case monthly = "app.tideleaf.plus.monthly"
    case lifetime = "app.tideleaf.plus.lifetime"
}

struct Entitlement: Equatable {
    var lifetime = false
    var expiry: Date?
    func active(at now: Date) -> Bool { lifetime || (expiry ?? .distantPast) > now }
    func mayCreate(count: Int, now: Date = Date()) -> Bool { count == 0 || active(at: now) }

    mutating func accept(productID: String, verified: Bool, revoked: Bool, upgraded: Bool, until date: Date?) {
        guard verified, !revoked, !upgraded, let offer = Offer(rawValue: productID) else { return }
        switch offer {
        case .lifetime: lifetime = true
        case .monthly:
            if let date, date > (expiry ?? .distantPast) { expiry = date }
        }
    }
}

struct Project: Codable, Identifiable, Equatable {
    var id = UUID()
    var title: String
    var goal: String
    var baseline: String
    var plan: Plan
    var journal = ""
    var created = Date()

    func validate() throws {
        guard !title.clean.isEmpty, !goal.clean.isEmpty else { throw StudyError.invalidProject }
        try plan.validate()
    }
}

struct Library: Codable, Equatable {
    private(set) var projects: [Project] = []
    private(set) var selected: UUID?
    var current: Project? { projects.first { $0.id == selected } ?? projects.first }

    mutating func insert(_ project: Project, entitlement: Entitlement, now: Date = Date()) throws {
        guard entitlement.mayCreate(count: projects.count, now: now) else { throw StudyError.quota }
        guard !projects.contains(where: { $0.id == project.id }) else { throw StudyError.invalidProject }
        try project.validate()
        projects.insert(project, at: 0)
        selected = project.id
    }

    mutating func select(_ id: UUID) throws {
        guard projects.contains(where: { $0.id == id }) else { throw StudyError.missing }
        selected = id
    }

    mutating func remove(_ id: UUID) {
        projects.removeAll { $0.id == id }
        if selected == id { selected = projects.first?.id }
    }

    mutating func edit(_ id: UUID, _ action: (inout Project) throws -> Void) throws {
        guard let index = projects.firstIndex(where: { $0.id == id }) else { throw StudyError.missing }
        var updated = projects[index]
        try action(&updated)
        try updated.validate()
        projects[index] = updated
    }

    mutating func editLesson(_ project: UUID, _ id: String, _ action: (inout Lesson) throws -> Void) throws {
        try edit(project) { item in
            guard let i = item.plan.lessons.firstIndex(where: { $0.id == id }) else { throw StudyError.missing }
            try action(&item.plan.lessons[i])
        }
    }

    mutating func submit(project: UUID, lesson: String, choices: Set<String>?, confidence: Int, thinking: String) throws
        -> Attempt
    {
        guard let plan = projects.first(where: { $0.id == project })?.plan,
            let node = plan.lessons.first(where: { $0.id == lesson }),
            plan.available(node)
        else { throw StudyError.missing }
        let result = try node.quiz.grade(selected: choices, confidence: confidence, thinking: thinking)
        try editLesson(project, lesson) { $0.attempts.append(result) }
        return result
    }
}

struct DiskStore {
    let file: URL
    static var standard: Self {
        let path = URL.applicationSupportDirectory.appending(path: "Tideleaf/library-v1.json")
        return .init(file: path)
    }

    func read() throws -> Library {
        guard FileManager.default.fileExists(atPath: file.path) else { return Library() }
        let data = try Data(contentsOf: file)
        let saved = try JSONDecoder().decode(Library.self, from: data)
        guard Set(saved.projects.map(\.id)).count == saved.projects.count else { throw StudyError.corrupt }
        for project in saved.projects { try project.validate() }
        return saved
    }

    func write(_ library: Library) throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        let data = try JSONEncoder().encode(library)
        #if os(iOS)
            try data.write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        #else
            try data.write(to: file, options: .atomic)
        #endif
    }
}
