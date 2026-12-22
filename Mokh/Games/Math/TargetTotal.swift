import SwiftUI

// Target Total - math. Pick tiles from a grid that add up exactly to the target.

extension GameInfo {
    static let targetTotal = GameInfo(
        id: "targetTotal",
        name: String(localized: "Nail It"),
        area: .math,
        tagline: String(localized: "Pick tiles that hit the target exactly."),
        symbol: "target",
        howTo: [
            HowToStep(symbol: "target", title: String(localized: "Hit the target"),
                      text: String(localized: "Tap number tiles, or drag across them in one stroke, to hit the target exactly. Your running total follows your finger.")),
            HowToStep(symbol: "hand.draw.fill", title: String(localized: "Change your mind"),
                      text: String(localized: "Tap a picked tile again to drop it, or slide back one tile to undo the last pick. Overshoot and your picks clear, costing a miss.")),
            HowToStep(symbol: "square.grid.3x3.fill", title: String(localized: "Bigger boards"),
                      text: String(localized: "Later targets need three tiles or more, the board grows to 5 × 5, and negative tiles appear. Grab those first.")),
        ],
        // ~18 two-tile targets: 9 at ~2.5 s (L1-3) + 9 at ~3.5 s (L4-6) = 54 s, the first L7 three-tile target (~7 s) misses the bell: 20 x 2 x 3 x (1+...+6) = 2520
        refScore: 2500,
        makeView: { AnyView(TargetTotalView(session: $0)) }
    )
}

struct TargetTotalLogic {
    struct Tile: Identifiable, Equatable {
        let id: Int
        let value: Int
    }

    private(set) var tiles: [Tile] = []
    private(set) var columns = 0
    private(set) var target = 0
    /// Indices of one subset that sums to the target.
    private(set) var solution: [Int] = []
    private var nextID = 0

    static func columns(level: Int) -> Int { level >= 11 ? 5 : 4 }
    static func minTiles(level: Int) -> Int { level >= 7 ? 3 : 2 }
    static func hasNegatives(level: Int) -> Bool { level >= 15 }
    static func maxTile(level: Int) -> Int { level < 4 ? 9 : level < 10 ? 15 : 20 }

    static func points(level: Int, tilesUsed: Int) -> Int { 20 * level * tilesUsed }

    /// A fresh board and target.
    mutating func deal<R: RandomNumberGenerator>(level: Int, using rng: inout R) {
        columns = Self.columns(level: level)
        tiles = []
        for _ in 0..<columns * columns { tiles.append(newTile(level: level, using: &rng)) }
        pickTarget(level: level, using: &rng)
    }

    /// Swaps out the used tiles and deals a new target; a new board if the level changed its size.
    mutating func replace<R: RandomNumberGenerator>(_ used: [Int], level: Int, using rng: inout R) {
        guard columns == Self.columns(level: level) else { return deal(level: level, using: &rng) }
        for i in used { tiles[i] = newTile(level: level, using: &rng) }
        pickTarget(level: level, using: &rng)
    }

    private mutating func newTile<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Tile {
        nextID += 1
        // Capped, because solutions mostly use positives and negatives would otherwise pile up.
        let negative = Self.hasNegatives(level: level) && tiles.filter { $0.value < 0 }.count < columns
            && Double.random(in: 0..<1, using: &rng) < 0.25
        let v = negative ? -Int.random(in: 1...9, using: &rng) : Int.random(in: 1...Self.maxTile(level: level), using: &rng)
        return Tile(id: nextID, value: v)
    }

    /// The target is the sum of a real subset, so the board is always solvable.
    private mutating func pickTarget<R: RandomNumberGenerator>(level: Int, using rng: inout R) {
        let minT = Self.minTiles(level: level)
        let maxT = minT + (level >= 10 ? 1 : 0)
        var attempt = 0
        while true {
            attempt += 1
            let pick = Array(tiles.indices.shuffled(using: &rng).prefix(Int.random(in: minT...maxT, using: &rng)))
            let sum = pick.reduce(0) { $0 + tiles[$1].value }
            guard sum > 0 else { continue }
            // Prefer targets no smaller group reaches; after many tries accept any (still solvable).
            if attempt < 60 && reachable(sum, withFewerThan: minT) { continue }
            target = sum
            solution = pick.sorted()
            return
        }
    }

