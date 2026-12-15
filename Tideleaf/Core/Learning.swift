// SPDX-License-Identifier: AGPL-3.0-only
// Adapted 2026-12-15 from LearnHarness v0.8.0, src/core/{plan-tree,question-core}.ts
// Copyright © 2026 Amos Blomqvist and LearnHarness contributors.
// Swift port of DAG validation, option validation, seeded shuffle and answer grading.
// Mobile changes: dependencies stored on each lesson, free recall and review history.
import Foundation

extension String {
    var clean: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}

enum StudyError: String, Error {
    case invalidPlan, invalidQuestion, invalidProject, missing, quota, storage, corrupt, badProvider, keychain,
        modelFailed, invalidReply, invalidKey, accessDenied, noCredit, rateLimited, unavailableModel,
        connectionFailed, authFailed, expiredAuth, malformedCode
}

struct Quiz: Codable, Equatable {
    let question: String
    var options: [String]
    var answers: [String]
    let explanation: String

    func validate() throws {
        let labels = options.map(\.clean)
        guard !question.clean.isEmpty, !explanation.clean.isEmpty,
            (2...8).contains(labels.count), !labels.contains(""),
            Set(labels).count == labels.count, !answers.isEmpty,
            Set(answers).count == answers.count, answers.allSatisfy(options.contains)
        else {
            throw StudyError.invalidQuestion
        }
    }

    func displayOptions(seed: String) -> [String] {
        // JS charCodeAt walks UTF-16. Wrapping UInt32 operations match Math.imul.
        var h: UInt32 = 2_166_136_261
        for code in seed.utf16 { h = (h ^ UInt32(code)) &* 16_777_619 }
        var displayed = options
        for i in displayed.indices.reversed() where i > 0 {
            h &+= 0x6d2b_79f5
            var t = (h ^ (h >> 15)) &* (1 | h)
            t = (t &+ ((t ^ (t >> 7)) &* (61 | t))) ^ t
            let sample = Double(t ^ (t >> 14)) / 4_294_967_296
            displayed.swapAt(i, Int(sample * Double(i + 1)))
        }
        return displayed
    }

    func grade(selected: Set<String>?, confidence: Int, thinking: String, at date: Date = Date()) throws -> Attempt {
        try validate()
        if let selected {
            guard !selected.isEmpty, selected.isSubset(of: options),
                answers.count > 1 || selected.count == 1
            else { throw StudyError.invalidQuestion }
        }
        return Attempt(
            date: date, correct: selected == Set(answers),
            confidence: selected == nil ? nil : min(100, max(0, confidence)),
            response: options.filter { selected?.contains($0) == true },
            thinking: thinking.clean)
    }
}

struct Attempt: Codable, Equatable {
    var date = Date()
    var correct: Bool
    var confidence: Int?
    var response: [String]
    var thinking: String
}

struct Lesson: Identifiable, Codable, Equatable {
    var id: String
    var title: String
    var requires: [String]
    var concept: String
    var quiz: Quiz
    var experiment: Experiment? = nil
    var attempts: [Attempt] = []
    var note = ""
    var guidance = ""
    var learned: Bool { attempts.contains { $0.correct } }

    var nextReview: Date? {
        guard let last = attempts.last else { return nil }
        guard last.correct else { return last.date }
        let streak = attempts.reversed().prefix { $0.correct }.count
        let days = [1, 3, 7, 14, 30][min(4, streak - 1)]
        return last.date.addingTimeInterval((last.confidence ?? 0) < 60 ? 6 * 3600 : Double(days) * 86400)
    }
}

struct Plan: Codable, Equatable {
    var lessons: [Lesson]

    func validate() throws {
        var seen = Set<String>()
        for node in lessons {
            guard !node.id.clean.isEmpty, !node.title.clean.isEmpty, !node.concept.clean.isEmpty,
                seen.insert(node.id).inserted
            else { throw StudyError.invalidPlan }
            try node.quiz.validate()
        }
        var outgoing: [String: [String]] = [:]
        for node in lessons {
            for from in node.requires {
                guard seen.contains(from), from != node.id,
                    outgoing[from]?.contains(node.id) != true
                else { throw StudyError.invalidPlan }
                // Adding from -> id would close a cycle if id already leads to from.
                var stack = [node.id]
                var visited = Set<String>()
                while let current = stack.popLast() {
                    guard current != from else { throw StudyError.invalidPlan }
                    if visited.insert(current).inserted {
                        stack.append(contentsOf: outgoing[current, default: []])
                    }
                }
                outgoing[from, default: []].append(node.id)
            }
        }
    }

    func available(_ lesson: Lesson) -> Bool {
        let learned = Set(lessons.filter(\.learned).map(\.id))
        return lesson.requires.allSatisfy(learned.contains)
    }

    var next: Lesson? { lessons.first { !$0.learned && available($0) } }
    var countLearned: Int { lessons.filter(\.learned).count }
    func review(at now: Date) -> [Lesson] {
        lessons.filter { ($0.nextReview ?? .distantFuture) <= now }
            .sorted { ($0.nextReview ?? .distantFuture) < ($1.nextReview ?? .distantFuture) }
    }
}

enum Experiment: String, Codable {
    case refraction

    // Snell's law for a ray traveling from air into water (approximate index 4/3).
    static func waterAngle(_ incident: Double) -> Double {
        asin(sin(incident * .pi / 180) * 0.75) * 180 / .pi
    }
}
