import SwiftUI

// Spin Match - problem solving. Paradigm: mental rotation (same vs mirror-image judgement).

extension GameInfo {
    static let spinMatch = GameInfo(
        id: "spinMatch",
        name: String(localized: "Flip Side"),
        area: .problem,
        tagline: String(localized: "Just turned, or turned and mirrored?"),
        symbol: "rotate.right.fill",
        howTo: [
            HowToStep(symbol: "square.grid.2x2.fill", title: String(localized: "Two block shapes"),
                      text: String(localized: "The right shape is the left one turned around. Sometimes it was also flipped, like a mirror image.")),
            HowToStep(symbol: "rotate.right.fill", title: String(localized: "Turn it in your head"),
                      text: String(localized: "Tap Same if turning alone gets you the left shape. Tap Mirrored if it was flipped too.")),
            HowToStep(symbol: "plus.square.on.square", title: String(localized: "Bigger and tilted"),
                      text: String(localized: "Later: more blocks, turned by any angle.")),
        ],
        // ~24 answers at ~2.5 s, 3 per level from 1 to 8: (1+...+8) x 3 = 108 level-points x 15 = 1620
        refScore: 1600,
        makeView: { AnyView(SpinMatchView(session: $0)) },
        art: GameArt(tint: Color(rgb: 0x1675D0), ink: .dual(0x0B4687, 0x9CCBFF),
                     backdrop: { PaperTableBackdrop() }, icon: { PaperTableIcon() })
    )
}

// MARK: - World: a paper-folding table

