import SwiftUI

// Pattern Grid - problem solving. Paradigm: matrix reasoning (rule induction across rows and columns).

extension GameInfo {
    static let patternGrid = GameInfo(
        id: "patternGrid",
        name: String(localized: "Missing Piece"),
        area: .problem,
        tagline: String(localized: "Find the piece that completes the grid."),
        symbol: "square.grid.3x3.square",
        howTo: [
            HowToStep(symbol: "square.grid.3x3.fill", title: String(localized: "Study the grid"),
                      text: String(localized: "Each figure has a shape, a colour, a number of copies and a size. Each of these follows a rule across the rows and columns.")),
            HowToStep(symbol: "questionmark.square.fill", title: String(localized: "Fill the gap"),
                      text: String(localized: "Tap the option that belongs in the empty bottom-right square.")),
            HowToStep(symbol: "lightbulb.fill", title: String(localized: "Know the rules"),
                      text: String(localized: "A feature can hold steady along a row, hold steady down a column, or show each of its three looks once in every row.")),
        ],
        // ~16 puzzles: 9 at ~3 s (L1-3) + 6 at ~4.5 s (L4-5) + 1 at L6 = 58.5 s; (3 x (1+...+5) + 6) x 40 = 2040
        refScore: 2000,
        makeView: { AnyView(PatternGridView(session: $0)) }
    )
}

struct PatternGridLogic {
    /// Attribute order: shape, colour, count, size. Every attribute has values 0, 1, 2.
    struct Figure: Hashable {
        var attrs: [Int]
        var shape: Int { attrs[0] }
        var color: Int { attrs[1] }
        var count: Int { attrs[2] + 1 }
        var size: Int { attrs[3] }
    }

    enum Rule: CaseIterable { case sameInRow, sameInColumn, oncePerRow }

    struct Puzzle {
        /// Row-major 3x3; index 8 holds the answer and is hidden on screen.
        let grid: [Figure]
        let options: [Figure]
        let answer: Int
        /// Theme.shapes and Theme.palette indices for attribute values 0, 1, 2.
        let shapes: [Int]
        let colors: [Int]
    }

    static let attributeCount = 4

    static func varyingCount(level: Int) -> Int { level < 4 ? 1 : level < 8 ? 2 : level < 13 ? 3 : 4 }
    static func optionCount(level: Int) -> Int { level < 8 ? 4 : level < 13 ? 5 : 6 }

    static func puzzle<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Puzzle {
        let varying = Set(Array(0..<attributeCount).shuffled(using: &rng).prefix(varyingCount(level: level)))
        var columns: [[Int]] = []
        for a in 0..<attributeCount {
            let perm = [0, 1, 2].shuffled(using: &rng)
            guard varying.contains(a) else {
                columns.append(Array(repeating: perm[0], count: 9))
                continue
            }
            let rule = Rule.allCases.randomElement(using: &rng)!
            let dir = Bool.random(using: &rng) ? 1 : 2
            columns.append((0..<9).map { i in
                let r = i / 3, c = i % 3
                switch rule {
                case .sameInRow: return perm[r]
                case .sameInColumn: return perm[c]
                case .oncePerRow: return perm[(r + dir * c) % 3]
                }
            })
        }
        let grid = (0..<9).map { i in Figure(attrs: columns.map { $0[i] }) }
        let answer = grid[8]

        // Closer distractors at higher levels: one change, in a feature that varies in the grid.
        var oneOff: [Figure] = [], oneOffVarying: [Figure] = [], twoOff: [Figure] = []
        for a in 0..<attributeCount {
            for v in 0..<3 where v != answer.attrs[a] {
                var f = answer
                f.attrs[a] = v
                if varying.contains(a) { oneOffVarying.append(f) } else { oneOff.append(f) }
                for b in (a + 1)..<attributeCount {
                    for u in 0..<3 where u != answer.attrs[b] {
                        var g = f
                        g.attrs[b] = u
                        twoOff.append(g)
                    }
                }
            }
        }
        let pool = level < 8
            ? (oneOffVarying + oneOff + twoOff).shuffled(using: &rng)
            : oneOffVarying.shuffled(using: &rng) + oneOff.shuffled(using: &rng) + twoOff.shuffled(using: &rng)
        let options = ([answer] + pool.prefix(optionCount(level: level) - 1)).shuffled(using: &rng)
        return Puzzle(grid: grid, options: options, answer: options.firstIndex(of: answer)!,
                      shapes: Array(Array(0..<8).shuffled(using: &rng).prefix(3)),
                      colors: Array(Array(0..<Theme.palette.count).shuffled(using: &rng).prefix(3)))
    }
}

