// SPDX-License-Identifier: AGPL-3.0-only
// macOS layout diagnostics for the shared SwiftUI views. No customer data or StoreKit calls.
import AppKit
import SwiftUI

@main @MainActor
struct Render {
    static let output = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    static func main() throws {
        let app = NSApplication.shared
        app.setActivationPolicy(.prohibited)
        try exportIcon()
        try exportLineup()
        let zh = Words("zh-Hans")
        let en = Words("en")
        let ja = Words("ja")
        print("Locales", zh("brand"), en("brand"), ja("hello"))
        var sample = zh.example
        var library = Library()
        try library.insert(sample, entitlement: Entitlement())
        try render("Connect", 393, 790, zh, Library(), Router())
        try render("ConnectDark", 393, 790, zh, Library(), Router(), dark: true)
        try render("Services", 393, 790, zh, Library(), Router())
        try render("Account", 393, 790, zh, Library(), Router())
        try render("Key", 393, 790, zh, Library(), Router())
        try render("SignIn", 393, 790, zh, Library(), Router())
        try render("Connect", 320, 585, en, Library(), Router(), save: false)
        try render("Account", 600, 760, ja, Library(), Router(), save: false)
        try render("Welcome", 393, 790, zh, Library(), Router())
        try render("Phone", 393, 790, zh, library, Router())
        let lesson = Router()
        lesson.lesson = sample.plan.lessons.first?.id
        try render("Lesson", 393, 790, zh, library, lesson)
        let node = sample.plan.lessons[0]
        sample.plan.lessons[0].attempts = [
            try node.quiz.grade(selected: Set(node.quiz.answers), confidence: 90, thinking: "")
        ]
        var pad = Library()
        try pad.insert(sample, entitlement: Entitlement())
        try render("Tablet", 1194, 810, zh, pad, Router())
        lesson.lesson = sample.plan.lessons[1].id
        try render("TabletLesson", 1194, 810, zh, pad, lesson)
        try render("Dark", 393, 790, zh, pad, Router(), dark: true)
        try render("WelcomeDark", 393, 790, zh, Library(), Router(), dark: true)
        let darkLesson = Router()
        darkLesson.lesson = sample.plan.lessons[1].id
        try render("TabletDark", 1194, 810, zh, pad, darkLesson, dark: true)
        let notes = Router()
        notes.go(.notes)
        try render("Notes", 400, 810, zh, pad, notes, save: false)
        let review = Router()
        review.go(.review)
        try render("Review", 400, 810, zh, pad, review, save: false)
        var other = Library()
        try other.insert(en.example, entitlement: Entitlement())
        try render("Small", 320, 540, en, other, Router(), save: false)
        try render("English", 834, 1112, en, other, Router(), save: false)
        try render("Japanese", 380, 720, ja, Library(), Router(), save: false)
        try render("Large", 390, 780, zh, pad, Router(), save: false, type: .accessibility2)
    }
    static func exportIcon() throws {
        for variant in IconAppearance.allCases {
            let view = StudyIcon(variant: variant).frame(width: 1024, height: 1024)
            let image = ImageRenderer(content: view).cgImage!
            let context = CGContext(
                data: nil, width: 1024, height: 1024, bitsPerComponent: 8,
                bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
            context.draw(image, in: CGRect(x: 0, y: 0, width: 1024, height: 1024))
            let rep = NSBitmapImageRep(cgImage: context.makeImage()!)
            try rep.representation(using: .png, properties: [:])!.write(
                to: URL(fileURLWithPath: "Tideleaf/Assets.xcassets/AppIcon.appiconset/\(variant.rawValue).png"))
        }
    }
    static func exportLineup() throws {
        let icons = HStack(spacing: 0) {
            ForEach(IconAppearance.allCases, id: \.rawValue) { variant in
                let night = variant == .dark
                VStack(spacing: 10) {
                    StudyIcon(variant: variant).frame(width: 84, height: 84)
                        .clipShape(RoundedRectangle(cornerRadius: 19, style: .continuous))
                    Text(Words("zh-Hans")("brand")).font(.system(size: 14, weight: .medium))
                        .foregroundStyle(night ? Color.white : .black)
                }
                .frame(width: 165, height: 164)
                .background(night ? Color(white: 0.09) : Color(white: 0.96))
            }
        }
        let renderer = ImageRenderer(content: icons)
        renderer.scale = 3
        let rep = NSBitmapImageRep(cgImage: renderer.cgImage!)
        try rep.representation(using: .png, properties: [:])!.write(
            to: output.appendingPathComponent("Docs/Previews/Icons.png"))
    }

    // Offscreen macOS capture cannot composite system chrome. Snapshot the live
    // SwiftUI content without the surrounding OS window, sidebar or tab bar.
    @ViewBuilder static func content(_ name: String, _ t: Words, _ library: Library, _ router: Router) -> some View {
        if let project = library.current {
            if let node = project.plan.lessons.first(where: { $0.id == router.lesson }) {
                LessonScreen(project: project, lesson: node, review: router.tab == .review, draft: router.draft)
            } else {
                VStack(spacing: 0) {
                    Text(t(router.tab.rawValue)).font(.largeTitle.bold())
                        .frame(maxWidth: .infinity, alignment: .leading).padding([.top, .horizontal], 24)
                    NavigationStack {
                        Dashboard(project: project, tab: router.tab)
                            .navigationDestination(for: String.self) { _ in EmptyView() }
                    }
                }
            }
        } else {
            switch name {
            case "Connect": NavigationStack { AISetup(firstUse: true) {} }
            case "ConnectDark": NavigationStack { AISetup(firstUse: true) {} }
            case "Services": NavigationStack { ServiceDirectory {} }
            case "Account": NavigationStack { AccountDirectory {} }
            case "Key": NavigationStack { ConnectionForm(service: .deepseek, account: false) {} }
            case "SignIn": NavigationStack { ConnectionForm(service: .openrouter, account: true) {} }
            default: Welcome()
            }
        }
    }

    static func render(
        _ name: String, _ w: CGFloat, _ h: CGFloat, _ t: Words, _ library: Library,
        _ router: Router, save: Bool = true, type: DynamicTypeSize = .large, dark: Bool = false
    ) throws {
        let workspace = Workspace(preview: library)
        if name.hasPrefix("Welcome") { try workspace.useLocal(.offline) }
        let root = content(name, t, library, router)
            .environmentObject(workspace).environmentObject(Purchases()).environmentObject(router)
            .environment(\.words, t).environment(\.locale, Locale(identifier: t.code))
            .environment(\.colorScheme, dark ? .dark : .light).environment(\.dynamicTypeSize, type)
            .frame(width: w, height: h)
            .background(Color(nsColor: .windowBackgroundColor))
            .tint(.blue)
            .environment(\.controlActiveState, .key)
        let view = NSHostingView(rootView: root)
        let rect = NSRect(x: 0, y: 0, width: w, height: h)
        let window = NSWindow(contentRect: rect, styleMask: [.borderless], backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        window.contentView = view
        view.frame = rect
        for _ in 0..<4 {
            view.layoutSubtreeIfNeeded()
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.04))
        }
        let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(w) * 2, pixelsHigh: Int(h) * 2, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        bitmap.size = rect.size
        view.cacheDisplay(in: rect, to: bitmap)
        let file = (save ? "Docs/Previews/" : ".build/render/") + name + ".png"
        try bitmap.representation(using: .png, properties: [:])!.write(to: output.appendingPathComponent(file))
        window.orderOut(nil)
    }
}
