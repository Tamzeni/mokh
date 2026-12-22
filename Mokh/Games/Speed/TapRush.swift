import SwiftUI

// Tap Rush - speed. Paradigm: trail-making style visual search for the next item in a sequence.

extension GameInfo {
    static let tapRush = GameInfo(
        id: "tapRush",
        name: String(localized: "Tile Dash"),
        area: .speed,
        tagline: String(localized: "Hit every tile in order. Fast."),
        symbol: "number.square.fill",
        howTo: [
            HowToStep(symbol: "square.grid.3x3.fill", title: String(localized: "Find the order"),
                      text: String(localized: "Numbered tiles are scattered across the board. Tap them in order, from 1.")),
            HowToStep(symbol: "bolt.fill", title: String(localized: "Clear the board"),
                      text: String(localized: "Every cleared board scores and deals a new one. Bigger boards at higher levels score more.")),
            HowToStep(symbol: "textformat.abc", title: String(localized: "New orders"),
                      text: String(localized: "Later boards count down, or mix numbers and letters: 1, A, 2, B and on. A wrong tap costs a level.")),
        ],
        // ~21 boards climbing to level 7, 3 per level, sum of tiles x level over L1-7 = 174: 3 x 3 x 174 = 1566, minus slips
        refScore: 1500,
        makeView: { AnyView(TapRushView(session: $0)) },
        art: GameArt(tint: Color(rgb: 0x007C94), ink: .dual(0x005466, 0x6FE3F5),
                     backdrop: { TapRushPool() }, icon: { TapRushIcon() })
    )
}