struct PatternGridView: View {
    let session: GameSession
    @State private var rng = SystemRandomNumberGenerator()
    @State private var puzzle: PatternGridLogic.Puzzle?
    @State private var reveal: Int?
    @State private var puzzleID = 0

    var body: some View {
        GeometryReader { geo in
            if let puzzle {
                let w = geo.size.width, h = geo.size.height
                let cols = puzzle.options.count == 4 ? 2 : 3
                let rows = CGFloat((puzzle.options.count + cols - 1) / cols)
                let cell = min((w - 16) / 3, (h * 0.56 - 16) / 3)
                let option = min((w - CGFloat(cols - 1) * 10) / CGFloat(cols), (h - cell * 3 - 16 - 40 - rows * 10) / rows)
                let accent = GameInfo.patternGrid.area.color
                let cellShape = RoundedRectangle(cornerRadius: 12, style: .continuous)
                VStack(spacing: 0) {
                    Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                        ForEach(0..<3, id: \.self) { r in
                            GridRow {
                                ForEach(0..<3, id: \.self) { c in
                                    let i = r * 3 + c
                                    let open = i == 8 && reveal == nil
                                    Group {
                                        if open {
                                            Image(systemName: "questionmark")
                                                .font(Theme.title(cell * 0.35))
                                                .foregroundStyle(Theme.gradient(accent))
                                        } else {
                                            FigureView(figure: puzzle.grid[i], puzzle: puzzle, side: cell)
                                        }
                                    }
                                    .frame(width: cell, height: cell)
                                    // Quiet wells on the panel; the open cell is tinted. Same for every cell, so never a cue.
                                    .background(open ? accent.opacity(0.12) : Color.primary.opacity(0.045), in: cellShape)
                                    .overlay {
                                        if i == 8 {
                                            cellShape
                                                .strokeBorder(reveal == nil ? accent : Theme.good,
                                                              style: StrokeStyle(lineWidth: 3, dash: reveal == nil ? [6, 5] : []))
                                        }
                                    }
                                }
                            }
                        }
                    }
                    // One shadow pass for the whole grid: the wells are near-transparent, so it falls under the figures.
                    .compositingGroup()
                    .shadow(color: .black.opacity(0.16), radius: 1.5, y: 1.5)
                    .background {
                        // Drawn 8 pt outside the grid, into the screen padding, so no size changes.
                        Theme.shape.fill(Theme.card)
                            .overlay(Theme.shape.strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
                            .shadow(color: .black.opacity(0.07), radius: 10, y: 4)
                            .padding(-8)
                    }
                    .id(puzzleID)
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
                    Spacer(minLength: 16)
                    LazyVGrid(columns: Array(repeating: GridItem(.fixed(option), spacing: 10), count: cols), spacing: 10) {
                        ForEach(puzzle.options.indices, id: \.self) { i in
                            Button { answer(i) } label: {
                                // Drawn at the grid cell's scale, so size reads the same in grid and options.
                                FigureView(figure: puzzle.options[i], puzzle: puzzle, side: cell)
                                    .frame(width: option, height: option)
                                    .compositingGroup()
                                    .shadow(color: .black.opacity(0.16), radius: 1.5, y: 1.5)
                            }
                            .buttonStyle(PatternGridTile(glow: reveal == i))
                            .opacity(reveal == nil || reveal == i ? 1 : 0.35)
                            .scaleEffect(reveal == i ? 1.05 : 1)
                            .animation(Theme.motion(.snappy(duration: 0.15)), value: reveal)
                            .accessibilityLabel("Option \(i + 1)")
                            .accessibilityIdentifier("option.\(i)")
                        }
                    }
                    .modifier(PatternGridShake(trigger: session.wrongCount))
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(16)
        .task { if puzzle == nil { deal() } }
    }

    private func deal() {
        let p = PatternGridLogic.puzzle(level: session.level, using: &rng)
        withAnimation(Theme.motion(.snappy(duration: 0.18))) {
            puzzle = p
            reveal = nil
            puzzleID += 1
        }
    }

    private func answer(_ i: Int) {
        guard reveal == nil, let puzzle else { return }
        if i == puzzle.answer {
            session.correct(points: 40 * session.level)
            deal()
        } else {
            session.wrong()
            reveal = puzzle.answer
            Task { if await session.sleep(0.6) { deal() } }
        }
    }
}

private struct FigureView: View {
    let figure: PatternGridLogic.Figure
    let puzzle: PatternGridLogic.Puzzle
    /// Reference side for glyph size and spacing (the grid cell), not the box it sits in.
    let side: CGFloat

    private static let sizes: [CGFloat] = [0.5, 0.74, 1.0]

    /// Colour is a puzzle attribute, so the shading stays a short step either side of the true hue
    /// (gentler than lit to deep) to keep yellow and orange as far apart as the flat colours were.
    private static func fill(_ c: Color) -> LinearGradient {
        LinearGradient(colors: [c.mix(with: .white, by: 0.16), c.mix(with: .black, by: 0.08)], startPoint: .top, endPoint: .bottom)
    }

    var body: some View {
        let glyph = side * 0.3 * Self.sizes[figure.size]
        let spots: [CGPoint] = switch figure.count {
        case 1: [.zero]
        case 2: [CGPoint(x: -0.2, y: 0), CGPoint(x: 0.2, y: 0)]
        default: [CGPoint(x: 0, y: -0.19), CGPoint(x: -0.2, y: 0.17), CGPoint(x: 0.2, y: 0.17)]
        }
        ZStack {
            ForEach(spots.indices, id: \.self) { j in
                Image(systemName: Theme.shapes[puzzle.shapes[figure.shape]])
                    .font(.system(size: glyph))
                    .foregroundStyle(Self.fill(Theme.palette[puzzle.colors[figure.color]]))
                    .offset(x: spots[j].x * side, y: spots[j].y * side)
            }
        }
        .accessibilityElement(children: .ignore)
    }
}

/// Option tile: card face on a darker lip; sinks into the lip while pressed, glows green on reveal.
private struct PatternGridTile: ButtonStyle {
    let glow: Bool
    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        configuration.label
            .background {
                shape.fill(Theme.card)
                    .overlay(shape.strokeBorder(glow ? Theme.good : Color.primary.opacity(0.06), lineWidth: glow ? 4 : 1))
                    .shadow(color: glow ? Theme.good.opacity(0.5) : .clear, radius: 8, y: 2)
            }
            .offset(y: down ? 3 : 0)
            .background(Color(.systemGray4), in: shape.offset(y: 4))
            .contentShape(shape)
            .animation(.snappy(duration: 0.1), value: down)
    }
}

/// A short sideways shake (0.17 s) each time the trigger changes; offset only, so input is never blocked.
private struct PatternGridShake: ViewModifier {
    let trigger: Int
    func body(content: Content) -> some View {
        // Under Reduce Motion a miss still flashes and buzzes; it just does not shake.
        let still = Theme.reduceMotion
        return content.keyframeAnimator(initialValue: CGFloat(0), trigger: trigger) { view, x in
            view.offset(x: still ? 0 : x)
        } keyframes: { _ in
            KeyframeTrack {
                LinearKeyframe(-7, duration: 0.04)
                LinearKeyframe(6, duration: 0.05)
                LinearKeyframe(-3, duration: 0.04)
                LinearKeyframe(0, duration: 0.04)
            }
        }
    }
}
