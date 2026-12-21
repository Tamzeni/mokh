import SwiftUI

// Tap Rush - speed. Paradigm: trail-making style visual search for the next item in a sequence.

extension GameInfo {
    static let tapRush = GameInfo(
        id: "tapRush",
        name: "Tile Dash",
        area: .speed,
        tagline: "Hit every tile in order. Fast.",
        symbol: "number.square.fill",
        howTo: [
            HowToStep(symbol: "square.grid.3x3.fill", title: "Find the order",
                      text: "Numbered tiles are scattered across the board. Tap them in order, from 1."),
            HowToStep(symbol: "bolt.fill", title: "Clear the board",
                      text: "Every cleared board scores and deals a new one. Bigger boards at higher levels score more."),
            HowToStep(symbol: "textformat.abc", title: "New orders",
                      text: "Later boards count down, or mix numbers and letters: 1, A, 2, B and on. A wrong tap costs a level."),
        ],
        // ~21 boards climbing to level 7, 3 per level, sum of tiles x level over L1-7 = 174: 3 x 3 x 174 = 1566, minus slips
        refScore: 1500,
        makeView: { AnyView(TapRushView(session: $0)) }
    )
}

struct TapRushLogic {
    enum Mode: Equatable { case up, down, mixed }

    /// Centre in the unit square of the board.
    struct Tile: Equatable {
        var label: String
        var x: Double
        var y: Double
    }

    struct Board {
        var mode: Mode
        var level: Int
        /// In the order they must be tapped.
        var tiles: [Tile]
    }

    /// One tile per cell of a cols x rows grid, so tiles never overlap.
    static let cols = 4, rows = 5
    /// Max offset from the cell centre, in cells. Tiles are at most 0.72 cell wide.
    static let jitter = 0.12
    static let tileFraction = 0.72

    static func tileCount(level: Int) -> Int { min(4 + level / 2, 12) }

    static func modes(level: Int) -> [Mode] {
        switch level {
        case ...6: [.up]
        case 7...12: [.up, .down]
        default: [.down, .mixed]
        }
    }

    static func labels(mode: Mode, count n: Int) -> [String] {
        switch mode {
        case .up: (1...n).map(String.init)
        case .down: (1...n).reversed().map(String.init)
        case .mixed: (0..<n).map { (i: Int) -> String in
            if i % 2 == 0 { return String(i / 2 + 1) }
            let letter = UnicodeScalar(UInt8(65 + i / 2))
            return String(Character(letter))
        }
        }
    }

    static func points(tiles: Int, level: Int) -> Int { 3 * tiles * level }

    static func board<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Board {
        let n = tileCount(level: level)
        let modes = modes(level: level)
        let mode = modes[Int.random(in: 0..<modes.count, using: &rng)]
        let cells = Array(0..<(cols * rows)).shuffled(using: &rng).prefix(n)
        let tiles = zip(labels(mode: mode, count: n), cells).map { label, cell in
            Tile(label: label,
                 x: (Double(cell % cols) + 0.5 + Double.random(in: -jitter...jitter, using: &rng)) / Double(cols),
                 y: (Double(cell / cols) + 0.5 + Double.random(in: -jitter...jitter, using: &rng)) / Double(rows))
        }
        return Board(mode: mode, level: level, tiles: tiles)
    }
}

struct TapRushView: View {
    let session: GameSession
    @State private var rng = SystemRandomNumberGenerator()
    @State private var board: TapRushLogic.Board?
    @State private var next = 0
    @State private var boardID = 0
    /// The tile of the last wrong tap and a counter that replays its shake.
    @State private var missTile: Int?
    @State private var misses = 0

    var body: some View {
        VStack(spacing: 12) {
            Text(hint)
                .font(Theme.body(16).weight(.semibold))
                .foregroundStyle(.primary)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(Area.speed.color.opacity(0.14), in: Capsule())
                .overlay(Capsule().strokeBorder(Area.speed.color.opacity(0.25), lineWidth: 1))
            GeometryReader { geo in
                let w = geo.size.width, h = geo.size.height
                let side = min(w / Double(TapRushLogic.cols), h / Double(TapRushLogic.rows)) * TapRushLogic.tileFraction
                if let board {
                    ZStack {
                        ForEach(board.tiles.indices, id: \.self) { i in
                            let t = board.tiles[i]
                            let shakes = i == missTile && !Theme.reduceMotion
                            Button(t.label) { tap(i) }
                                .buttonStyle(ChoiceButtonStyle(tint: Area.speed.color))
                                .accessibilityIdentifier("tile.\(t.label)")
                                .frame(width: side, height: side)
                                .keyframeAnimator(initialValue: 0.0, trigger: misses) { v, x in
                                    v.offset(x: shakes ? x : 0)
                                } keyframes: { _ in
                                    KeyframeTrack {
                                        LinearKeyframe(6, duration: 0.04)
                                        LinearKeyframe(-6, duration: 0.06)
                                        LinearKeyframe(3, duration: 0.04)
                                        LinearKeyframe(0, duration: 0.04)
                                    }
                                }
                                // A cleared tile pops out (before .position, so it scales about its own centre).
                                .scaleEffect(i < next ? 1.3 : 1)
                                .position(x: t.x * w, y: t.y * h)
                                .opacity(i < next ? 0 : 1)
                                .disabled(i < next)
                        }
                    }
                    .id(boardID)
                    .transition(.scale(scale: 0.94).combined(with: .opacity))
                }
            }
            // The play surface: a raised card just outside the tiles, which can reach the edge of the area.
            .background {
                Theme.shape.fill(Theme.card)
                    .overlay(LinearGradient(colors: [Area.speed.color.opacity(0.07), .clear], startPoint: .top, endPoint: .center))
                    .clipShape(Theme.shape)
                    .overlay(Theme.shape.strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
                    .shadow(color: .black.opacity(0.08), radius: 10, y: 4)
                    .padding(-8)
            }
        }
        .padding(16)
        .task(id: boardID) {
            if boardID > 0 { guard await session.sleep(0.2) else { return } }
            withAnimation(Theme.motion(.snappy(duration: 0.15))) {
                board = TapRushLogic.board(level: session.level, using: &rng)
                next = 0
            }
        }
    }

    private var hint: String {
        guard let board else { return " " }
        return switch board.mode {
        case .up: "Tap 1 to \(board.tiles.count) in order"
        case .down: "Count down from \(board.tiles.count)"
        case .mixed: "Tap 1, A, 2, B... in order"
        }
    }

    private func tap(_ i: Int) {
        guard let board, next < board.tiles.count, i >= next else { return }
        guard i == next else {
            missTile = i
            misses += 1
            session.wrong()
            return
        }
        withAnimation(Theme.motion(.snappy(duration: 0.12))) { next += 1 }
        if next == board.tiles.count {
            session.correct(points: TapRushLogic.points(tiles: board.tiles.count, level: board.level))
            boardID += 1
        }
    }
}