/// The tiled pool from straight above: wavering floor grid, lane lines and ropes, and the deck with a ladder and a towel.
/// The floor grid stays fine and flat, so nothing in the water looks like a tile to tap.
private struct TapRushPool: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let dark = scheme == .dark
        Canvas { ctx, size in
            let w = size.width, h = size.height, u = min(w, h)
            func tone(_ light: UInt32, _ night: UInt32) -> GraphicsContext.Shading { .color(Color(rgb: dark ? night : light)) }
            func box(_ x: CGFloat, _ y: CGFloat, _ bw: CGFloat, _ bh: CGFloat) -> CGRect { CGRect(x: x, y: y, width: bw, height: bh) }
            let water: [Color] = dark ? [Color(rgb: 0x0A2630), Color(rgb: 0x114452)] : [Color(rgb: 0xDDF6F9), Color(rgb: 0xAEE3EC)]
            ctx.fill(Path(box(0, 0, w, h)), with: .linearGradient(Gradient(colors: water), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
            let edge = h - min(h * 0.14, u * 0.28)

            // Everything on the floor bends a little, as seen through moving water.
            func sway(_ t: CGFloat) -> CGFloat { sin(t / u * 19) * u * 0.006 }
            func down(_ x: CGFloat, to end: CGFloat) -> Path {
                var p = Path()
                p.addLines(stride(from: CGFloat(0), through: end + 12, by: 12).map { CGPoint(x: x + sway($0 + x), y: min($0, end)) })
                return p
            }
            let cell = min(max(u * 0.045, 7), 18)
            var grid = Path()
            for x in stride(from: cell / 2, to: w, by: cell) { grid.addPath(down(x, to: edge)) }
            for y in stride(from: cell / 2, to: edge, by: cell) {
                grid.addLines(stride(from: CGFloat(0), through: w + 12, by: 12).map { CGPoint(x: $0, y: y + sway($0 + y)) })
            }
            ctx.stroke(grid, with: tone(0xC5ECF2, 0x12404C), lineWidth: 1)

            // A dark guide line down the middle of each lane, ending in a T before the wall.
            let lanes = max(3, Int(w / (u * 0.3)))
            for i in 0..<lanes {
                let x = (CGFloat(i) + 0.5) * w / CGFloat(lanes), end = edge - u * 0.09
                ctx.stroke(down(x, to: end), with: tone(0xB2E0E9, 0x185261), lineWidth: u * 0.03)
                ctx.fill(Path(box(x - u * 0.05, end, u * 0.1, u * 0.03)), with: tone(0xB2E0E9, 0x185261))
            }

            // Rings from a dive in the top corner, and glints of light near the edges.
            for k in 1...4 {
                let r = u * 0.075 * CGFloat(k)
                ctx.stroke(Path(ellipseIn: box(w * 0.86 - r, h * 0.13 - r, 2 * r, 2 * r)),
                           with: .color(.white.opacity((dark ? 0.16 : 0.85) / Double(k))), lineWidth: max(1, u * 0.008))
            }
            var glints = Path()
            for (x, y, len) in [(0.16, 0.05, 0.12), (0.3, 0.09, 0.08), (0.13, 0.2, 0.09), (0.16, 0.44, 0.07), (0.78, 0.4, 0.09),
                                (0.14, 0.66, 0.1), (0.76, 0.63, 0.08), (0.2, 0.79, 0.12), (0.36, 0.81, 0.09)] as [(CGFloat, CGFloat, CGFloat)] {
                let a = CGPoint(x: x * w, y: y * h), step = len * u / 2
                glints.move(to: a)
                glints.addQuadCurve(to: CGPoint(x: a.x + step, y: a.y), control: CGPoint(x: a.x + step / 2, y: a.y - step * 0.45))
                glints.addQuadCurve(to: CGPoint(x: a.x + 2 * step, y: a.y), control: CGPoint(x: a.x + step * 1.5, y: a.y + step * 0.45))
            }
            ctx.stroke(glints, with: .color(.white.opacity(dark ? 0.16 : 0.8)), style: StrokeStyle(lineWidth: max(1, u * 0.009), lineCap: .round))

            // One lane rope along each side, strung with floats.
            for x in [u * 0.08, w - u * 0.08] {
                var rope = Path()
                rope.move(to: CGPoint(x: x, y: 0))
                rope.addLine(to: CGPoint(x: x, y: edge))
                ctx.stroke(rope, with: tone(0xF7FDFE, 0x3A6672), style: StrokeStyle(lineWidth: u * 0.022, dash: [u * 0.03, u * 0.01]))
                ctx.stroke(rope, with: tone(0xF3BFA9, 0x7B5148),
                           style: StrokeStyle(lineWidth: u * 0.022, dash: [u * 0.03, u * 0.13], dashPhase: u * 0.04))
            }

            // The deck: shade under the lip, pale coping with joints, then warm stone.
            let lip = u * 0.05
            ctx.fill(Path(box(0, edge - u * 0.014, w, u * 0.014)), with: tone(0x8FCBD7, 0x0A2A33))
            ctx.fill(Path(box(0, edge, w, h - edge)), with: tone(0xEFE3D0, 0x2B2A2C))
            ctx.fill(Path(box(0, edge, w, lip)), with: tone(0xFBF6EC, 0x413F40))
            var joints = Path()
            for x in stride(from: u * 0.11, to: w, by: u * 0.22) { joints.addRect(box(x, edge, max(1, u * 0.004), lip)) }
            ctx.fill(joints, with: tone(0xDDD0BB, 0x2B2A2C))

            // A striped towel, half out of view.
            var towel = ctx
            towel.translateBy(x: u * 0.2, y: edge + lip + u * 0.05)
            towel.rotate(by: .degrees(-9))
            towel.fill(Path(box(0, 0, u * 0.3, u * 0.4)), with: tone(0xF6CDBB, 0x5E4541))
            for i in 0..<3 { towel.fill(Path(box(u * (0.04 + 0.09 * CGFloat(i)), 0, u * 0.04, u * 0.4)), with: tone(0xFBEDE4, 0x755852)) }

            // The ladder: rungs under water, two rails bent over the lip.
            let left = w - u * 0.43, right = w - u * 0.3
            for k in 1...3 { ctx.fill(Path(box(left, edge - u * 0.045 * CGFloat(k), right - left, u * 0.014)), with: tone(0x9CCFD9, 0x2C6271)) }
            for x in [left, right] {
                var rail = Path()
                rail.move(to: CGPoint(x: x, y: edge - u * 0.16))
                rail.addLine(to: CGPoint(x: x, y: edge + lip * 1.7))
                ctx.stroke(rail, with: tone(0x9DB4BB, 0x6F868D), style: StrokeStyle(lineWidth: u * 0.02, lineCap: .round))
                ctx.stroke(rail, with: tone(0xE8F1F3, 0xA5B8BE), style: StrokeStyle(lineWidth: u * 0.007, lineCap: .round))
            }
        }
        .clipped()
    }
}

