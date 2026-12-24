import SwiftUI
import AppKit

/// A separate window so presenters can share just their slides. A display
/// capture can still include it. Always start covered, even after reopening.
final class PadPanel {
    static let notes = PadPanel()
    private var panel: NSPanel?

    func toggle<Content: View>(_ title: String, @ViewBuilder content: () -> Content) {
        if let panel, panel.isVisible {
            panel.orderOut(nil)
            self.panel = nil
            return
        }
        let window = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 420, height: 340),
                             styleMask: [.titled, .closable, .resizable, .nonactivatingPanel],
                             backing: .buffered, defer: false)
        window.title = title
        window.isReleasedWhenClosed = false
        window.hidesOnDeactivate = false
        window.level = .floating
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.contentView = NSHostingView(rootView: CoveredPanel(content: content()))
        window.contentMinSize = NSSize(width: 360, height: 300)
        window.center()
        panel = window
        window.orderFrontRegardless()
    }
}

private struct CoveredPanel<Content: View>: View {
    let content: Content
    @State private var revealed = false

    var body: some View {
        VStack(spacing: 12) {
            if revealed {
                HStack {
                    Text("Visible in full-screen shares").font(.caption)
                    Spacer()
                    Button("Cover") { revealed = false }
                }
                content
            } else {
                Image(systemName: "rectangle.on.rectangle").font(.largeTitle)
                Text("Check what you’re sharing").font(.headline)
                Text("Share only your slides or browser tab. Anyone viewing this display may see this panel.")
                    .multilineTextAlignment(.center)
                Button("Reveal") { revealed = true }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

enum CueCards {
    static func pages(_ text: String) -> [String] {
        let lines = text.replacingOccurrences(of: "\r\n", with: "\n")
            .components(separatedBy: "\n")
        let groups = lines.split { $0.trimmingCharacters(in: .whitespaces) == "---" }
        let cards: [String] = groups.map { $0.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return cards.isEmpty ? [""] : cards
    }
}

struct PresenterNotes: View {
    @AppStorage("presenterNotes.text") private var text = ""
    @AppStorage("presenterNotes.size") private var size = 22.0
    @State private var editing = false
    @State private var index = 0

    var body: some View {
        if editing {
            Text("Put --- on its own line between cards. Edits save locally.")
                .font(.caption)
            TextEditor(text: $text).font(.body)
            Button("Done") {
                index = min(index, CueCards.pages(text).count - 1)
                editing = false
            }
        } else {
            let cards = CueCards.pages(text)
            let page = min(index, cards.count - 1)
            HStack {
                Button("Edit") { editing = true }
                Spacer()
                Stepper("Size \(Int(size))", value: $size, in: 14...44, step: 2)
            }
            ScrollView {
                Text(verbatim: cards[page].isEmpty ? "Choose Edit to write your first cue." : cards[page])
                    .font(.system(size: CGFloat(size)))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
            }
            .id(page)
            .frame(maxHeight: .infinity)
            HStack {
                Button("Previous") { index = page - 1 }.disabled(page == 0)
                Spacer()
                Text("\(page + 1) / \(cards.count)").monospacedDigit()
                Spacer()
                Button("Next") { index = page + 1 }.disabled(page == cards.count - 1)
            }
        }
    }
}
