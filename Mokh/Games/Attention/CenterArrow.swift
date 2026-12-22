import SwiftUI

// Center Arrow - attention. Paradigm: flanker task (respond to the centre, ignore the neighbours).

extension GameInfo {
    static let centerArrow = GameInfo(
        id: "centerArrow",
        name: String(localized: "Dead Centre"),
        area: .attention,
        tagline: String(localized: "Swipe where the middle arrow points."),
        symbol: "arrow.left.arrow.right",
        howTo: [
            HowToStep(symbol: "arrow.right", title: String(localized: "Find the middle"),
                      text: String(localized: "Arrows swarm the screen. Only the one dead centre counts.")),
            HowToStep(symbol: "hand.draw.fill", title: String(localized: "Swipe its way"),
                      text: String(localized: "Swipe anywhere, the way the centre arrow points. Ignore the decoys around it.")),
            HowToStep(symbol: "timer", title: String(localized: "Beat the clock"),
                      text: String(localized: "The timer shrinks as you climb. Later: up and down arrows (swipe up or down), bigger swarms and shifting positions.")),
        ],
        refScore: 7000, // ~75 trials of ~0.8 s, ~70 correct at a mean level of ~10: 70 x 10 x 10
        makeView: { AnyView(CenterArrowView(session: $0)) }
    )
}

struct CenterArrowLogic {
    enum Direction: Int, CaseIterable {
        case up, right, down, left

        var degrees: Double { Double(rawValue) * 90 }
        var name: String { ["up", "right", "down", "left"][rawValue] }
        var symbol: String { "arrow.\(name)" }
    }

    struct Arrow: Equatable {
        var x: Int
        var y: Int
        var direction: Direction
    }

    struct Trial {
        var arrows: [Arrow]
        var answer: Direction
        /// Cluster position from -1 (left or top edge) to 1 (right or bottom edge).
        var offset: CGPoint
        var deadline: TimeInterval
        var extent: Int { arrows.map { max(abs($0.x), abs($0.y)) }.max() ?? 0 }
    }

    static func directions(level: Int) -> [Direction] { level >= 6 ? Direction.allCases : [.left, .right] }
    /// 3.0 s at level 1 down to about 0.9 s at level 20.
    static func deadline(level: Int) -> TimeInterval { max(0.9, 3.0 - 0.11 * Double(level - 1)) }
    static func movesAround(level: Int) -> Bool { level >= 10 }

    /// Grid slots of the cluster, centre included: a row of 5, then a cross of 9,
    /// then a diamond of 13, then a diamond of 25.
    static func slots(level: Int) -> [(x: Int, y: Int)] {
        let r = level >= 17 ? 3 : 2
        var s: [(x: Int, y: Int)] = []
        for y in -r...r {
            for x in -r...r {
                let keep = level < 9 ? y == 0 && abs(x) <= 2
                    : level < 12 ? (x == 0 || y == 0) && abs(x) + abs(y) <= 2
                    : abs(x) + abs(y) <= r
                if keep { s.append((x, y)) }
            }
        }
        return s
    }

    static func make<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Trial {
        let dirs = directions(level: level)
        let answer = dirs.randomElement(using: &rng)!
        let others = dirs.filter { $0 != answer }
        let congruent = level <= 2 || Bool.random(using: &rng)
        let flank = congruent ? answer : others.randomElement(using: &rng)!
        // From level 15 incongruent clusters mix several wrong directions.
        let mixed = level >= 15 && !congruent
        var arrows: [Arrow] = []
        for s in slots(level: level) {
            let d = s.x == 0 && s.y == 0 ? answer : mixed ? others.randomElement(using: &rng)! : flank
            arrows.append(Arrow(x: s.x, y: s.y, direction: d))
        }
        let offset = movesAround(level: level)
            ? CGPoint(x: Double.random(in: -1...1, using: &rng), y: Double.random(in: -1...1, using: &rng))
            : .zero
        return Trial(arrows: arrows, answer: answer, offset: offset, deadline: deadline(level: level))
    }
}

