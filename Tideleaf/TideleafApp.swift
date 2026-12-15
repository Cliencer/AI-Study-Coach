// SPDX-License-Identifier: AGPL-3.0-only
import SwiftUI

#if !RENDER
    @main
    struct StudyCoachApp: App {
        @StateObject private var workspace = Workspace()
        @StateObject private var purchases = Purchases()
        @AppStorage("language") private var language = ""
        @Environment(\.scenePhase) private var phase

        var body: some Scene {
            WindowGroup {
                StudyWindow()
                    .environmentObject(workspace).environmentObject(purchases)
                    .environment(\.words, Words(language))
                    .environment(\.locale, language.isEmpty ? .autoupdatingCurrent : Locale(identifier: language))
                    #if !PREVIEW
                        .task { await purchases.start() }
                        .onChange(of: phase) { _, value in
                            if value == .active { Task { await purchases.refresh() } }
                        }
                    #else
                        .frame(minWidth: 340, idealWidth: 1040, minHeight: 520, idealHeight: 780)
                    #endif
            }
        }
    }

    struct StudyWindow: View {
        @StateObject private var router = Router()
        var body: some View { RootView().environmentObject(router) }
    }
#endif

struct RootView: View {
    @EnvironmentObject var workspace: Workspace
    @EnvironmentObject var purchases: Purchases
    @EnvironmentObject var router: Router
    @Environment(\.words) var t
    @Environment(\.dynamicTypeSize) var type
    #if os(iOS)
        @Environment(\.horizontalSizeClass) private var horizontal
        @Environment(\.verticalSizeClass) private var vertical
    #endif

    var body: some View {
        Group {
            if let url = workspace.recoveryFile {
                ContentUnavailableView {
                    Label(t("error"), systemImage: "exclamationmark.triangle")
                } description: {
                    Text(t("corrupt"))
                } actions: {
                    ShareLink(item: url) { Label(t("recover"), systemImage: "square.and.arrow.up") }
                }
            } else if workspace.mode == .firstUse {
                NavigationStack { AISetup(firstUse: true) {} }
            } else if let project = workspace.library.current {
                #if os(iOS)
                    if horizontal == .regular && vertical != .compact && !type.isAccessibilitySize {
                        split(project)
                    } else {
                        tabs(project)
                    }
                #else
                    GeometryReader { geo in
                        if geo.size.width >= 740 && !type.isAccessibilitySize {
                            split(project)
                        } else {
                            tabs(project)
                        }
                    }
                #endif
            } else {
                NavigationStack {
                    Welcome().toolbar { SettingsButton() }
                }
            }
        }
        .onChange(of: workspace.library.current?.id) { _, _ in router.go() }
        .sheet(item: $router.panel) { panel in
            PanelView(panel: panel)
                .environment(\.words, t)
                .environmentObject(router).environmentObject(workspace).environmentObject(purchases)
        }
        .alert(
            t("error"),
            isPresented: Binding(
                get: { workspace.problem != nil && router.panel == nil },
                set: { if !$0 { workspace.problem = nil } })
        ) {
            Button(t("close"), role: .cancel) {}
        } message: {
            Text(t(workspace.problem?.rawValue ?? "error"))
        }
        .alert(
            t("delete"),
            isPresented: Binding(
                get: { router.deletion != nil },
                set: { if !$0 { router.deletion = nil } }), presenting: router.deletion
        ) { item in
            Button(t("delete"), role: .destructive) {
                if workspace.save({ $0.remove(item.id) }) { router.go() }
            }
            Button(t("cancel"), role: .cancel) {}
        } message: { item in
            Text(item.title + "\n" + t("deleteWarning"))
        }
    }

    private var selectedTab: Binding<SectionTab> {
        Binding(get: { router.tab }, set: { router.go($0) })
    }

    private var sidebarSelection: Binding<SectionTab?> {
        Binding(get: { router.tab }, set: { if let tab = $0 { router.go(tab) } })
    }