/// Ivory paper, opened out again after folding, behind a table with two pieces of azure folded work.
/// The two pieces are different inventions of uneven panels, so nothing here is a turned or mirrored copy, and nothing is made of blocks.
/// Everything is sized by the short side and pinned to an edge, so it fits a card header and an iPad alike.
private struct PaperTableBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        LinearGradient(colors: [tone(0xFBF8F1, 0x14181F), tone(0xF1EBDD, 0x222A35)], startPoint: .top, endPoint: .bottom)
            .overlay { Canvas { ctx, size in draw(ctx, size) } }
    }

    private func tone(_ light: UInt32, _ dark: UInt32) -> Color { Color(rgb: scheme == .dark ? dark : light) }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height, u = min(w, h)
        let day = tone(0xBBD9F6, 0x3A6FA8), pale = tone(0xD3E7FA, 0x4A80BA), dusk = tone(0x94C0EC, 0x24517F), shade = tone(0x7DAFE2, 0x1B4069)
        let lining = tone(0xFFCB8F, 0xC98A4B), table = tone(0xDCD3C0, 0x2F3947), rim = tone(0xC9BDA5, 0x3D4959)

        // Creases left in the opened sheet: uneven facets, strongest at the sides, gone in the middle and behind the score.
        let columns: [[CGFloat]] = [[0, 0.15, 0.39, 0.5, 0.75, 1.02], [0.05, 0.3, 0.37, 0.67, 0.74, 1.02],
                                    [0.09, 0.22, 0.45, 0.58, 0.78, 1.02], [0, 0.2, 0.36, 0.61, 0.7, 1.02]]
        let across: [CGFloat] = [0, 0.29, 0.74, 1]
        let light: [Double] = [0.5, 0.1, 0.8, 0.3, 1, 0.2, 0.6, 0.05, 0.9, 0.4, 0.3, 0.7, 0.15, 0.55, 0.85, 0.25, 0.65]
        func corner(_ c: Int, _ r: Int) -> CGPoint { CGPoint(x: across[c] * w, y: columns[c][r] * h) }
        for c in [0, 2] {
            let outer: CGFloat = c == 0 ? 0 : w, inner: CGFloat = c == 0 ? 0.3 * w : 0.73 * w
            for r in 0..<5 {
                let halves: [[CGPoint]] = [[corner(c, r), corner(c + 1, r), corner(c, r + 1)],
                                           [corner(c + 1, r), corner(c + 1, r + 1), corner(c, r + 1)]]
                for (k, points) in halves.enumerated() {
                    let depth: Double = light[(c * 3 + r * 2 + k) % light.count] * (r == 0 ? 0.35 : 1)
                    let fold = tone(0xBFCBD6, 0x43566C)
                    ctx.fill(polygon(points), with: .linearGradient(Gradient(colors: [fold.opacity(0.55 * depth), fold.opacity(0)]),
                                                                    startPoint: CGPoint(x: outer, y: 0), endPoint: CGPoint(x: inner, y: 0)))
                }
            }
        }

        // The table, with one flat sheet and a bone folder on it.
        ctx.fill(Path(CGRect(x: 0, y: h - 0.13 * u, width: w, height: 0.13 * u)), with: .color(table))
        ctx.fill(Path(CGRect(x: 0, y: h - 0.02 * u, width: w, height: 0.02 * u)), with: .color(rim))
        func piece(_ x: CGFloat, _ points: [(CGFloat, CGFloat)], _ color: Color) {
            ctx.fill(polygon(points.map { CGPoint(x: x + $0.0 * u, y: h - $0.1 * u) }), with: .color(color))
        }
        piece(w / 2, [(-0.14, 0.035), (0.04, 0.035), (0.075, 0.105), (-0.09, 0.105)], tone(0xFFFDF8, 0x55657A))
        var bone = Path()
        bone.move(to: CGPoint(x: w / 2 - 0.095 * u, y: h - 0.055 * u))
        bone.addQuadCurve(to: CGPoint(x: w / 2 + 0.03 * u, y: h - 0.087 * u), control: CGPoint(x: w / 2 - 0.05 * u, y: h - 0.09 * u))
        bone.addQuadCurve(to: CGPoint(x: w / 2 - 0.095 * u, y: h - 0.055 * u), control: CGPoint(x: w / 2 + 0.03 * u, y: h - 0.052 * u))
        ctx.fill(bone, with: .color(rim))

        // Left: a tall pleated column, each tier leaning its own way, open at the top.
        let left: [CGFloat] = [0.06, 0.03, 0.08, 0.045, 0.09, 0.07], ridge: [CGFloat] = [0.13, 0.11, 0.155, 0.115, 0.145, 0.13]
        let right: [CGFloat] = [0.2, 0.225, 0.185, 0.21, 0.17, 0.19], tier: [CGFloat] = [0.075, 0.16, 0.23, 0.33, 0.41, 0.48]
        piece(0, [(0.13, 0.05), (0.2, 0.075), (0.33, 0.07), (0.25, 0.04)], rim)
        for i in 0..<5 {
            let drop: CGFloat = 0.025
            piece(0, [(left[i], tier[i]), (ridge[i], tier[i] - drop), (ridge[i + 1], tier[i + 1] - drop), (left[i + 1], tier[i + 1])], i % 2 == 0 ? pale : day)
            piece(0, [(ridge[i], tier[i] - drop), (right[i], tier[i]), (right[i + 1], tier[i + 1]), (ridge[i + 1], tier[i + 1] - drop)], i % 2 == 0 ? dusk : shade)
        }
        piece(0, [(left[5], tier[5]), (ridge[5], tier[5] - 0.025), (right[5], tier[5]), (0.125, 0.5)], lining)

        // Right: a low standing screen of uneven panels, one corner folded down to show its lining.
        let post: [CGFloat] = [0.03, -0.08, -0.15, -0.26, -0.31, -0.41], foot: [CGFloat] = [0.075, 0.04, 0.08, 0.035, 0.07, 0.04]
        let top: [CGFloat] = [0.41, 0.33, 0.36, 0.23, 0.26, 0.13]
        for i in 0..<5 {
            piece(w, [(post[i], foot[i]), (post[i], top[i]), (post[i + 1], top[i + 1]), (post[i + 1], foot[i + 1])], [day, dusk, pale, shade, day][i])
        }
        piece(w, [(-0.15, 0.36), (-0.21, 0.289), (-0.15, 0.25)], lining)
    }
}

private func polygon(_ points: [CGPoint]) -> Path {
    var p = Path()
    p.addLines(points)
    p.closeSubpath()
    return p
}

/// One sheet on an azure tile: a corner folded over to show its apricot lining, then its tip folded back again.
private struct PaperTableIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s: CGFloat = min(size.width, size.height)
            let tile = Path(roundedRect: CGRect(x: 0, y: 0, width: s, height: s), cornerRadius: 0.24 * s, style: .continuous)
            ctx.fill(tile, with: .linearGradient(Gradient(colors: [Color(rgb: 0x3F92F0), Color(rgb: 0x0F55AB)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: s, y: s)))
            // The folded points are true reflections across their creases.
            let place = CGAffineTransform(translationX: 0.53 * s, y: 0.53 * s).rotated(by: -0.14).scaledBy(x: 1.08 * s, y: 1.08 * s)
                .translatedBy(x: -0.5, y: -0.5)
            func paper(_ points: [(CGFloat, CGFloat)], _ rgb: UInt32) {
                ctx.fill(polygon(points.map { CGPoint(x: $0.0, y: $0.1) }).applying(place), with: .color(Color(rgb: rgb)))
            }
            paper([(0.2, 0.24), (0.8, 0.24), (0.84, 0.46), (0.36, 0.86), (0.2, 0.84)], 0x0C4488)
            paper([(0.2, 0.2), (0.8, 0.2), (0.8, 0.42), (0.34, 0.8), (0.2, 0.8)], 0xFFFFFF)
            paper([(0.2, 0.2), (0.427, 0.2), (0.2, 0.56)], 0xDCEBFB)
            paper([(0.34, 0.8), (0.394, 0.52), (0.613, 0.384), (0.8, 0.42)], 0xFFB45E)
            paper([(0.394, 0.52), (0.613, 0.384), (0.562, 0.567)], 0xFFF1DE)
        }
    }
}

