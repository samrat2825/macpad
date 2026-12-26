import SwiftUI
import UniformTypeIdentifiers

/// The settings window: Pad, Buttons, Gestures, Snippets.
struct SettingsView: View {
    @Bindable var store = Store.shared
    let controller: Controller

    var body: some View {
        TabView {
            padTab.tabItem { Label("Pad", systemImage: "rectangle.and.hand.point.up.left.filled") }
            ButtonsTab(store: store).tabItem { Label("Buttons", systemImage: "square.grid.3x1.below.line.grid.1x2") }
            GesturesTab(store: store, controller: controller).tabItem { Label("Gestures", systemImage: "scribble") }
            SnippetsTab(store: store).tabItem { Label("Snippets", systemImage: "text.quote") }
        }
        .frame(width: 600, height: 540)
        .padding(16)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var padTab: some View {
        Form {
            Section {
                HoldKeyRow(key: $store.config.holdKey)
            } header: {
                Text("Activation")
            } footer: {
                Text("Hold it to show the pad. Double-tap to lock the pad on, double-tap again to release. A locked pad can be clicked and dragged with the pointer.")
                    .font(.caption).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
            }
            Section("Appearance") {
                Picker("Placement", selection: $store.config.placement) { ForEach(Config.Placement.allCases, id: \.self) { Text($0.rawValue.capitalized) } }.pickerStyle(.segmented)
                LabeledContent("Size") {
                    Slider(value: $store.config.scale, in: 0.6...1.6).accessibilityLabel("Size")
                    Text("\(Int((store.config.scale * 100).rounded()))%").foregroundStyle(.secondary).monospacedDigit().frame(width: 44, alignment: .trailing)
                }
                LabeledContent("Opacity") {
                    Slider(value: $store.config.opacity, in: 0.2...1).accessibilityLabel("Opacity")
                    Text("\(Int((store.config.opacity * 100).rounded()))%").foregroundStyle(.secondary).monospacedDigit().frame(width: 44, alignment: .trailing)
                }
            }
        }
        .formStyle(.grouped)
    }
}

/// Shows the hold keys; "Change" takes whatever modifiers are pressed together, saved when they are let go.
struct HoldKeyRow: View {
    @Binding var key: HoldCombo
    @State private var monitor: Any?
    @State private var pressed: [HoldKey] = []   // the most held at once so far
    @State private var hint = HoldKeyRow.prompt
    private static let prompt = "Press 1 to 3 of ⌘, ⌥, ⌃, ⇧ and fn together, then let go. Esc cancels."

    var body: some View {
        LabeledContent("Hold keys") {
            Text(monitor == nil ? key.title : pressed.isEmpty ? "Waiting…" : HoldCombo(keys: pressed).title)
                .font(.body.weight(.semibold)).padding(.horizontal, 10).padding(.vertical, 3)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(Color.primary.opacity(0.10)))
            Button(monitor == nil ? "Change…" : "Cancel") { monitor == nil ? record() : stop() }
            if key != .standard { Button("Reset to Right ⌘") { key = .standard; stop() } }
        }
        .onDisappear { stop() }
        if monitor != nil { Text(hint).font(.caption).foregroundStyle(.secondary) }
    }

    private func record() {
        pressed = []
        hint = Self.prompt
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.flagsChanged, .keyDown]) { event in
            if event.type == .keyDown {
                if event.keyCode == 53 { stop() } else { hint = "Only ⌘, ⌥, ⌃, ⇧ and fn can be held. Esc cancels." }
                return nil
            }
            let down = HoldKey.down(in: event.cgEvent?.flags ?? [])
            if !down.isEmpty {
                if down.count > pressed.count { pressed = down }
            } else if pressed.count > HoldCombo.limit {
                hint = "Three keys at most. Try again."
                pressed = []
            } else if !pressed.isEmpty {
                key = HoldCombo(keys: pressed)
                stop()
            }
            return event
        }
    }

    private func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }
}

struct ButtonsTab: View {
    @Bindable var store: Store
    @State private var layoutId: UUID = Store.shared.config.defaultLayout.id

