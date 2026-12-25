import AppKit
import Observation

/// Everything the user can change. Saved as JSON in ~/Library/Application Support/MacPad/config.json.
struct Config: Codable {
    var holdKey = HoldCombo.standard
    var scale: Double = 1          // pad size, 0.6...1.6
    var opacity: Double = 0.6      // pad background
    var placement: Placement = .center
    var layouts: [PadLayout] = [PadLayout()]
    var gestures: [Gesture] = [Gesture.s]
    var addedShutDown: Bool?   // S was offered to configs saved before it existed; deleting it must stick
    var snippets: [Snippet] = []

    enum Placement: String, Codable, CaseIterable { case left, center, right }

    var defaultLayout: PadLayout { layouts.first(where: \.isDefault) ?? PadLayout() }
    func layout(for bundleId: String?) -> PadLayout {
        layouts.first { $0.app != nil && $0.app == bundleId } ?? layouts.first { $0.everywhere == true } ?? defaultLayout
    }
}

/// The button row of the pad. The default one is fixed; the user's own layouts take over in one app or in all of them.
struct PadLayout: Codable, Identifiable, Equatable {
    var id = UUID()
    var app: String?          // bundle id
    var appName: String?
    var name: String?
    var everywhere: Bool?     // replaces Default in every app that has no layout of its own
    var buttons: [PadButton] = [PadButton(.previous), PadButton(.playPause), PadButton(.next), PadButton(.screenDraw)]

    var isDefault: Bool { app == nil && name == nil && everywhere != true }
    var title: String { name ?? appName ?? "Default" }
}

extension [PadLayout] {
    /// Default is fixed: whatever an older version saved in it goes back to Previous, Play / Pause, Next, Draw.
    mutating func resetDefault() {
        if let i = firstIndex(where: \.isDefault) { self[i].buttons = PadLayout().buttons } else { insert(PadLayout(), at: 0) }
    }

    /// Puts layout `id` to use: "all" apps, "none", or one bundle id. Whichever layout had that spot gives it up.
    mutating func use(_ id: UUID, in target: String, appName: String? = nil) {
        for i in indices where !self[i].isDefault {
            let mine = self[i].id == id
            let had = target == "all" ? self[i].everywhere == true : self[i].app == target
            guard mine || had else { continue }
            self[i].name = self[i].title   // keeps it named, and apart from Default, once it has no app
            self[i].everywhere = mine && target == "all" ? true : nil
            self[i].app = mine && target != "all" && target != "none" ? target : nil
            self[i].appName = self[i].app == nil ? nil : appName
        }
    }
}

struct PadButton: Codable, Identifiable, Equatable {
    var id = UUID()
    var action: ActionSpec
    init(_ action: ActionSpec) { self.action = action }
}

struct Snippet: Codable, Identifiable {
    var id = UUID()
    var title: String
    var text: String
}

/// A shape drawn in the middle of the pad. `samples` are the strokes the user drew when teaching it.
struct Gesture: Codable, Identifiable {
    var id = UUID()
    var name: String
    var action: ActionSpec
    var samples: [[CGPoint]]

    static let z = Gesture(name: "Z", action: .undo, samples: [[CGPoint(x: 0, y: 1), CGPoint(x: 1, y: 1), CGPoint(x: 0, y: 0), CGPoint(x: 1, y: 0)]])

    static let s = Gesture(name: "S", action: .shutDown, samples: [[(1.0, 0.85), (0.75, 1), (0.4, 1), (0.1, 0.85), (0.05, 0.7), (0.2, 0.57), (0.5, 0.5), (0.8, 0.43), (0.95, 0.3), (0.9, 0.15), (0.6, 0), (0.25, 0), (0, 0.15)].map { CGPoint(x: $0.0, y: $0.1) }])
}

enum ActionSpec: Codable, Hashable {
    case playPause, next, previous, screenDraw, presenterNotes, miniGames, mirror
    case undo, redo, copy, paste, selectAll, screenshot, spotlight, newTab, closeTab, lockScreen, missionControl
    case snippet(UUID)
    case shutDown
    case openApp(String)   // bundle id
    case openFolder(String)   // path

