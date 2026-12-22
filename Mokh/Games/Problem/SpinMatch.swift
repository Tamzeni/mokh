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
        makeView: { AnyView(SpinMatchView(session: $0)) }
    )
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

    private var accent: Color { GameInfo.spinMatch.area.color }

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("Same shape, or a mirror image?")
                .font(Theme.body(16).weight(.bold))
                .foregroundStyle(GameInfo.spinMatch.area.ink)
                .padding(.horizontal, 14).padding(.vertical, 6)
                .background(accent.opacity(0.14), in: Capsule())
            if let puzzle {
                GeometryReader { geo in
                    let side = min((geo.size.width - 12) / 2, geo.size.height)
                    HStack(spacing: 12) {
                        FigureDrawing(cells: puzzle.left, angle: 0)
                            .frame(width: side, height: side)
                            .background { panel }
                        FigureDrawing(cells: puzzle.right, angle: puzzle.tilt)
                            .frame(width: side, height: side)
                            .background { panel }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(maxHeight: 260)
                .id(puzzleID)
                .transition(.scale(scale: 0.9).combined(with: .opacity))
            }
            Spacer()
            HStack(spacing: 12) {
                button("Same", mirrored: false, id: "answer.same")
                button("Mirrored", mirrored: true, id: "answer.mirrored")
            }
            .disabled(puzzle == nil)
            .modifier(SpinMatchShake(trigger: session.wrongCount))
        }
        .padding(16)
        .task { if puzzle == nil { deal() } }
    }

    /// Raised card behind each figure; the shadow sits on the card only.
    private var panel: some View {
        Theme.shape.fill(Theme.card)
            .overlay(Theme.shape.strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
            .shadow(color: .black.opacity(0.07), radius: 10, y: 4)
    }

    private func button(_ title: String, mirrored: Bool, id: String) -> some View {
        Button(title) { answer(mirrored) }
            .buttonStyle(ChoiceButtonStyle(tint: reveal == mirrored ? Theme.good : GameInfo.spinMatch.area.color))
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
            let color = GameInfo.spinMatch.area.color
            let shading = Gradient(colors: [color.lit, color.deep])
            // Light always falls from the screen's top-left, whatever the figure's angle, so the
            // shading is identical on both figures and gives no hint about the answer.
            let r = -angle * Double.pi / 180
            let toLocal = { (v: CGPoint) in CGPoint(x: v.x * cos(r) - v.y * sin(r), y: v.x * sin(r) + v.y * cos(r)) }
            let lightFrom = toLocal(CGPoint(x: -s / 2, y: -s / 2)), lightTo = toLocal(CGPoint(x: s / 2, y: s / 2))
            // One shadow for the whole figure, cast in screen space after rotation.
            var shadowed = ctx
            shadowed.addFilter(.shadow(color: color.deep.opacity(0.45), radius: 3, x: 0, y: 2))
            shadowed.drawLayer { l in
                l.translateBy(x: size.width / 2, y: size.height / 2)
                l.rotate(by: .degrees(angle))
                for c in cells {
                    let rect = CGRect(x: (CGFloat(c.x) - cols / 2) * s, y: (CGFloat(c.y) - rows / 2) * s, width: s, height: s)
                    let block = Path(roundedRect: rect.insetBy(dx: 1, dy: 1), cornerRadius: s * 0.15)
                    let mid = CGPoint(x: rect.midX, y: rect.midY)
                    l.fill(block, with: .linearGradient(shading,
                                                        startPoint: CGPoint(x: mid.x + lightFrom.x, y: mid.y + lightFrom.y),
                                                        endPoint: CGPoint(x: mid.x + lightTo.x, y: mid.y + lightTo.y)))
                    l.stroke(block, with: .color(color.deep.mix(with: .black, by: 0.25)), lineWidth: 1.5)
                }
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
