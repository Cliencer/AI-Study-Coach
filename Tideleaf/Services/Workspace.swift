// SPDX-License-Identifier: AGPL-3.0-only
import Combine
import Foundation

enum TutorMode: String {
    case firstUse, offline, device, remote

    static func restored(saved: String?, provider: Provider?, hasProjects: Bool, deviceAvailable: Bool) -> Self {
        if provider != nil { return .remote }
        if saved == offline.rawValue { return .offline }
        if saved == device.rawValue { return .device }
        // Existing libraries keep their previous local behavior after an upgrade.
        if hasProjects { return deviceAvailable ? .device : .offline }
        return .firstUse
    }
}

@MainActor
final class Workspace: ObservableObject {
    @Published private(set) var library: Library
    @Published private(set) var damaged = false
    @Published var problem: StudyError?
    @Published private(set) var provider: Provider?
    @Published private(set) var mode: TutorMode = .firstUse
    private static let modeKey = "tutorMode"
    private(set) var ephemeral = false
    private let disk: DiskStore?

    init(disk: DiskStore = .standard) {
        #if DEBUG || PREVIEW
            if let name = ProcessInfo.processInfo.environment["TIDELEAF_TEST_SESSION"], UUID(uuidString: name) != nil {
                #if PREVIEW
                    self.disk = nil
                #else
                    self.disk = DiskStore(file: URL.temporaryDirectory.appending(path: "UI-tests/\(name)/test.json"))
                #endif
                library = Library()
                ephemeral = true
                return
            }
        #endif
        self.disk = disk
        do { library = try disk.read() } catch {
            library = Library()
            damaged = true
            problem = .corrupt
        }
        do { provider = try Provider.read() } catch { if !damaged { problem = .keychain } }
        mode = .restored(
            saved: UserDefaults.standard.string(forKey: Self.modeKey),
            provider: provider, hasProjects: !library.projects.isEmpty, deviceAvailable: Tutor.onDevice)
    }

    #if os(macOS)
        init(preview: Library) {
            library = preview
            disk = nil
            ephemeral = true
        }
    #endif

    var hasTutor: Bool { provider != nil || (mode == .device && Tutor.onDevice) }

    func tutorName(_ t: Words) -> String {
        provider?.displayName(t) ?? t(hasTutor ? "device" : "offline")
    }

    // Commit only after the request has succeeded. Failed reconfiguration keeps the previous connection.
    func connect(_ verified: Provider, send: (URLRequest) async throws -> Data = AIHTTP.send) async throws {
        try await ModelAPI.verify(verified, send: send)
        try Task.checkCancellation()
        if !ephemeral { try Provider.save(verified) }
        provider = verified
        setMode(.remote)
    }

    func useLocal(_ target: TutorMode) throws {
        guard target == .offline || (target == .device && Tutor.onDevice) else { throw StudyError.badProvider }
        if !ephemeral && provider != nil { try Provider.save(nil) }
        provider = nil
        setMode(target)
    }

    private func setMode(_ selection: TutorMode) {
        if !ephemeral { UserDefaults.standard.set(selection.rawValue, forKey: Self.modeKey) }
        mode = selection
    }
    var recoveryFile: URL? { damaged ? disk?.file : nil }

    @discardableResult
    func save(_ operation: (inout Library) throws -> Void) -> Bool {
        do {
            guard !damaged else { throw StudyError.corrupt }
            var copy = library
            try operation(&copy)
            try disk?.write(copy)
            library = copy
            return true
        } catch {
            problem = error as? StudyError ?? .storage
            return false
        }
    }
}
