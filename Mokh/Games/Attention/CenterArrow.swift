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
        makeView: { AnyView(CenterArrowView(session: $0)) },
        art: GameArt(tint: Color(rgb: 0x007791), ink: .dual(0x05505F, 0x9FD9FF),
                     backdrop: { CoastBackdrop() }, icon: { CoastIcon() })
    )
}

// MARK: - World: a quiet coast

/// The sea seen from between two dunes, with marram grass and a slatted sand fence.
/// The sun sits in the middle and the grass fans out evenly, so nothing in the scene points left or right.
private struct CoastBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        LinearGradient(colors: [tone(0xEEF8F9, 0x0C191F), tone(0xD3ECF2, 0x16303A)], startPoint: .top, endPoint: .bottom)
            .overlay { Canvas { ctx, size in draw(ctx, size) } }
    }

    private func tone(_ light: UInt32, _ dark: UInt32) -> Color { Color(rgb: scheme == .dark ? dark : light) }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height, u = min(w, h)
        let horizon: CGFloat = h - 0.5 * u
        let mist = tone(0xE4F4F6, 0x1B3943), foam = tone(0xF2FBFD, 0x3B6B7B)

        // Low banks of haze, then the sun half under the horizon.
        for (x, y, len) in [(0.02 * w, 0.17, 0.4), (0.98 * w, 0.21, 0.44), (0.1 * w, 0.1, 0.34), (0.9 * w, 0.12, 0.3)] as [(CGFloat, CGFloat, CGFloat)] {
            let bank = CGRect(x: x - len * u / 2, y: horizon - y * u, width: len * u, height: 0.035 * u)
            ctx.fill(Path(roundedRect: bank, cornerRadius: 0.0175 * u), with: .color(mist))
        }
        let sun = CGRect(x: w / 2 - 0.13 * u, y: horizon - 0.13 * u, width: 0.26 * u, height: 0.26 * u)
        ctx.fill(Path(ellipseIn: sun), with: .color(tone(0xFBF0D2, 0x335658)))

        // Sea, with the sun's glitter in uneven bars (no taper, so it never reads as an arrowhead).
        ctx.fill(Path(CGRect(x: 0, y: horizon, width: w, height: h - horizon)),
                 with: .linearGradient(Gradient(colors: [tone(0xA3D2E1, 0x1D4755), tone(0xC1E3ED, 0x245767)]),
                                       startPoint: CGPoint(x: 0, y: horizon), endPoint: CGPoint(x: 0, y: h - 0.16 * u)))
        for (row, width) in [CGFloat(0.2), 0.12, 0.23, 0.14, 0.2].enumerated() {
            let y: CGFloat = horizon + (0.03 + 0.034 * CGFloat(row)) * u
            let glint = CGRect(x: w / 2 - width * u / 2, y: y, width: width * u, height: 0.009 * u)
            ctx.fill(Path(roundedRect: glint, cornerRadius: 0.0045 * u), with: .color(tone(0xD8F0F1, 0x366874)))
        }

        // Two lines of surf and the wet beach.
        func ripple(_ y: CGFloat, _ height: CGFloat, _ length: CGFloat) -> Path {
            var line = Path()
            line.addLines(stride(from: CGFloat(0), through: w + 4, by: 4).map { x in
                CGPoint(x: x, y: y + height * u * cos((x - w / 2) / (length * u) * 2 * .pi))
            })
            return line
        }
        ctx.stroke(ripple(h - 0.235 * u, 0.006, 0.31), with: .color(foam), lineWidth: 0.008 * u)
        let surf = ripple(h - 0.175 * u, 0.012, 0.52)
        var beach = surf
        beach.addLine(to: CGPoint(x: w + 4, y: h))
        beach.addLine(to: CGPoint(x: 0, y: h))
        ctx.fill(beach, with: .color(tone(0xEFE6CF, 0x2A3A39)))
        ctx.stroke(surf, with: .color(foam), lineWidth: 0.016 * u)

        // A dune in each corner: `side` is 1 on the left and -1 on the right.
        func dune(_ side: CGFloat, _ height: CGFloat, _ reach: CGFloat, _ color: Color) {
            let edge: CGFloat = side > 0 ? 0 : w
            var hill = Path()
            hill.move(to: CGPoint(x: edge, y: h))
            hill.addLine(to: CGPoint(x: edge, y: h - height * u))
            hill.addCurve(to: CGPoint(x: edge + side * reach * u, y: h),
                          control1: CGPoint(x: edge + side * 0.42 * reach * u, y: h - 1.12 * height * u),
                          control2: CGPoint(x: edge + side * 0.55 * reach * u, y: h - 0.08 * height * u))
            ctx.fill(hill, with: .color(color))
        }
        func tuft(_ x: CGFloat, _ y: CGFloat, _ tall: CGFloat, _ color: Color) {
            var blades = Path()
            for (i, part) in [CGFloat(0.55), 0.8, 0.68, 0.96, 1, 0.9, 0.74, 0.82, 0.55].enumerated() {
                let lean: CGFloat = CGFloat(i - 4) * tall * u
                blades.move(to: CGPoint(x: x + 0.025 * lean, y: h - y * u))
                blades.addQuadCurve(to: CGPoint(x: x + 0.13 * lean, y: h - (y + tall * part) * u),
                                    control: CGPoint(x: x + 0.035 * lean, y: h - (y + 0.6 * tall * part) * u))
            }
            ctx.stroke(blades, with: .color(color), style: StrokeStyle(lineWidth: 0.045 * tall * u, lineCap: .round))
        }
        let far = tone(0xE3D3AE, 0x3A4436), near = tone(0xD6C295, 0x465040)
        let pale = tone(0x8ABEB7, 0x417279), grass = tone(0x5E9FA2, 0x51898F)
        tuft(0.2 * u, 0.235, 0.13, pale)
        dune(1, 0.25, 0.46, far)
        dune(-1, 0.27, 0.5, far)

        // Sand fence on the right dune: upright slats, no slant.
        var fence = Path()
        for i in 0..<7 {
            let x: CGFloat = w - (0.05 + 0.04 * CGFloat(i)) * u, foot: CGFloat = [0.25, 0.26, 0.26, 0.24, 0.21, 0.17, 0.13][i]
            fence.addRect(CGRect(x: x - 0.006 * u, y: h - (foot + 0.09) * u, width: 0.012 * u, height: 0.11 * u))
        }
        ctx.fill(fence, with: .color(tone(0xB59F78, 0x66705A)))
        tuft(0.07 * u, 0.13, 0.2, pale)
        tuft(0.17 * u, 0.09, 0.18, grass)
        tuft(w - 0.09 * u, 0.09, 0.18, grass)
        tuft(w - 0.23 * u, 0.03, 0.13, grass)
        dune(1, 0.15, 0.42, near)
        dune(-1, 0.13, 0.38, near)
    }
}

