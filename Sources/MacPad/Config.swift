import AppKit
import Observation

/// Everything the user can change. Saved as JSON in ~/Library/Application Support/MacPad/config.json.
struct Config: Codable {
    var holdKey: HoldKey = .rightCommand
    var scale: Double = 1          // pad size, 0.6...1.6
    var opacity: Double = 0.6      // pad background
    var placement: Placement = .center
    var layouts: [PadLayout] = [PadLayout()]
    var gestures: [Gesture] = [Gesture.z]
    var snippets: [Snippet] = []

    enum Placement: String, Codable, CaseIterable { case left, center, right }

    var defaultLayout: PadLayout { layouts.first { $0.app == nil } ?? PadLayout() }
    func layout(for bundleId: String?) -> PadLayout { layouts.first { $0.app == bundleId } ?? defaultLayout }
}

/// The button row of the pad. One layout has no app and is the default; others take over when their app is in front.
struct PadLayout: Codable, Identifiable {
    var id = UUID()
    var app: String?          // bundle id
    var appName: String?
    var buttons: [PadButton] = [PadButton(.previous), PadButton(.playPause), PadButton(.next), PadButton(.screenDraw)]
}

struct PadButton: Codable, Identifiable {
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
}

enum ActionSpec: Codable, Hashable {
    case playPause, next, previous, screenDraw
    case undo, redo, copy, paste, selectAll, screenshot, spotlight, newTab, closeTab, lockScreen, missionControl
    case snippet(UUID)
    case openApp(String)   // bundle id

    var title: String {
        switch self {
        case .playPause: "Play / Pause"; case .next: "Next"; case .previous: "Previous"; case .screenDraw: "Draw"
        case .undo: "Undo"; case .redo: "Redo"; case .copy: "Copy"; case .paste: "Paste"; case .selectAll: "Select All"
        case .screenshot: "Screenshot"; case .spotlight: "Spotlight"; case .newTab: "New Tab"; case .closeTab: "Close Tab"
        case .lockScreen: "Lock Screen"; case .missionControl: "Mission Control"
        case .snippet(let id): Store.shared.config.snippets.first { $0.id == id }?.title ?? "Snippet"
        case .openApp(let b): Store.appName(b)
        }
    }

    var symbol: String {
        switch self {
        case .playPause: "playpause.fill"; case .next: "forward.fill"; case .previous: "backward.fill"; case .screenDraw: "pencil.tip.crop.circle"
        case .undo: "arrow.uturn.backward"; case .redo: "arrow.uturn.forward"; case .copy: "doc.on.doc"; case .paste: "doc.on.clipboard"
        case .selectAll: "selection.pin.in.out"; case .screenshot: "camera.viewfinder"; case .spotlight: "magnifyingglass"
        case .newTab: "plus.rectangle"; case .closeTab: "xmark.rectangle"; case .lockScreen: "lock.fill"; case .missionControl: "rectangle.3.group"
        case .snippet: "text.quote"; case .openApp: "app.fill"
        }
    }

    /// Every action a button or gesture can be given, snippets and running apps included.
    static func palette() -> [ActionSpec] {
        let fixed: [ActionSpec] = [.playPause, .next, .previous, .screenDraw, .undo, .redo, .copy, .paste, .selectAll, .screenshot, .spotlight, .newTab, .closeTab, .lockScreen, .missionControl]
        let snippets = Store.shared.config.snippets.map { ActionSpec.snippet($0.id) }
        let apps = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular }.compactMap(\.bundleIdentifier).sorted().map { ActionSpec.openApp($0) }
        return fixed + snippets + apps
    }
}

@Observable final class Store {
    static let shared = Store()
    var config: Config { didSet { save() } }

    private static let url: URL = {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appending(path: "MacPad")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appending(path: "config.json")
    }()

    private init() {
        config = (try? JSONDecoder().decode(Config.self, from: Data(contentsOf: Store.url))) ?? Config()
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
