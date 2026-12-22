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
        makeView: { AnyView(PatternGridView(session: $0)) },
        art: GameArt(tint: Color(rgb: 0x3F5180), ink: .dual(0x2A3D66, 0xC2CFEA),
                     backdrop: { QuiltRoomBackdrop() }, icon: { QuiltRoomIcon() })
    )
}

// MARK: - World: a quilt room

/// A patchwork quilt slung between two turned posts along the bottom, and a narrow runner on each side wall.
/// Patches are long, bent and uneven, in washed denim and straw only: no solid shapes, no bright colours and no
/// rows of three, so nothing can pass for a figure or hint at the grid.
/// Everything is sized by the short side and pinned to an edge, so it fits a card header and an iPad alike.
private struct QuiltRoomBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        LinearGradient(colors: [tone(0xFAF7F0, 0x12151D), tone(0xECE9E4, 0x1B202C)], startPoint: .top, endPoint: .bottom)
            .overlay { Canvas { ctx, size in draw(ctx, size) } }
            .clipped()
    }

    private func tone(_ light: UInt32, _ dark: UInt32) -> Color { Color(rgb: scheme == .dark ? dark : light) }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height, u = min(w, h)
        let wood = tone(0xDFC8A6, 0x5E4E3B), woodDeep = tone(0xCBAF87, 0x75624A)
        let binding = tone(0x9FB0CC, 0x46597F), thread = tone(0xFBFAF6, 0x8494B5)
        let cloths = [tone(0xC6D1E3, 0x2B3853), tone(0xDFE5EF, 0x222B3F), tone(0xB4C2DA, 0x35456A), tone(0xE8DFCB, 0x453F35), tone(0xD2DBE9, 0x273249)]
        let widths: [CGFloat] = [0.17, 0.08, 0.21, 0.12, 0.06, 0.19, 0.1]
        func box(_ x: CGFloat, _ y: CGFloat, _ bw: CGFloat, _ bh: CGFloat, _ r: CGFloat, _ color: Color) {
            ctx.fill(Path(roundedRect: CGRect(x: x, y: y, width: bw, height: bh), cornerRadius: r), with: .color(color))
        }
        func stitch(_ path: Path) {
            ctx.stroke(path, with: .color(thread), style: StrokeStyle(lineWidth: 0.005 * u, lineCap: .round, dash: [0.016 * u, 0.013 * u]))
        }

        // Side runners on wooden dowels, where there is wall enough for them.
        let hem: CGFloat = h - 0.74 * u
        if hem > 0.5 * u {
            for left in [0.02 * u, w - 0.13 * u] {
                let cloth = CGRect(x: left, y: 0.3 * u, width: 0.11 * u, height: hem - 0.3 * u)
                var inner = ctx
                inner.clip(to: Path(roundedRect: cloth, cornerRadii: RectangleCornerRadii(bottomLeading: 0.055 * u, bottomTrailing: 0.055 * u)))
                var y: CGFloat = cloth.minY - 0.04 * u, i = left < w / 2 ? 0 : 3
                while y < hem {
                    // Slanted strips, each side leaning its own way.
                    let tall: CGFloat = widths[i % 7] * u, lean: CGFloat = (left < w / 2 ? 0.03 : -0.03) * u
                    var strip = Path()
                    strip.addLines([CGPoint(x: cloth.minX, y: y - lean), CGPoint(x: cloth.maxX, y: y + lean),
                                    CGPoint(x: cloth.maxX, y: y + tall + 0.1 * u), CGPoint(x: cloth.minX, y: y + tall + 0.1 * u)])
                    inner.fill(strip, with: .color(cloths[(i * 2) % 5]))
                    y += tall
                    i += 1
                }
                for x in [cloth.minX + 0.014 * u, cloth.maxX - 0.014 * u] {
                    stitch(Path { $0.addLines([CGPoint(x: x, y: cloth.minY + 0.02 * u), CGPoint(x: x, y: hem - 0.05 * u)]) })
                }
                box(left - 0.012 * u, 0.29 * u, 0.134 * u, 0.018 * u, 0.009 * u, woodDeep)
            }
        }

        // Two turned posts that hold the big quilt up.
        for x in [0.075 * u, w - 0.075 * u] {
            box(x - 0.02 * u, h - 0.6 * u, 0.04 * u, 0.6 * u, 0.008 * u, wood)
            box(x - 0.032 * u, h - 0.575 * u, 0.064 * u, 0.02 * u, 0.01 * u, woodDeep)
            box(x - 0.026 * u, h - 0.655 * u, 0.052 * u, 0.07 * u, 0.024 * u, wood)
            box(x - 0.032 * u, h - 0.5 * u, 0.064 * u, 0.02 * u, 0.01 * u, woodDeep)
        }

        // The quilt: every seam is the same sagging parabola, further down, so one quad curve draws any stretch of it.
        func sag(_ x: CGFloat, _ down: CGFloat) -> CGPoint {
            let t: CGFloat = 2 * x / w - 1
            return CGPoint(x: x, y: h - 0.19 * u - 0.27 * u * t * t + down * u)
        }
        func follow(_ path: inout Path, _ from: CGFloat, _ to: CGFloat, _ down: CGFloat) {
            let slope: CGFloat = -1.08 * u * (2 * from / w - 1) / w, half: CGFloat = (to - from) / 2
            path.addQuadCurve(to: sag(to, down), control: CGPoint(x: from + half, y: sag(from, down).y + slope * half))
        }
        func seam(_ down: CGFloat) -> Path {
            var line = Path()
            line.move(to: sag(0, down))
            follow(&line, 0, w, down)
            return line
        }
        let bands: [(top: CGFloat, bottom: CGFloat)] = [(0.022, 0.1), (0.1, 0.225), (0.225, 0.285), (0.285, 0.48)]
        for (b, band) in bands.enumerated() {
            var x: CGFloat = -0.05 * CGFloat(b) * u, i = b * 3
            while x < w {
                let wide: CGFloat = widths[i % 7] * u, end: CGFloat = x + wide
                var patch = Path()
                patch.move(to: sag(x, band.top))
                follow(&patch, x, end, band.top)
                patch.addLine(to: sag(end, band.bottom))
                follow(&patch, end, x, band.bottom)
                patch.closeSubpath()
                ctx.fill(patch, with: .color(cloths[i % 5]))
                // A leafy sprig drawn on the wide patches of the second band.
                if b == 1 && wide > 0.15 * u {
                    let foot = sag(x + wide / 2, band.bottom - 0.012)
                    var sprig = Path()
                    sprig.move(to: .zero)
                    sprig.addLine(to: CGPoint(x: 0, y: -0.062 * u))
                    let leaves: [(up: CGFloat, turn: CGFloat)] = [(0.062, 0), (0.044, 1), (0.034, -1), (0.018, 1.1), (0.008, -1.1)]
                    for l in leaves {
                        var leaf = Path()
                        leaf.move(to: .zero)
                        leaf.addQuadCurve(to: CGPoint(x: 0, y: -0.04 * u), control: CGPoint(x: -0.016 * u, y: -0.022 * u))
                        leaf.addQuadCurve(to: .zero, control: CGPoint(x: 0.016 * u, y: -0.022 * u))
                        sprig.addPath(leaf, transform: CGAffineTransform(translationX: 0, y: -l.up * u).rotated(by: l.turn))
                    }
                    let place = CGAffineTransform(translationX: foot.x, y: foot.y).rotated(by: 0.25).scaledBy(x: 0.85, y: 0.85)
                    ctx.stroke(sprig.applying(place), with: .color(binding), lineWidth: 0.004 * u)
                }
                x = end
                i += 1
            }
            stitch(seam(band.top + 0.013))
        }
        ctx.stroke(seam(0.011), with: .color(binding), lineWidth: 0.026 * u)
    }
}