struct SpinMatchLogic {
    struct Cell: Hashable {
        var x: Int
        var y: Int
    }

    struct Puzzle {
        let left: [Cell]
        /// `left` (mirrored first when `mirrored`) turned by a multiple of 90 degrees.
        let right: [Cell]
        /// Extra drawing rotation of the right figure, in degrees, on top of the turn already in `right`.
        let tilt: Double
        let mirrored: Bool
    }

    static func cellCount(level: Int) -> Int { level < 4 ? 4 : level < 8 ? 5 : level < 12 ? 6 : level < 16 ? 7 : 8 }

    static func puzzle<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Puzzle {
        while true {
            var shape: [Cell]
            repeat { shape = polyomino(cells: cellCount(level: level), using: &rng) } while !isChiral(shape)
            let mirrored = Bool.random(using: &rng)
            // Total visible turn is never near zero, so "Same" is never a plain copy.
            let total = level < 6 ? 90 * Int.random(in: 1...3, using: &rng) : 15 * Int.random(in: 2...22, using: &rng)
            let quarters = Int((Double(total) / 90).rounded())
            var right = mirrored ? mirror(shape) : shape
            for _ in 0..<(quarters % 4) { right = rotate(right) }
            let tilt = Double(total - 90 * quarters)
            // A half-turn-symmetric figure can land on itself; that would be a plain copy too.
            if tilt == 0 && right == shape { continue }
            return Puzzle(left: shape, right: right, tilt: tilt, mirrored: mirrored)
        }
    }

    static func normalized(_ c: [Cell]) -> [Cell] {
        let mx = c.map(\.x).min() ?? 0, my = c.map(\.y).min() ?? 0
        return c.map { Cell(x: $0.x - mx, y: $0.y - my) }.sorted { ($0.y, $0.x) < ($1.y, $1.x) }
    }

    static func rotate(_ c: [Cell]) -> [Cell] { normalized(c.map { Cell(x: -$0.y, y: $0.x) }) }
    static func mirror(_ c: [Cell]) -> [Cell] { normalized(c.map { Cell(x: -$0.x, y: $0.y) }) }

    static func rotations(_ c: [Cell]) -> [[Cell]] {
        var r = [normalized(c)]
        for _ in 0..<3 { r.append(rotate(r.last!)) }
        return r
    }

    /// True when no turn of the mirror image lands on the figure itself.
    static func isChiral(_ c: [Cell]) -> Bool { !rotations(mirror(c)).contains(normalized(c)) }

    static func polyomino<R: RandomNumberGenerator>(cells n: Int, using rng: inout R) -> [Cell] {
        // An array, not a Set, so a seeded generator gives the same figure in every process.
        var cells = [Cell(x: 0, y: 0)]
        while cells.count < n {
            let c = cells.randomElement(using: &rng)!
            let (dx, dy) = [(1, 0), (-1, 0), (0, 1), (0, -1)].randomElement(using: &rng)!
            let next = Cell(x: c.x + dx, y: c.y + dy)
            if !cells.contains(next) { cells.append(next) }
        }
        return normalized(cells)
    }
}

