import SwiftUI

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
        .frame(width: 520, height: 420)
        .padding()
    }

    private var padTab: some View {
        Form {
            Picker("Hold key", selection: $store.config.holdKey) { ForEach(HoldKey.allCases, id: \.self) { Text($0.title) } }
            Picker("Placement", selection: $store.config.placement) { ForEach(Config.Placement.allCases, id: \.self) { Text($0.rawValue.capitalized) } }.pickerStyle(.segmented)
            Slider(value: $store.config.scale, in: 0.6...1.6) { Text("Size") }
            Slider(value: $store.config.opacity, in: 0.2...1) { Text("Opacity") }
            Text("Double-tap the hold key to lock the pad on; double-tap again to release. A locked pad lets clicks through.").font(.caption).foregroundStyle(.secondary)
        }
        .formStyle(.grouped)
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
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.prompt = "Add"
        guard panel.runModal() == .OK, let path = panel.url?.path(percentEncoded: false) else { return }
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
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Picker("Layout", selection: $layoutId) {
                    ForEach(layouts.wrappedValue) { Text($0.title.isEmpty ? "Untitled" : $0.title).tag($0.id) }
                }
                Button("New layout") { newLayout() }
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
            }
            Text(layout.isDefault ? "Default is fixed. Click New layout to make your own."
                 : "Up to 8 buttons, 4 to a page: swipe the top row with two fingers for more.").font(.caption).foregroundStyle(.secondary)
            List {
                ForEach(layouts[index].buttons) { $b in
                    HStack {
                        // One button per app or folder in a layout: hide the ones the other buttons already open.
                        ActionPicker(label: "", action: $b.action, taken: Set(layout.buttons.map(\.action).filter(\.opensSomething)))
                        Button { layouts.wrappedValue[index].buttons.removeAll { $0.id == b.id } } label: { Image(systemName: "minus.circle") }
                            .buttonStyle(.borderless).accessibilityLabel("Remove button")
                    }
                }
                .onMove { layouts.wrappedValue[index].buttons.move(fromOffsets: $0, toOffset: $1) }
                .onDelete { layouts.wrappedValue[index].buttons.remove(atOffsets: $0) }
            }
            .disabled(layout.isDefault)
            .id(layoutId)   // layouts copied from Default share button ids: without this, rows stay bound to the previous layout
            HStack {
                Group {
                    Button("Add button") { layouts.wrappedValue[index].buttons.append(PadButton(.copy)) }
                    Button("Add folder…") { addFolder() }
                }
                .disabled(layout.isDefault || layout.buttons.count >= 8)
                Spacer()
                Button("Discard") { store.draft = nil; if !store.config.layouts.contains(where: { $0.id == layoutId }) { layoutId = store.config.defaultLayout.id } }
                    .disabled(store.draft == nil)
                Button("Save") { if let d = store.draft { store.config.layouts = d; store.draft = nil } }
                    .keyboardShortcut("s").disabled(store.draft == nil)
            }
        }
        .onAppear { store.editing = layoutId }
        .onChange(of: layoutId) { store.editing = layoutId }
        .onDisappear { store.editing = nil }
    }
}

struct ActionPicker: View {
    let label: String
    @Binding var action: ActionSpec
    var taken: Set<ActionSpec> = []

    private var choices: [ActionSpec] {
        let all = ActionSpec.palette()
        // The current action stays listed even if taken, or its app is not running, so the row is never blank.
        return all.filter { $0 == action || !taken.contains($0) } + (all.contains(action) ? [] : [action])
    }

    var body: some View {
        Picker(label, selection: $action) {
            ForEach(choices, id: \.self) { a in Label(a.title, systemImage: a.symbol).tag(a) }
        }
    }
}

struct GesturesTab: View {
    @Bindable var store: Store
    let controller: Controller
    @State private var name = ""
    @State private var action: ActionSpec = .undo

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            List {
                ForEach($store.config.gestures) { $g in
                    HStack { Text(g.name).frame(width: 100, alignment: .leading); ActionPicker(label: "", action: $g.action) }
                }
                .onDelete { store.config.gestures.remove(atOffsets: $0) }
            }
            if let samples = controller.state.recording {
                if samples.count < 3 {
                    Text("Hold the key and draw your shape in the middle of the pad. \(samples.count)/3 done.").font(.callout)
                    Button("Cancel") { stopTeaching() }
                } else {
                    HStack {
                        TextField("Name", text: $name).frame(width: 120)
                        ActionPicker(label: "", action: $action)
                        Button("Save") {
                            store.config.gestures.append(Gesture(name: name.isEmpty ? "Shape" : name, action: action, samples: samples))
                            stopTeaching()
                        }
                        Button("Cancel") { stopTeaching() }
                    }
                }
            } else {
                Button("Teach a new shape") { controller.state.recording = []; controller.state.message = "Draw it 1/3" }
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

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Text a button types for you. Give a button the snippet under Buttons.").font(.caption).foregroundStyle(.secondary)
            List {
                ForEach($store.config.snippets) { $s in
                    VStack(alignment: .leading) {
                        TextField("Title", text: $s.title).font(.headline)
                        TextField("Text", text: $s.text, axis: .vertical).lineLimit(1...4)
                    }
                }
                .onDelete { store.config.snippets.remove(atOffsets: $0) }
            }
            Button("Add snippet") { store.config.snippets.append(Snippet(title: "New snippet", text: "")) }
        }
    }
}
