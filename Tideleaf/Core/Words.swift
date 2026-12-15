// SPDX-License-Identifier: AGPL-3.0-only
import Foundation

struct Words {
    static let languages = ["en", "zh-Hans", "zh-Hant", "ja", "ko"]
    static let names = ["English", "简体中文", "繁體中文", "日本語", "한국어"]
    let code: String
    private let strings: [String: String]

    init(_ choice: String = "", bundle: Bundle = .main) {
        let code =
            Self.languages.contains(choice)
            ? choice : (Bundle.preferredLocalizations(from: Self.languages).first ?? "en")
        self.code = code
        if let url = bundle.url(
            forResource: "Localizable", withExtension: "strings", subdirectory: nil, localization: code),
            let data = try? Data(contentsOf: url),
            let map = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: String]
        {
            strings = map
        } else {
            strings = [:]
        }
    }
    func callAsFunction(_ key: String) -> String { strings[key] ?? key }

    var example: Project {
        let nodes = (1...4).map { n -> Lesson in
            let prefix = "optics.\(n)."
            let choices = ["a", "b", "c"].map { self(prefix + $0) }
            return Lesson(
                id: "light-\(n)", title: self(prefix + "title"),
                requires: n == 1 ? [] : ["light-\(n - 1)"],
                concept: self(prefix + "body"),
                quiz: Quiz(
                    question: self(prefix + "question"), options: choices,
                    answers: [choices[0]], explanation: self(prefix + "why")),
                experiment: n == 2 || n == 3 ? .refraction : nil)
        }
        return Project(title: self("optics.title"), goal: self("optics.goal"), baseline: "", plan: Plan(lessons: nodes))
    }
}