struct SpinMatchView: View {
    let session: GameSession
    @State private var rng = SystemRandomNumberGenerator()
    @State private var puzzle: SpinMatchLogic.Puzzle?
    @State private var reveal: Bool?
    @State private var puzzleID = 0

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("Same shape, or a mirror image?")
                .font(Theme.body(16).weight(.bold))
                .foregroundStyle(GameInfo.spinMatch.ink)
                .padding(.horizontal, 18).padding(.vertical, 6)
                .background { FoldedSheet(fold: 12) }
            if let puzzle {
                GeometryReader { geo in
                    let side = min((geo.size.width - 12) / 2, geo.size.height)
                    HStack(spacing: 12) {
                        FigureDrawing(cells: puzzle.left, angle: 0)
                            .frame(width: side, height: side)
                            .background { FoldedSheet(fold: 20) }
                        FigureDrawing(cells: puzzle.right, angle: puzzle.tilt)
                            .frame(width: side, height: side)
                            .background { FoldedSheet(fold: 20) }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(maxHeight: 260)
                .id(puzzleID)
                .transition(.scale(scale: 0.9).combined(with: .opacity))
            }
            Spacer()
            HStack(spacing: 12) {
                button(String(localized: "Same"), mirrored: false, id: "answer.same")
                button(String(localized: "Mirrored"), mirrored: true, id: "answer.mirrored")
            }
            .disabled(puzzle == nil)
            .modifier(SpinMatchShake(trigger: session.wrongCount))
        }
        .padding(16)
        .task { if puzzle == nil { deal() } }
    }

    /// A sheet of paper with one small corner turned down. Both figures lie on the same sheet, turned the same way,
    /// and the fold stays outside the circle a figure can reach.
    private struct FoldedSheet: View {
        let fold: CGFloat
        var body: some View {
            Canvas { ctx, size in
                let w = size.width, h = size.height
                let sheet = polygon([.zero, CGPoint(x: w - fold, y: 0), CGPoint(x: w, y: fold), CGPoint(x: w, y: h), CGPoint(x: 0, y: h)])
                ctx.fill(sheet, with: .color(Theme.card))
                ctx.stroke(sheet, with: .color(.primary.opacity(0.16)), lineWidth: 1)
                let flap = polygon([CGPoint(x: w - fold, y: 0), CGPoint(x: w, y: fold), CGPoint(x: w - fold, y: fold)])
                ctx.fill(flap, with: .color(.dual(0xFFCB8F, 0xC98A4B)))
            }
            .background(Rectangle().fill(.black.opacity(0.1)).padding(.top, fold).offset(x: 3, y: 4))
        }
    }

    private func button(_ title: String, mirrored: Bool, id: String) -> some View {
        Button(title) { answer(mirrored) }
            .buttonStyle(ChoiceButtonStyle(tint: reveal == mirrored ? Theme.good : GameInfo.spinMatch.tint))
            .opacity(reveal == nil || reveal == mirrored ? 1 : 0.35)
            .scaleEffect(reveal == mirrored ? 1.04 : 1)
            .animation(Theme.motion(.snappy(duration: 0.15)), value: reveal)
            .accessibilityIdentifier(id)
    }

    private func deal() {
        let p = SpinMatchLogic.puzzle(level: session.level, using: &rng)
        withAnimation(Theme.motion(.snappy(duration: 0.15))) {
            puzzle = p
            reveal = nil
            puzzleID += 1
        }
    }

    private func answer(_ mirrored: Bool) {
        guard reveal == nil, let puzzle else { return }
        if mirrored == puzzle.mirrored {
            session.correct(points: 15 * session.level)
            deal()
        } else {
            session.wrong()
            reveal = puzzle.mirrored
            Task { if await session.sleep(0.6) { deal() } }
        }
    }
}

private struct FigureDrawing: View {
    let cells: [SpinMatchLogic.Cell]
    let angle: Double

    var body: some View {
        Canvas { ctx, size in
            let cols = CGFloat((cells.map(\.x).max() ?? 0) + 1), rows = CGFloat((cells.map(\.y).max() ?? 0) + 1)
            // Sized by the diagonal so the figure fits at any angle.
            let s = min(size.width, size.height) * 0.86 / (cols * cols + rows * rows).squareRoot()
            // One flat colour and no shadow: nothing on a block tells which way it was turned or flipped.
            let fill = GraphicsContext.Shading.color(.dual(0x1A72D9, 0x4C9DF5)), edge = GraphicsContext.Shading.color(.dual(0x0B4687, 0xB9DBFF))
            var l = ctx
            l.translateBy(x: size.width / 2, y: size.height / 2)
            l.rotate(by: .degrees(angle))
            for c in cells {
                let rect = CGRect(x: (CGFloat(c.x) - cols / 2) * s, y: (CGFloat(c.y) - rows / 2) * s, width: s, height: s)
                let block = Path(roundedRect: rect.insetBy(dx: 1, dy: 1), cornerRadius: s * 0.15)
                l.fill(block, with: fill)
                l.stroke(block, with: edge, lineWidth: 1.5)
            }
        }
        .accessibilityLabel("Block shape")
    }
}

/// A short sideways shake (0.17 s) each time the trigger changes; offset only, so input is never blocked.
private struct SpinMatchShake: ViewModifier {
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