    var title: String {
        switch self {
        case .playPause: "Play / Pause"; case .next: "Next"; case .previous: "Previous"; case .screenDraw: "Draw"
        case .presenterNotes: "Presenter Notes"
        case .miniGames: "Bolt Run"
        case .mirror: "Mirror"
        case .undo: "Undo"; case .redo: "Redo"; case .copy: "Copy"; case .paste: "Paste"; case .selectAll: "Select All"
        case .screenshot: "Screenshot"; case .spotlight: "Spotlight"; case .newTab: "New Tab"; case .closeTab: "Close Tab"
        case .lockScreen: "Lock Screen"; case .missionControl: "Mission Control"; case .shutDown: "Shut Down"
        case .snippet(let id): Store.shared.config.snippets.first { $0.id == id }?.title ?? "Snippet"
        case .openApp(let b): Store.appName(b)
        case .openFolder(let p): URL(fileURLWithPath: p).lastPathComponent
        }
    }

    var opensSomething: Bool {
        switch self { case .openApp, .openFolder: true; default: false }
    }

    var symbol: String {
        switch self {
        case .playPause: "playpause.fill"; case .next: "forward.fill"; case .previous: "backward.fill"; case .screenDraw: "pencil.tip.crop.circle"
        case .presenterNotes: "note.text"
        case .miniGames: "gamecontroller"
        case .mirror: "person.crop.square"
        case .undo: "arrow.uturn.backward"; case .redo: "arrow.uturn.forward"; case .copy: "doc.on.doc"; case .paste: "doc.on.clipboard"
        case .selectAll: "selection.pin.in.out"; case .screenshot: "camera.viewfinder"; case .spotlight: "magnifyingglass"
        case .newTab: "plus.rectangle"; case .closeTab: "xmark.rectangle"; case .lockScreen: "lock.fill"; case .missionControl: "rectangle.3.group"; case .shutDown: "power"
        case .snippet: "text.quote"; case .openApp: "app.fill"
        case .openFolder: "folder.fill"
        }
    }

    /// Every action a button or gesture can be given, snippets and running apps included.
    static func palette() -> [ActionSpec] {
        let fixed: [ActionSpec] = [.playPause, .next, .previous, .screenDraw, .presenterNotes, .miniGames, .mirror, .undo, .redo, .copy, .paste, .selectAll, .screenshot, .spotlight, .newTab, .closeTab, .lockScreen, .missionControl, .shutDown]
        let snippets = Store.shared.config.snippets.map { ActionSpec.snippet($0.id) }
        let apps = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular }.compactMap(\.bundleIdentifier).sorted().map { ActionSpec.openApp($0) }
        let folders = (Store.shared.draft ?? Store.shared.config.layouts).flatMap(\.buttons).map(\.action)
            .filter { if case .openFolder = $0 { true } else { false } }
        return fixed + snippets + apps + Set(folders).sorted { $0.title < $1.title }
    }
}

@Observable final class Store {
    static let shared = Store()
    var config: Config { didSet { save(); onChange?() } }
    @ObservationIgnored var onChange: (() -> Void)?
    var draft: [PadLayout]? { didSet { onChange?() } }   // unsaved Buttons edits, nil when there are none
    var editing: UUID? { didSet { onChange?() } }        // layout open in Settings, previewed on the pad

    private static let url: URL = {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appending(path: "MacPad")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appending(path: "config.json")
    }()

    private init() {
        config = (try? JSONDecoder().decode(Config.self, from: Data(contentsOf: Store.url))) ?? Config()
        if config.addedShutDown == nil {
            if !config.gestures.contains(where: { $0.action == .shutDown }) { config.gestures.append(.s) }
            config.addedShutDown = true
        }
        config.layouts.resetDefault()
        // Z → Undo used to be built in. Only that exact one goes: a Z the user taught has its own strokes.
        config.gestures.removeAll { $0.action == .undo && $0.samples == Gesture.z.samples }
    }

    private func save() {
        let enc = JSONEncoder(); enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        try? enc.encode(config).write(to: Store.url)
    }

    static func appName(_ bundleId: String) -> String {
        if let app = NSWorkspace.shared.runningApplications.first(where: { $0.bundleIdentifier == bundleId }), let n = app.localizedName { return n }
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleId) { return url.deletingPathExtension().lastPathComponent }
        return bundleId
    }
}