    /// The draft if there is one, else what is saved. Editing back to the saved state drops the draft.
    private var layouts: Binding<[PadLayout]> {
        Binding(get: { store.draft ?? store.config.layouts }, set: { store.draft = $0 == store.config.layouts ? nil : $0 })
    }
    private var index: Int { layouts.wrappedValue.firstIndex { $0.id == layoutId } ?? 0 }

    private func addFolder() {
        guard let path = choosePath(folder: true)?.path(percentEncoded: false) else { return }
        let action = ActionSpec.openFolder(path)
        if !layouts.wrappedValue[index].buttons.contains(where: { $0.action == action }) { layouts.wrappedValue[index].buttons.append(PadButton(action)) }
    }

    private var layout: PadLayout { layouts.wrappedValue[index] }

    private var runningApps: [NSRunningApplication] {
        NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular && $0.bundleIdentifier != nil }
            .sorted { ($0.localizedName ?? "") < ($1.localizedName ?? "") }
    }

    private var name: Binding<String> {
        Binding(get: { layout.title }, set: { layouts.wrappedValue[index].name = $0 })
    }

    private var usedIn: Binding<String> {
        Binding(get: { layout.everywhere == true ? "all" : layout.app ?? "none" },
                set: { target in layouts.wrappedValue.use(layoutId, in: target, appName: Store.appName(target)) })
    }

    private func newLayout() {
        var l = store.config.defaultLayout
        l.id = UUID(); l.name = "Layout \(layouts.wrappedValue.count)"
        layouts.wrappedValue.append(l)
        layouts.wrappedValue.use(l.id, in: "all")
        layoutId = l.id
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SettingsHeading("Button layouts", symbol: "square.grid.2x2")
            HStack {
                Picker("Layout", selection: $layoutId) {
                    ForEach(layouts.wrappedValue) { Text($0.title.isEmpty ? "Untitled" : $0.title).tag($0.id) }
                }
                Button { newLayout() } label: { Label("New layout", systemImage: "plus") }
                if !layout.isDefault {
                    Button("Remove layout", role: .destructive) { layouts.wrappedValue.remove(at: index); layoutId = store.config.defaultLayout.id }
                }
            }
            if !layout.isDefault {
                HStack {
                    TextField("Name", text: name)
                    Picker("Use in", selection: usedIn) {
                        Text("All apps").tag("all")
                        Text("Nowhere").tag("none")
                        Divider()
                        ForEach(runningApps, id: \.processIdentifier) { Text($0.localizedName ?? $0.bundleIdentifier!).tag($0.bundleIdentifier!) }
                        if let app = layout.app, !runningApps.contains(where: { $0.bundleIdentifier == app }) { Text(layout.appName ?? app).tag(app) }
                    }
                }
                .padding(10)
                .background(Color.primary.opacity(0.035), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            Text(layout.isDefault ? "Default is fixed. Click New layout to make your own."
                 : "Up to 8 buttons, 4 to a page: swipe the top row with two fingers for more.").font(.caption).foregroundStyle(.secondary)
            List {
                ForEach(layouts[index].buttons) { $b in
                    HStack {
                        // One button per app or folder in a layout: hide the ones the other buttons already open.
                        ActionPicker(action: $b.action, taken: Set(layout.buttons.map(\.action).filter(\.opensSomething)))
                        Button { layouts.wrappedValue[index].buttons.removeAll { $0.id == b.id } } label: { Image(systemName: "minus.circle") }
                            .buttonStyle(.borderless).accessibilityLabel("Remove button")
                    }
                }
                .onMove { layouts.wrappedValue[index].buttons.move(fromOffsets: $0, toOffset: $1) }
                .onDelete { layouts.wrappedValue[index].buttons.remove(atOffsets: $0) }
            }
            .card()
            .disabled(layout.isDefault)
            .id(layoutId)   // layouts copied from Default share button ids: without this, rows stay bound to the previous layout
            HStack {
                Group {
                    Button { layouts.wrappedValue[index].buttons.append(PadButton(.copy)) } label: { Label("Add button", systemImage: "plus") }
                    Button { addFolder() } label: { Label("Add folder…", systemImage: "folder.badge.plus") }
                }
                .disabled(layout.isDefault || layout.buttons.count >= 8)
                Spacer()
                Button("Discard") { store.draft = nil; if !store.config.layouts.contains(where: { $0.id == layoutId }) { layoutId = store.config.defaultLayout.id } }
                    .disabled(store.draft == nil)
                Button("Save") { if let d = store.draft { store.config.layouts = d; store.draft = nil } }
                    .buttonStyle(.borderedProminent).keyboardShortcut("s").disabled(store.draft == nil)
            }
        }
        .onAppear { store.editing = layoutId }
        .onChange(of: layoutId) { store.editing = layoutId }
        .onDisappear { store.editing = nil }
    }
}