/// A quilt of wavy strips with one corner still open, and the last patch, stitched and round-shouldered, sliding in.
private struct QuiltRoomIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s: CGFloat = min(size.width, size.height)
            let tile = Path(roundedRect: CGRect(x: 0, y: 0, width: s, height: s), cornerRadius: 0.24 * s, style: .continuous)
            ctx.fill(tile, with: .linearGradient(Gradient(colors: [Color(rgb: 0x4F6699), Color(rgb: 0x22315A)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: s, y: s)))
            /// A corner patch: one big round shoulder, three small corners.
            func corner(_ r: CGRect, _ shoulder: CGFloat) -> Path {
                Path(roundedRect: r, cornerRadii: RectangleCornerRadii(topLeading: shoulder, bottomLeading: 0.04 * s, bottomTrailing: 0.08 * s, topTrailing: 0.04 * s))
            }
            let cloth = Path(roundedRect: CGRect(x: 0.13 * s, y: 0.13 * s, width: 0.7 * s, height: 0.7 * s), cornerRadius: 0.09 * s)
            let gap = corner(CGRect(x: 0.45 * s, y: 0.45 * s, width: 0.6 * s, height: 0.6 * s), 0.24 * s)
            var quilt = ctx
            quilt.clip(to: cloth.subtracting(gap))
            quilt.fill(cloth, with: .color(Color(rgb: 0xFAF6EC)))
            let strips: [(y: CGFloat, color: UInt32)] = [(0.36, 0x9DB4DE), (0.52, 0xFAF6EC), (0.68, 0x7F9BD0)]
            for strip in strips {
                var wave = Path()
                wave.move(to: CGPoint(x: 0, y: strip.y * s))
                wave.addCurve(to: CGPoint(x: s, y: strip.y * s), control1: CGPoint(x: 0.35 * s, y: (strip.y - 0.2) * s),
                              control2: CGPoint(x: 0.6 * s, y: (strip.y + 0.2) * s))
                wave.addLine(to: CGPoint(x: s, y: s))
                wave.addLine(to: CGPoint(x: 0, y: s))
                wave.closeSubpath()
                quilt.fill(wave, with: .color(Color(rgb: strip.color)))
            }
            let place = CGAffineTransform(translationX: 0.7 * s, y: 0.7 * s).rotated(by: 0.14)
            let patch = CGRect(x: -0.17 * s, y: -0.17 * s, width: 0.34 * s, height: 0.34 * s)
            ctx.fill(corner(patch, 0.18 * s).applying(place), with: .color(Color(rgb: 0xEBCB97)))
            ctx.stroke(corner(patch.insetBy(dx: 0.045 * s, dy: 0.045 * s), 0.135 * s).applying(place), with: .color(Color(rgb: 0x5C4526)),
                       style: StrokeStyle(lineWidth: 0.018 * s, lineCap: .round, dash: [0.045 * s, 0.035 * s]))
        }
    }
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
                // The ink, not the tint: the open cell has to stand out in dark mode too.
                let accent = GameInfo.patternGrid.ink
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
                        // A denim binding with one row of stitches: the same all round, so never a cue.
                        Theme.shape.fill(Theme.card)
                            .overlay(Theme.shape.strokeBorder(GameInfo.patternGrid.tint, lineWidth: 5))
                            .overlay(Theme.shape.inset(by: 2.5).stroke(.white.opacity(0.6), style: StrokeStyle(lineWidth: 1, dash: [5, 4])))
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
                            // Fade as one piece, or the dark lip shows through the faded cloth.
                            .compositingGroup()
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
                    .colorMark(puzzle.colors[figure.color], on: glyph * 1.2)
                    .offset(x: spots[j].x * side, y: spots[j].y * side)
            }
        }
        .accessibilityElement(children: .ignore)
    }
}

/// Option tile: a plain cloth patch with a stitched edge on a denim lip; sinks into the lip while pressed, glows green on reveal.
private struct PatternGridTile: ButtonStyle {
    let glow: Bool
    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        configuration.label
            .background {
                shape.fill(Theme.card)
                    .overlay(shape.inset(by: 4).stroke(GameInfo.patternGrid.ink.opacity(glow ? 0 : 0.35), style: StrokeStyle(lineWidth: 1, dash: [5, 4])))
                    .overlay(shape.strokeBorder(glow ? Theme.good : Color.primary.opacity(0.06), lineWidth: glow ? 4 : 1))
                    .shadow(color: glow ? Theme.good.opacity(0.5) : .clear, radius: 8, y: 2)
            }
            .offset(y: down ? 3 : 0)
            .background(GameInfo.patternGrid.tint, in: shape.offset(y: 4))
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