    /// True if one tile, or (for min 3) two tiles, already sum to `t`.
    func reachable(_ t: Int, withFewerThan m: Int) -> Bool {
        let v = tiles.map(\.value)
        if v.contains(t) { return true }
        guard m >= 3 else { return false }
        for i in v.indices { for j in v.indices where j > i && v[i] + v[j] == t { return true } }
        return false
    }
}

struct TargetTotalView: View {
    let session: GameSession
    @State private var rng = SystemRandomNumberGenerator()
    @State private var logic = TargetTotalLogic()
    @State private var selected: [Int] = []
    // Stroke state: finger position, tiles added by this stroke in order, the tile last
    // entered, and whether the stroke already hit or passed the target (then it adds nothing more).
    @State private var finger: CGPoint?
    @State private var path: [Int] = []
    @State private var lastHit: Int?
    @State private var locked = false

    private var total: Int { selected.reduce(0) { $0 + logic.tiles[$1].value } }

    var body: some View {
        GeometryReader { geo in
            let cols = max(logic.columns, 1)
            let spacing: CGFloat = 8
            let side = min((geo.size.width - spacing * CGFloat(cols - 1)) / CGFloat(cols),
                           (geo.size.height - 140 - spacing * CGFloat(cols - 1)) / CGFloat(cols))
            let board = side * CGFloat(cols) + spacing * CGFloat(cols - 1)
            VStack(spacing: 20) {
                HStack(spacing: 12) {
                    readout("TARGET", logic.target, lit: true, id: "targetTotal.target")
                    readout("TOTAL", total, lit: false, id: "targetTotal.total")
                        .modifier(TargetTotalShake(trigger: session.wrongCount))
                }
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(side), spacing: spacing), count: cols),
                          spacing: spacing) {
                    ForEach(Array(logic.tiles.enumerated()), id: \.element.id) { i, tile in
                        tileView(i, tile, side: side)
                    }
                }
                .frame(width: board, height: board)
                .contentShape(Rectangle())
                .gesture(stroke(cols: cols, side: side, spacing: spacing))
                .overlay(alignment: .topLeading) { bubble(board: board) }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(16)
        .task { logic.deal(level: session.level, using: &rng) }
    }

    /// TARGET is a lit gradient card, TOTAL a plain raised card. Padding keeps the pair well inside the 140 pt the board leaves.
    private func readout(_ title: String, _ value: Int, lit: Bool, id: String) -> some View {
        let accent = Area.math.color
        return VStack(spacing: 2) {
            Text(title).font(Theme.text(.caption, .bold)).foregroundStyle(lit ? AnyShapeStyle(.white.opacity(0.85)) : AnyShapeStyle(.secondary))
            Text(ArithOp.text(value))
                .font(Theme.number(44))
                .foregroundStyle(lit ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
                .contentTransition(.numericText())
                .accessibilityIdentifier(id)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .background {
            if lit {
                Theme.shape.fill(Theme.gradient(accent))
                    .overlay(Theme.shape.strokeBorder(.white.opacity(0.22), lineWidth: 1))
                    .shadow(color: accent.opacity(0.35), radius: 8, y: 4)
            } else {
                Theme.shape.fill(Theme.card)
                    .overlay(Theme.shape.strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
                    .shadow(color: .black.opacity(0.07), radius: 10, y: 4)
            }
        }
    }

    /// Idle tiles are quiet cards on a darker lip (no shadow: up to 25 of them); picked ones glow
    /// and pop; the tile under the finger sinks into its lip. Hit-testing is by board maths, so none of this moves targets.
    private func tileView(_ i: Int, _ tile: TargetTotalLogic.Tile, side: CGFloat) -> some View {
        let on = selected.contains(i)
        let down = finger != nil && lastHit == i
        let pop: CGFloat = on && !Theme.reduceMotion ? 1.07 : 1
        let accent = Area.math.color
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return Text(ArithOp.text(tile.value))
            .font(Theme.number(side > 76 ? 32 : 26))
            .foregroundStyle(on ? .white : tile.value < 0 ? Theme.bad : .primary)
            .frame(width: side, height: side)
            .background {
                if on {
                    shape.fill(Theme.gradient(accent))
                        .overlay(shape.strokeBorder(.white.opacity(0.22), lineWidth: 1))
                        .shadow(color: accent.opacity(0.5), radius: 6, y: 3)
                } else {
                    shape.fill(Theme.card).overlay(shape.strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
                }
            }
            .offset(y: down ? 3 : 0)
            .background(on ? accent.deep.mix(with: .black, by: 0.2) : Color(.systemGray4), in: shape.offset(y: 3))
            .keyframeAnimator(initialValue: CGFloat(1), trigger: on) { view, k in
                view.scaleEffect(k)
            } keyframes: { _ in
                KeyframeTrack {
                    CubicKeyframe(pop, duration: 0.07)
                    CubicKeyframe(1, duration: 0.09)
                }
            }
            .animation(.snappy(duration: 0.1), value: down)
            .transition(.scale(scale: 0.9).combined(with: .opacity))
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
            .accessibilityIdentifier("tile.\(i)")
            .accessibilityAction { tap(i) }
    }

    /// The running total, floating above the finger while a stroke is picking tiles.
    @ViewBuilder private func bubble(board: CGFloat) -> some View {
        if let finger, !locked, !selected.isEmpty {
            Text(ArithOp.text(total))
                .font(Theme.number(24))
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(Theme.gradient(Area.math.color), in: Capsule())
                .shadow(color: Area.math.color.opacity(0.4), radius: 6, y: 3)
                .fixedSize()
                .position(x: min(max(finger.x, 32), board - 32), y: finger.y - 56)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }

    /// One touch. Touch-down acts exactly like a tap; then each tile the finger enters is
    /// added once, and sliding back onto the tile before the last one undoes the last pick.
    /// During the drag only a tile's inner 70% counts, so a diagonal stroke does not clip corners.
    private func stroke(cols: Int, side: CGFloat, spacing: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { v in
                let start = finger == nil
                if start { path = []; lastHit = nil; locked = false }
                finger = v.location
                guard !locked,
                      let i = index(at: v.location, cols: cols, side: side, spacing: spacing, inner: start ? 1 : 0.7),
                      i != lastHit else { return }
                lastHit = i
                if start {
                    if let k = selected.firstIndex(of: i) {
                        withAnimation(Theme.motion(.snappy(duration: 0.12))) { _ = selected.remove(at: k) }
                    } else if add(i) { path = [i] } else { locked = true }
                } else if path.count >= 2, path[path.count - 2] == i {
                    let last = path.removeLast()
                    withAnimation(Theme.motion(.snappy(duration: 0.12))) { selected.removeAll { $0 == last } }
                } else if !selected.contains(i) {
                    if add(i) { path.append(i) } else { locked = true }
                }
            }
            .onEnded { _ in
                finger = nil
                path = []
                lastHit = nil
                locked = false
            }
    }

    /// The tile under `p` when `p` lies inside the central `inner` fraction of it.
    private func index(at p: CGPoint, cols: Int, side: CGFloat, spacing: CGFloat, inner: CGFloat) -> Int? {
        let pitch = side + spacing
        guard p.x >= 0, p.y >= 0 else { return nil }
        let c = Int(p.x / pitch), r = Int(p.y / pitch)
        guard c < cols, r < cols else { return nil }
        let half = side * inner / 2
        guard abs(p.x - (CGFloat(c) * pitch + side / 2)) <= half,
              abs(p.y - (CGFloat(r) * pitch + side / 2)) <= half else { return nil }
        let i = r * cols + c
        return logic.tiles.indices.contains(i) ? i : nil
    }

    private func tap(_ i: Int) {
        if let k = selected.firstIndex(of: i) {
            withAnimation(Theme.motion(.snappy(duration: 0.12))) { _ = selected.remove(at: k) }
            return
        }
        add(i)
    }

    /// Adds a tile. Returns false when that reached or passed the target (picks are cleared).
    @discardableResult
    private func add(_ i: Int) -> Bool {
        withAnimation(Theme.motion(.snappy(duration: 0.12))) { selected.append(i) }
        if total > logic.target {
            session.wrong()
            withAnimation(Theme.motion(.snappy(duration: 0.18))) { selected = [] }
            return false
        } else if total == logic.target {
            session.correct(points: TargetTotalLogic.points(level: session.level, tilesUsed: selected.count))
            withAnimation(Theme.motion(.snappy(duration: 0.18))) {
                logic.replace(selected, level: session.level, using: &rng)
                selected = []
            }
            return false
        }
        return true
    }
}

/// A short sideways shake (0.17 s) each time the trigger changes; offset only, so input is never blocked.
private struct TargetTotalShake: ViewModifier {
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