struct CenterArrowView: View {
    typealias Direction = CenterArrowLogic.Direction

    let session: GameSession
    @State private var rng = SystemRandomNumberGenerator()
    @State private var trial: CenterArrowLogic.Trial?
    @State private var shown = 0
    @State private var serial = 0
    @State private var fourWay = false

    var body: some View {
        VStack(spacing: 8) {
            GeometryReader { geo in
                // The card flies off on a swipe and snaps back when the next cluster is shown.
                SwipeSurface(directions: fourWay ? Set(SwipeDirection.allCases) : [.left, .right],
                             tint: Area.attention.color, id: shown) { s in
                    answer(Self.direction(s))
                } card: {
                    cluster(in: geo.size)
                }
                .accessibilityIdentifier("swipe.surface")
            }
            Text("Swipe where the centre arrow points")
                .font(Theme.body(14))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(Area.attention.color.opacity(0.12), in: Capsule())
        }
        .padding(16)
        .task(id: serial) { await step() }
    }

    @ViewBuilder private func cluster(in size: CGSize) -> some View {
        if let trial {
            let span = CGFloat(2 * trial.extent + 1)
            // Moving clusters keep the old cell size so they still have room to roam sideways.
            let cell = min(trial.offset == .zero ? 80 : 56, size.width / span, size.height / span)
            let side = span * cell
            let tint = Area.attention.color
            // The card hugs the arrows: a strip for a row, a square for a cross or a diamond.
            let cardWidth = CGFloat(2 * (trial.arrows.map { abs($0.x) }.max() ?? 0) + 1) * cell
            let cardHeight = CGFloat(2 * (trial.arrows.map { abs($0.y) }.max() ?? 0) + 1) * cell
            ZStack {
                Theme.shape.fill(Theme.card)
                    .overlay(Theme.shape.strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
                    .shadow(color: .black.opacity(0.08), radius: 10, y: 4)
                    .frame(width: cardWidth, height: cardHeight)
                ZStack {
                    ForEach(trial.arrows.indices, id: \.self) { i in
                        let a = trial.arrows[i]
                        Image(systemName: "arrow.up")
                            .font(.system(size: cell * 0.7, weight: .heavy))
                            .foregroundStyle(Theme.gradient(tint))
                            .rotationEffect(.degrees(a.direction.degrees))
                            .position(x: side / 2 + CGFloat(a.x) * cell, y: side / 2 + CGFloat(a.y) * cell)
                    }
                }
                .frame(width: side, height: side)
                // One shadow for the whole cluster, not one per arrow.
                .compositingGroup()
                .shadow(color: tint.deep.opacity(0.3), radius: 1.5, y: 1.5)
            }
            .frame(width: side, height: side)
            .offset(x: trial.offset.x * max(0, size.width - side) / 2,
                    y: trial.offset.y * max(0, size.height - side) / 2)
            .id(shown)
            .transition(.scale(scale: 0.9).combined(with: .opacity))
        }
    }

    private static func direction(_ s: SwipeDirection) -> Direction {
        switch s {
        case .up: .up
        case .right: .right
        case .down: .down
        case .left: .left
        }
    }

    private func answer(_ d: Direction) {
        guard let trial else { return }
        if d == trial.answer { session.correct() } else { session.wrong() }
        clear()
    }

    private func clear() {
        withAnimation(Theme.motion(.snappy(duration: 0.1))) { trial = nil }
        serial += 1
    }

    private func step() async {
        if let trial {
            let s = serial
            // An answer that landed during the sleep bumped serial: no timeout then.
            guard await session.sleep(trial.deadline), serial == s else { return }
            session.wrong()
            clear()
            return
        }
        guard await session.sleep(0.15) else { return }
        let level = session.level
        let t = CenterArrowLogic.make(level: level, using: &rng)
        fourWay = CenterArrowLogic.directions(level: level).count == 4
        withAnimation(Theme.motion(.snappy(duration: 0.12))) {
            trial = t
            shown += 1
        }
        serial += 1
    }
}
