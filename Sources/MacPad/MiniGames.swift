import SwiftUI

struct PairsBoard {
    let cards: [String]
    private(set) var selected: [Int] = []
    private(set) var matched = Set<Int>()
    private(set) var attempts = 0

    init(cards: [String] = ["◆", "●", "★", "▲", "◆", "●", "★", "▲"].shuffled()) {
        self.cards = cards
    }

    mutating func pick(_ i: Int) {
        guard cards.indices.contains(i), !matched.contains(i) else { return }
        if selected.count == 2 { selected.removeAll() }
        guard !selected.contains(i) else { return }
        selected.append(i)
        if selected.count == 2 {
            attempts += 1
            if cards[selected[0]] == cards[i] {
                matched.formUnion(selected)
                selected.removeAll()
            }
        }
    }
}

struct LightsBoard {
    private(set) var lit = Set<Int>()
    private(set) var moves = 0

    // Start from the solved board so reversing the scramble always works.
    init(scramble: [Int] = Array((0..<9).shuffled().prefix(4))) {
        for i in scramble { press(i) }
        moves = 0
    }

    mutating func press(_ i: Int) {
        guard (0..<9).contains(i) else { return }
        for j in 0..<9 where abs(i / 3 - j / 3) + abs(i % 3 - j % 3) <= 1 {
            if !lit.insert(j).inserted { lit.remove(j) }
        }
        moves += 1
    }
}

struct MiniGames: View {
    @State private var pairs = PairsBoard()
    @State private var lights = LightsBoard()
    @State private var playingPairs = true

    var body: some View {
        VStack(spacing: 8) {
            Picker("Game", selection: $playingPairs) {
                Text("Find Pairs").tag(true)
                Text("Lights").tag(false)
            }.pickerStyle(.segmented).labelsHidden()
            if playingPairs {
                Text(pairs.matched.count == pairs.cards.count
                     ? "All pairs found in \(pairs.attempts) tries!"
                     : "Match the symbols · \(pairs.attempts) tries")
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4)) {
                    ForEach(pairs.cards.indices, id: \.self) { i in
                        let visible = pairs.selected.contains(i) || pairs.matched.contains(i)
                        Button { pairs.pick(i) } label: {
                            Text(visible ? pairs.cards[i] : "?").font(.title)
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .disabled(pairs.matched.contains(i))
                    }
                }
                Button("New game") { pairs = PairsBoard() }
            } else {
                Text(lights.lit.isEmpty ? "Solved in \(lights.moves) moves!" : "Turn off every light · \(lights.moves) moves")
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3)) {
                    ForEach(0..<9, id: \.self) { i in
                        Button { lights.press(i) } label: {
                            Image(systemName: lights.lit.contains(i) ? "lightbulb.fill" : "lightbulb")
                                .font(.title2).frame(maxWidth: .infinity, minHeight: 30)
                        }
                        .accessibilityLabel("Light \(i + 1), \(lights.lit.contains(i) ? "on" : "off")")
                        .disabled(lights.lit.isEmpty)
                    }
                }
                Button("New game") { lights = LightsBoard() }
            }
        }
        .buttonStyle(.bordered)
    }
}