/// A row of three arrows over sea and sand: the middle one stands out and disagrees with its neighbours.
private struct CoastIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s: CGFloat = min(size.width, size.height)
            let tile = Path(roundedRect: CGRect(x: 0, y: 0, width: s, height: s), cornerRadius: 0.24 * s, style: .continuous)
            ctx.fill(tile, with: .linearGradient(Gradient(colors: [Color(rgb: 0x189FBD), Color(rgb: 0x065568)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: 0, y: s)))
            var scene = ctx
            scene.clip(to: tile)
            for (y, color) in [(0.74, 0xD7F2F8), (0.79, 0xE9D3A0)] as [(CGFloat, UInt32)] {
                var band = Path()
                band.move(to: CGPoint(x: 0, y: (y + 0.05) * s))
                band.addQuadCurve(to: CGPoint(x: s, y: (y + 0.05) * s), control: CGPoint(x: 0.5 * s, y: (y - 0.05) * s))
                band.addLine(to: CGPoint(x: s, y: s))
                band.addLine(to: CGPoint(x: 0, y: s))
                scene.fill(band, with: .color(Color(rgb: color)))
            }
            // `up` is 1 for an arrow pointing up and -1 for one pointing down.
            func arrow(_ x: CGFloat, _ y: CGFloat, _ tall: CGFloat, up: CGFloat) -> Path {
                var p = Path()
                p.addLines([(0, -0.5), (0.36, -0.08), (0.14, -0.08), (0.14, 0.5), (-0.14, 0.5), (-0.14, -0.08), (-0.36, -0.08)].map { (px: CGFloat, py: CGFloat) in
                    CGPoint(x: (x + px * tall) * s, y: (y + up * py * tall) * s)
                })
                p.closeSubpath()
                return p
            }
            let round = StrokeStyle(lineWidth: 0.04 * s, lineJoin: .round)
            for (x, y, tall, up, color) in [(0.18, 0.42, 0.32, -1, 0x7DCBE3), (0.82, 0.42, 0.32, -1, 0x7DCBE3), (0.5, 0.41, 0.54, 1, 0xFFF6DF)] as [(CGFloat, CGFloat, CGFloat, CGFloat, UInt32)] {
                let shape = arrow(x, y, tall, up: up)
                ctx.fill(shape, with: .color(Color(rgb: color)))
                ctx.stroke(shape, with: .color(Color(rgb: color)), style: round)
            }
        }
    }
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
                             tint: GameInfo.centerArrow.ink, id: shown) { s in
                    answer(Self.direction(s))
                } card: {
                    cluster(in: geo.size)
                }
                .accessibilityIdentifier("swipe.surface")
            }
            Text("Swipe where the centre arrow points")
                .font(Theme.body(14))
                .foregroundStyle(GameInfo.centerArrow.ink)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(Theme.card, in: Capsule())
                .overlay(Capsule().strokeBorder(GameInfo.centerArrow.tint.opacity(0.35), lineWidth: 1))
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
            // The card hugs the arrows: a strip for a row, a square for a cross or a diamond.
            let cardWidth = CGFloat(2 * (trial.arrows.map { abs($0.x) }.max() ?? 0) + 1) * cell
            let cardHeight = CGFloat(2 * (trial.arrows.map { abs($0.y) }.max() ?? 0) + 1) * cell
            ZStack {
                // A plain panel with a rope edge just outside it: even twists, so it has no direction.
                Theme.shape.fill(Theme.card)
                    .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
                    .overlay(Theme.shape.stroke(Color.dual(0xCDB88A, 0x6E7259), lineWidth: 6))
                    .overlay(Theme.shape.stroke(Color.dual(0xAD9563, 0x4C503D), style: StrokeStyle(lineWidth: 6, dash: [1.5, 5])))
                    .frame(width: cardWidth, height: cardHeight)
                ZStack {
                    ForEach(trial.arrows.indices, id: \.self) { i in
                        let a = trial.arrows[i]
                        Image(systemName: "arrow.up")
                            .font(.system(size: cell * 0.7, weight: .heavy))
                            .foregroundStyle(GameInfo.centerArrow.ink)
                            .rotationEffect(.degrees(a.direction.degrees))
                            .position(x: side / 2 + CGFloat(a.x) * cell, y: side / 2 + CGFloat(a.y) * cell)
                    }
                }
                .frame(width: side, height: side)
                // One shadow for the whole cluster, not one per arrow.
                .compositingGroup()
                .shadow(color: GameInfo.centerArrow.tint.opacity(0.3), radius: 1.5, y: 1.5)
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