    private func tabs(_ project: Project) -> some View {
        TabView(selection: selectedTab) {
            ForEach(SectionTab.allCases) { tab in
                studyStack(project, tab, sidebar: false)
                    .tabItem { Label(t(tab.rawValue), systemImage: tab.symbol) }
                    .tag(tab)
            }
        }
    }

    private func split(_ project: Project) -> some View {
        NavigationSplitView {
            List(selection: sidebarSelection) {
                ForEach(SectionTab.allCases) { tab in
                    Label(t(tab.rawValue), systemImage: tab.symbol).tag(tab)
                }
                Section(t("projects")) {
                    ProjectRows()
                    Button {
                        router.startProject(workspace.library, purchases.access)
                    } label: {
                        Label(t("new"), systemImage: "plus")
                    }.keyboardShortcut("n", modifiers: .command).accessibilityIdentifier("sidebarCreate")
                }
            }
            .listStyle(.sidebar)
            .navigationTitle(t("brand"))
            .navigationSplitViewColumnWidth(min: 215, ideal: 250, max: 330)
            .toolbar { SettingsButton() }
        } detail: {
            studyStack(project, router.tab, sidebar: true)
        }
        .navigationSplitViewStyle(.balanced)
    }

    private func studyStack(_ project: Project, _ tab: SectionTab, sidebar: Bool) -> some View {
        NavigationStack(path: router.path(for: tab)) {
            Dashboard(project: project, tab: tab)
                .navigationTitle(t(tab.rawValue))
                .toolbar {
                    if !sidebar {
                        ToolbarItem(placement: .navigation) {
                            Button {
                                router.panel = .projects
                            } label: {
                                Label(t("projects"), systemImage: "folder")
                            }.accessibilityIdentifier("projects")
                        }
                        SettingsButton()
                    }
                    if tab == .learn {
                        ToolbarItem(placement: .primaryAction) {
                            Menu {
                                Button {
                                    router.panel = .add
                                } label: {
                                    Label(t("add"), systemImage: "plus")
                                }
                                Button {
                                    router.panel = .edit
                                } label: {
                                    Label(t("editProject"), systemImage: "pencil")
                                }
                                Divider()
                                Button(role: .destructive) {
                                    router.deletion = project
                                } label: {
                                    Label(t("delete"), systemImage: "trash")
                                }
                            } label: {
                                Label(t("projectOptions"), systemImage: "ellipsis.circle")
                            }
                        }
                    }
                    if tab == .notes {
                        ToolbarItem(placement: .primaryAction) {
                            Button {
                                router.panel = .journal
                            } label: {
                                Label(t("write"), systemImage: "square.and.pencil")
                            }
                        }
                    }
                }
                .navigationDestination(for: String.self) { id in
                    if let lesson = project.plan.lessons.first(where: { $0.id == id }), project.plan.available(lesson) {
                        LessonScreen(project: project, lesson: lesson, review: tab == .review, draft: router.draft).id(
                            id)
                    } else {
                        ContentUnavailableView(t("missing"), systemImage: "lock")
                    }
                }
        }
    }
}

struct SettingsButton: ToolbarContent {
    @Environment(\.words) var t
    @EnvironmentObject var router: Router
    var body: some ToolbarContent {
        ToolbarItem(placement: .automatic) {
            Button {
                router.panel = .settings
            } label: {
                Label(t("settings"), systemImage: "gearshape")
            }.accessibilityIdentifier("settings")
        }
    }
}

struct ProjectRows: View {
    @EnvironmentObject var workspace: Workspace
    @EnvironmentObject var router: Router

    var body: some View {
        ForEach(workspace.library.projects) { item in
            let current = workspace.library.current?.id == item.id
            Button {
                if workspace.save({ try $0.select(item.id) }) {
                    router.go()
                    router.closePanel()
                }
            } label: {
                HStack {
                    Label(item.title, systemImage: current ? "folder.fill" : "folder")
                        .lineLimit(2).foregroundStyle(current ? Color.accentColor : Color.primary)
                    Spacer()
                    if current { Image(systemName: "checkmark").foregroundStyle(.tint) }
                }.contentShape(Rectangle())
            }.accessibilityAddTraits(current ? .isSelected : [])
        }
    }
}