/// Three floating tiles, each bigger than the last, with rings spreading from the one just hit.
private struct TapRushIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s = min(size.width, size.height)
            func square(_ x: CGFloat, _ y: CGFloat, _ side: CGFloat) -> Path {
                Path(roundedRect: CGRect(x: (x - side / 2) * s, y: (y - side / 2) * s, width: side * s, height: side * s),
                     cornerRadius: side * s * 0.24, style: .continuous)
            }
            let tile = Path(roundedRect: CGRect(x: 0.02 * s, y: 0.02 * s, width: 0.96 * s, height: 0.96 * s),
                            cornerRadius: s * 0.22, style: .continuous)
            ctx.fill(tile, with: .linearGradient(Gradient(colors: [Color(rgb: 0x12B5CF), Color(rgb: 0x006680)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: s, y: s)))
            var pool = ctx
            pool.clip(to: tile)
            for (r, fade) in [(0.31, 0.6), (0.43, 0.38), (0.55, 0.2)] as [(CGFloat, Double)] {
                pool.stroke(Path(ellipseIn: CGRect(x: (0.63 - r) * s, y: (0.37 - r) * s, width: 2 * r * s, height: 2 * r * s)),
                            with: .color(.white.opacity(fade)), lineWidth: s * 0.035)
            }
            for (x, y, side) in [(0.17, 0.83, 0.15), (0.35, 0.65, 0.22), (0.63, 0.37, 0.36)] as [(CGFloat, CGFloat, CGFloat)] {
                ctx.fill(square(x, y + side * 0.13, side), with: .color(Color(rgb: 0x00485C)))
                ctx.fill(square(x, y, side), with: .color(Color(rgb: side > 0.3 ? 0xFFD9C7 : 0xF4FDFF)))
            }
            ctx.stroke(tile, with: .color(.white.opacity(0.45)), lineWidth: s * 0.025)
        }
    }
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
                .background(Theme.card, in: Capsule())
                .overlay(Capsule().strokeBorder(GameInfo.tapRush.ink.opacity(0.35), lineWidth: 1))
            GeometryReader { geo in
                let w = geo.size.width, h = geo.size.height
                let side = min(w / Double(TapRushLogic.cols), h / Double(TapRushLogic.rows)) * TapRushLogic.tileFraction
                if let board {
                    ZStack {
                        ForEach(board.tiles.indices, id: \.self) { i in
                            let t = board.tiles[i]
                            let shakes = i == missTile && !Theme.reduceMotion
                            Button { tap(i) } label: { Text(verbatim: t.label).font(Theme.number(28)) }
                                .buttonStyle(ChoiceButtonStyle(tint: GameInfo.tapRush.tint))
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
            // The play surface: a shallow pool just outside the tiles, which can reach the edge of the area.
            .background { TapRushBasin().padding(-8) }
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
        case .up: String(localized: "Tap 1 to \(board.tiles.count) in order")
        case .down: String(localized: "Count down from \(board.tiles.count)")
        case .mixed: String(localized: "Tap 1, A, 2, B... in order")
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

/// Plain still water inside a stone rim. It has no grid, so the numbered tiles are the only squares on the board.
private struct TapRushBasin: View {
    var body: some View {
        Theme.shape.fill(LinearGradient(colors: [.dual(0xD3F1F5, 0x0A2229), .dual(0xEDFAFC, 0x0E2E38)], startPoint: .top, endPoint: .bottom))
            .overlay(Theme.shape.inset(by: 4).strokeBorder(Color.dual(0x9BD3DE, 0x1D5463), lineWidth: 1.5))
            .overlay(Theme.shape.strokeBorder(Color.dual(0xFBF6EC, 0x56585A), lineWidth: 4))
            .shadow(color: .black.opacity(0.14), radius: 8, y: 3)
    }
}