/// Plain actions first, then Applications and Folders as submenus.
struct ActionPicker: View {
    @Binding var action: ActionSpec
    var taken: Set<ActionSpec> = []

    private var choices: [ActionSpec] {
        let all = ActionSpec.palette()
        // The current action stays listed even if taken, or its app is not running, so it keeps its tick.
        return all.filter { $0 == action || !taken.contains($0) } + (all.contains(action) ? [] : [action])
    }

    var body: some View {
        let choices = choices
        Menu {
            ForEach(choices.filter { !$0.opensSomething }, id: \.self) { item($0) }
            Divider()
            Menu("Applications") {
                ForEach(choices.filter { if case .openApp = $0 { true } else { false } }.sorted { $0.title < $1.title }, id: \.self) { item($0) }
                Divider()
                Button("Choose app…") {
                    if let url = choosePath(folder: false), let id = Bundle(url: url)?.bundleIdentifier { pick(.openApp(id)) }
                }
            }
            Menu("Folders") {
                ForEach(choices.filter { if case .openFolder = $0 { true } else { false } }, id: \.self) { item($0) }
                Divider()
                Button("Choose folder…") {
                    if let url = choosePath(folder: true) { pick(.openFolder(url.path(percentEncoded: false))) }
                }
            }
        } label: {
            Label(action.title, systemImage: action.symbol)
        }
    }

    private func item(_ a: ActionSpec) -> some View {
        Toggle(isOn: Binding(get: { a == action }, set: { _ in action = a })) { Label(a.title, systemImage: a.symbol) }
    }

    private func pick(_ a: ActionSpec) {
        if !taken.contains(a) { action = a }
    }
}

/// The system open panel, for one folder or one app. nil if cancelled.
private func choosePath(folder: Bool) -> URL? {
    let panel = NSOpenPanel()
    panel.canChooseDirectories = folder
    panel.canChooseFiles = !folder
    if !folder {
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
    }
    panel.prompt = "Choose"
    return panel.runModal() == .OK ? panel.url : nil
}

struct GesturesTab: View {
    @Bindable var store: Store
    let controller: Controller
    @State private var name = ""
    @State private var action: ActionSpec = .undo

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SettingsHeading("Recognized gestures", symbol: "scribble")
            List {
                ForEach($store.config.gestures) { $g in
                    HStack {
                        ShapeThumbnail(points: g.samples.first ?? [])
                        Text(g.name).frame(width: 100, alignment: .leading)
                        ActionPicker(action: $g.action)
                        Button { store.config.gestures.removeAll { $0.id == g.id } } label: { Image(systemName: "minus.circle") }
                            .buttonStyle(.borderless).accessibilityLabel("Remove gesture")
                    }
                    .padding(.vertical, 2)
                }
                .onDelete { store.config.gestures.remove(atOffsets: $0) }
            }
            .card()
            if let samples = controller.state.recording {
                if samples.count < 3 {
                    HStack {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Hold the key and draw your shape in the middle of the pad. \(samples.count)/3 done.").font(.callout)
                            ProgressView(value: Double(samples.count), total: 3)
                        }
                        Button("Cancel") { stopTeaching() }
                    }
                    .padding(10)
                    .background(Color.accentColor.opacity(0.07), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                } else {
                    HStack {
                        TextField("Name", text: $name).frame(width: 120)
                        ActionPicker(action: $action)
                        Button("Save") {
                            store.config.gestures.append(Gesture(name: name.isEmpty ? "Shape" : name, action: action, samples: samples))
                            stopTeaching()
                        }
                        .buttonStyle(.borderedProminent)
                        Button("Cancel") { stopTeaching() }
                    }
                }
            } else {
                Button {
                    controller.state.recording = []; controller.state.message = "Draw it 1/3"
                } label: { Label("Teach a new shape", systemImage: "plus") }
                .buttonStyle(.borderedProminent)
            }
        }
    }

    private func stopTeaching() {
        controller.state.recording = nil
        controller.state.message = nil
        name = ""
    }
}

struct SnippetsTab: View {
    @Bindable var store: Store
    @State private var title = ""
    @State private var text = ""
    @State private var editing: UUID?     // the snippet in the fields, nil while adding a new one

    private var complete: Bool { [title, text].allSatisfy { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SettingsHeading("Text snippets", symbol: "text.quote")
            Text("Text a button types for you. Give a button the snippet under Buttons.").font(.caption).foregroundStyle(.secondary)
            List {
                ForEach(store.config.snippets) { s in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(s.title).font(.headline)
                            Text(s.text).lineLimit(1).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button { editing = s.id; title = s.title; text = s.text } label: { Image(systemName: "pencil") }
                            .buttonStyle(.borderless).accessibilityLabel("Edit snippet")
                        Button { store.config.snippets.removeAll { $0.id == s.id }; if editing == s.id { clear() } } label: { Image(systemName: "minus.circle") }
                            .buttonStyle(.borderless).accessibilityLabel("Remove snippet")
                    }
                }
            }
            .card()
            .overlay { if store.config.snippets.isEmpty { Text("No snippets yet").foregroundStyle(.secondary) } }
            VStack(alignment: .leading, spacing: 8) {
                TextField("Name", text: $title)
                TextField("Text to type", text: $text, axis: .vertical).lineLimit(2...4)
            }
            .padding(10)
            .background(Color.primary.opacity(0.035), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            HStack {
                Button(editing == nil ? "Add snippet" : "Save snippet") { save() }
                    .buttonStyle(.borderedProminent).disabled(!complete)
                if editing != nil { Button("Cancel") { clear() } }
                if !complete { Text("A snippet needs a name and text.").font(.caption).foregroundStyle(.secondary) }
            }
        }
    }

    private func save() {
        if let i = store.config.snippets.firstIndex(where: { $0.id == editing }) {
            store.config.snippets[i].title = title
            store.config.snippets[i].text = text
        } else {
            store.config.snippets.append(Snippet(title: title, text: text))
        }
        clear()
    }

    private func clear() { title = ""; text = ""; editing = nil }
}

private struct SettingsHeading: View {
    let title: String
    let symbol: String

    init(_ title: String, symbol: String) {
        self.title = title
        self.symbol = symbol
    }

    var body: some View {
        Label(title, systemImage: symbol)
            .font(.title3.weight(.semibold))
            .padding(.bottom, 2)
    }
}

extension View {
    /// The rounded, outlined box every list in Settings sits in.
    func card() -> some View {
        listStyle(.inset(alternatesRowBackgrounds: false))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.separator)
                    .allowsHitTesting(false)
            }
    }
}

/// A taught shape drawn small. Points have y up, like the trackpad.
struct ShapeThumbnail: View {
    let points: [CGPoint]

    var body: some View {
        Canvas { context, size in
            let xs = points.map(\.x), ys = points.map(\.y)
            guard let x0 = xs.min(), let x1 = xs.max(), let y0 = ys.min(), let y1 = ys.max() else { return }
            let span = max(x1 - x0, y1 - y0, 0.001), side = min(size.width, size.height) - 6
            var path = Path()
            path.addLines(points.map { CGPoint(x: size.width / 2 + ($0.x - (x0 + x1) / 2) / span * side,
                                               y: size.height / 2 - ($0.y - (y0 + y1) / 2) / span * side) })
            context.stroke(path, with: .color(.accentColor), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
        }
        .frame(width: 28, height: 28)
        .background(.quaternary, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        .accessibilityHidden(true)
    }
}
