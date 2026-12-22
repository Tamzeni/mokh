import SwiftUI

// Shape Shift - flexibility. Paradigm: hidden-rule card sorting with silent rule changes.

extension GameInfo {
    static let shapeShift = GameInfo(
        id: "shapeShift",
        name: String(localized: "Rule Hunt"),
        area: .flexibility,
        tagline: String(localized: "Crack the hidden rule. Then crack it again."),
        symbol: "square.stack.3d.up.fill",
        howTo: [
            HowToStep(symbol: "square.stack.3d.up.fill", title: String(localized: "Sort the card"),
                      text: String(localized: "Drag the card onto its pile, or tap the pile. It matches one pile by shape, one by colour and one by count.")),
            HowToStep(symbol: "questionmark.circle.fill", title: String(localized: "Crack the rule"),
                      text: String(localized: "Nobody tells you the rule. Read the Right and Wrong after each sort.")),
            HowToStep(symbol: "arrow.triangle.2.circlepath", title: String(localized: "It changes"),
                      text: String(localized: "After a run of right sorts, the rule switches without warning. The first miss after a switch is free.")),
        ],
        // ~42 sorts at ~1.4 s, ~7 rule changes (7 free misses) and ~4 real misses -> ~31 scored, level peaks near 7:
        // average level ~4 -> 31 x 10 x 4 = 1240
        refScore: 1300,
        makeView: { AnyView(ShapeShiftView(session: $0)) },
        art: GameArt(tint: Color(rgb: 0xB0508F), ink: .dual(0x7D2A62, 0xF6B3DC),
                     backdrop: { KiteFestivalBackdrop() }, icon: { KiteFestivalIcon() })
    )
}

// MARK: - World: a kite festival

/// Two kites drawn in local units (half the wingspan is 1, nose up). Swept wings and an arched sail on purpose:
/// neither outline is one of the five shapes on the cards, and both are cut from the same two tones of cloth.
private enum FestivalKite {
    static func swept(_ ctx: GraphicsContext, _ place: CGAffineTransform, cloth: Color, panel: Color, line: Color, width: CGFloat) {
        // Two ribbons trailing from the back edge of the sail.
        for (side, color) in [(CGFloat(-1), cloth), (1, panel)] {
            var ribbon = Path()
            ribbon.move(to: CGPoint(x: 0.22 * side, y: 0.2))
            ribbon.addCurve(to: CGPoint(x: 0.25 * side, y: 1.1), control1: CGPoint(x: 0.22 * side + 0.3, y: 0.5),
                            control2: CGPoint(x: 0.25 * side - 0.3, y: 0.8))
            ribbon.addQuadCurve(to: CGPoint(x: 0.3 * side + 0.1, y: 1.65), control: CGPoint(x: 0.25 * side + 0.25, y: 1.35))
            ctx.stroke(ribbon.applying(place), with: .color(color), style: StrokeStyle(lineWidth: 2.6 * width, lineCap: .round))
        }
        // The sail, then a broad stripe that follows its front edge, then the spine (no cross stick: it would read as a cross).
        func chevron(_ nose: CGFloat, _ span: CGFloat, _ back: CGFloat) -> Path {
            var p = Path()
            let tip: CGFloat = 0.42 - 0.2 * (1 - span)
            p.move(to: CGPoint(x: 0, y: nose))
            p.addQuadCurve(to: CGPoint(x: span, y: tip), control: CGPoint(x: 0.2 * span, y: nose + 0.72))
            p.addQuadCurve(to: CGPoint(x: 0, y: back), control: CGPoint(x: 0.42 * span, y: back - 0.18))
            p.addQuadCurve(to: CGPoint(x: -span, y: tip), control: CGPoint(x: -0.42 * span, y: back - 0.18))
            p.addQuadCurve(to: CGPoint(x: 0, y: nose), control: CGPoint(x: -0.2 * span, y: nose + 0.72))
            return p
        }
        let sail = chevron(-0.75, 1, 0.42).applying(place)
        ctx.fill(sail, with: .color(cloth))
        var inside = ctx
        inside.clip(to: sail)
        inside.fill(chevron(-0.3, 0.72, 0.42).applying(place), with: .color(panel))
        var spine = Path()
        spine.addLines([CGPoint(x: 0, y: -0.75), CGPoint(x: 0, y: 0.42)])
        ctx.stroke(spine.applying(place), with: .color(line), lineWidth: 0.8 * width)
    }

    static func arched(_ ctx: GraphicsContext, _ place: CGAffineTransform, cloth: Color, panel: Color, line: Color, width: CGFloat) {
        var lines = Path()
        for x in [CGFloat(-0.84), -0.35, 0.35, 0.84] {
            lines.addLines([CGPoint(x: x, y: 0.4 - 0.45 * (1 - x * x)), CGPoint(x: 0, y: 1.3)])
        }
        ctx.stroke(lines.applying(place), with: .color(line), lineWidth: width)
        // Seven cells side by side along the arch, in alternating cloth.
        func edge(_ t: CGFloat, _ spread: CGFloat, _ foot: CGFloat, _ rise: CGFloat) -> CGPoint {
            CGPoint(x: spread * t, y: foot - rise * (1 - t * t))
        }
        for i in 0..<7 {
            let a: CGFloat = -1 + 2 * CGFloat(i) / 7, b: CGFloat = a + 2 / 7
            var cell = Path()
            cell.addLines([edge(a, 1, 0.15, 0.8), edge((a + b) / 2, 1, 0.12, 0.8), edge(b, 1, 0.15, 0.8),
                           edge(b, 0.86, 0.42, 0.55), edge(a, 0.86, 0.42, 0.55)])
            cell.closeSubpath()
            ctx.fill(cell.applying(place), with: .color(i % 2 == 0 ? cloth : panel))
        }
    }
}

/// A breezy field: a kite on a long string in each side margin, cloth streamers on two poles, rolling hills below.
/// Everything is one rose family, so no kite repeats a card colour. The middle stays open sky.
private struct KiteFestivalBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        LinearGradient(colors: [tone(0xFBF1F6, 0x1A1017), tone(0xF5DFEB, 0x2D1A27)], startPoint: .top, endPoint: .bottom)
            .overlay { Canvas { ctx, size in draw(ctx, size) } }
    }

    private func tone(_ light: UInt32, _ dark: UInt32) -> Color { Color(rgb: scheme == .dark ? dark : light) }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height, u = min(w, h)
        let cloth = tone(0xD79ABF, 0x7F4A6B), panel = tone(0xEBC6DB, 0x553147), line = tone(0xB98AA6, 0x76566A)
        let hills = [tone(0xEFD0E0, 0x3A2433), tone(0xE5BFD3, 0x472C3E), tone(0xDCB1C8, 0x54354A)]

        /// A hill from edge to edge: heights above the bottom at the left, in the middle and at the right.
        func hill(_ left: CGFloat, _ middle: CGFloat, _ right: CGFloat, _ color: Color) {
            var p = Path()
            p.move(to: CGPoint(x: 0, y: h - left * u))
            p.addCurve(to: CGPoint(x: w, y: h - right * u), control1: CGPoint(x: 0.35 * w, y: h - middle * u),
                       control2: CGPoint(x: 0.65 * w, y: h - middle * u))
            p.addLine(to: CGPoint(x: w, y: h))
            p.addLine(to: CGPoint(x: 0, y: h))
            ctx.fill(p, with: .color(color))
        }
        hill(0.36, 0.3, 0.5, hills[0])
        hill(0.42, 0.2, 0.24, hills[1])

        // Strings first, so the kites and the front hill cover their ends.
        let inset: CGFloat = 0.13 * u + 0.2 * max(0, w - h)
        let left = CGPoint(x: inset, y: 0.02 * u + 0.3 * h), right = CGPoint(x: w - inset, y: 0.42 * h)
        var strings = Path()
        strings.move(to: left)
        strings.addQuadCurve(to: CGPoint(x: 0.36 * w, y: h - 0.08 * u), control: CGPoint(x: left.x + 0.02 * u, y: h - 0.34 * u))
        strings.move(to: CGPoint(x: right.x + 0.02 * u, y: right.y + 0.12 * u))
        strings.addQuadCurve(to: CGPoint(x: 0.68 * w, y: h - 0.08 * u), control: CGPoint(x: right.x + 0.01 * u, y: h - 0.26 * u))
        ctx.stroke(strings, with: .color(line), lineWidth: 0.004 * u)
        let sweptPlace = CGAffineTransform(translationX: left.x, y: left.y).rotated(by: 0.3).scaledBy(x: 0.1 * u, y: 0.1 * u)
        FestivalKite.swept(ctx, sweptPlace, cloth: cloth, panel: panel, line: line, width: 0.005 * u)
        let archedPlace = CGAffineTransform(translationX: right.x, y: right.y).rotated(by: -0.16).scaledBy(x: 0.1 * u, y: 0.1 * u)
        FestivalKite.arched(ctx, archedPlace, cloth: cloth, panel: panel, line: line, width: 0.003 * u)

        // A pole near each edge with a cord of notched streamers running off the side of the screen.
        for (edge, dir, top) in [(CGFloat(0), CGFloat(1), CGFloat(0.62)), (w, -1, 0.57)] {
            let pole: CGFloat = edge + dir * 0.2 * u, y: CGFloat = h - top * u
            ctx.fill(Path(CGRect(x: pole - 0.006 * u, y: y - 0.02 * u, width: 0.012 * u, height: top * u)), with: .color(line))
            var cord = Path()
            cord.move(to: CGPoint(x: pole, y: y))
            cord.addQuadCurve(to: CGPoint(x: edge, y: y), control: CGPoint(x: (pole + edge) / 2, y: y + 0.06 * u))
            ctx.stroke(cord, with: .color(line), lineWidth: 0.004 * u)
            for i in 0..<3 {
                let t: CGFloat = 0.2 + 0.3 * CGFloat(i)
                let flag = CGRect(x: pole - dir * 0.2 * u * t - 0.02 * u, y: y + 0.12 * u * t * (1 - t), width: 0.04 * u, height: 0.075 * u)
                ctx.fill(Pennon(corner: 0, notch: 0.02 * u).path(in: flag), with: .color(i % 2 == 0 ? cloth : panel))
            }
        }
        hill(0.14, 0.2, 0.1, hills[2])
    }
}

/// One swept kite over a hill, its string running down out of sight, on a rose violet tile.
private struct KiteFestivalIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s: CGFloat = min(size.width, size.height)
            let tile = Path(roundedRect: CGRect(x: 0, y: 0, width: s, height: s), cornerRadius: 0.24 * s, style: .continuous)
            ctx.fill(tile, with: .linearGradient(Gradient(colors: [Color(rgb: 0xCB6BAA), Color(rgb: 0x8A3570)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: s, y: s)))
            var string = Path()
            string.move(to: CGPoint(x: 0.56 * s, y: 0.4 * s))
            string.addQuadCurve(to: CGPoint(x: 0.84 * s, y: 0.9 * s), control: CGPoint(x: 0.78 * s, y: 0.62 * s))
            ctx.stroke(string, with: .color(Color(rgb: 0xF6D3E6)), lineWidth: 0.022 * s)
            var ground = ctx
            ground.clip(to: tile)
            ground.fill(Path(ellipseIn: CGRect(x: 0.2 * s, y: 0.78 * s, width: 1.2 * s, height: 0.6 * s)), with: .color(Color(rgb: 0x5E1F4A)))
            let place = CGAffineTransform(translationX: 0.54 * s, y: 0.4 * s).rotated(by: 0.42).scaledBy(x: 0.36 * s, y: 0.36 * s)
            FestivalKite.swept(ctx, place, cloth: .white, panel: Color(rgb: 0xF3B9D9), line: Color(rgb: 0x5E1F4A), width: 0.022 * s)
        }
    }
}

/// A cloth flag: rounded at the top where it hangs, with a shallow notch cut in the bottom edge.
private struct Pennon: Shape {
    let corner: CGFloat
    let notch: CGFloat

    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        p.addArc(tangent1End: CGPoint(x: r.minX, y: r.minY), tangent2End: CGPoint(x: r.maxX, y: r.minY), radius: corner)
        p.addArc(tangent1End: CGPoint(x: r.maxX, y: r.minY), tangent2End: CGPoint(x: r.maxX, y: r.maxY), radius: corner)
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.midX, y: r.maxY - notch))
        p.closeSubpath()
        return p
    }
}

struct ShapeShiftLogic {
    enum Rule: CaseIterable, Equatable { case shape, color, count }

    struct Card: Equatable {
        var shape: Int
        var color: Int
        var count: Int

        func value(_ rule: Rule) -> Int {
            switch rule {
            case .shape: shape
            case .color: color
            case .count: count
            }
        }
    }

    struct Result: Equatable {
        let isRight: Bool
        /// False for the very first sort and for a miss right after a silent rule change.
        let scored: Bool
    }

    /// Uses the first few entries of `Theme.shapes` (clearly different silhouettes).
    static let shapeNames = [String(localized: "circle"), String(localized: "square"), String(localized: "triangle"),
                             String(localized: "diamond"), String(localized: "star")]

    static func pileCount(level: Int) -> Int { level < 8 ? 3 : 4 }

    static func runRange(level: Int) -> ClosedRange<Int> {
        switch level {
        case ..<6: 4...7
        case ..<12: 4...6
        case ..<16: 3...5
        default: 3...4
        }
    }

    private(set) var piles: [Card] = []
    private(set) var card = Card(shape: 0, color: 0, count: 1)
    private(set) var rule: Rule
    private(set) var run = 0
    private(set) var runTarget: Int
    private var sorts = 0
    private var justChanged = false

    init<R: RandomNumberGenerator>(level: Int, using rng: inout R) {
        rule = Rule.allCases.randomElement(using: &rng)!
        runTarget = Int.random(in: Self.runRange(level: level), using: &rng)
        deal(level: level, using: &rng)
    }

    var answer: Int { pileIndex(matching: rule) }

    func pileIndex(matching rule: Rule) -> Int {
        piles.firstIndex { $0.value(rule) == card.value(rule) }!
    }

    mutating func deal<R: RandomNumberGenerator>(level: Int, using rng: inout R) {
        let n = Self.pileCount(level: level)
        if piles.count != n {
            let shapes = Array(0..<Self.shapeNames.count).shuffled(using: &rng)
            let colors = Array(0..<Theme.palette.count).shuffled(using: &rng)
            let counts = Array(1...n).shuffled(using: &rng)
            piles = (0..<n).map { Card(shape: shapes[$0], color: colors[$0], count: counts[$0]) }
        }
        // Each dimension points at a different pile, so every pile choice has one meaning.
        let who = Array(piles.indices).shuffled(using: &rng)
        card = Card(shape: piles[who[0]].shape, color: piles[who[1]].color, count: piles[who[2]].count)
    }

    mutating func sort<R: RandomNumberGenerator>(pile: Int, level: Int, using rng: inout R) -> Result {
        let isRight = pile == answer
        let neutral = sorts == 0 || (justChanged && !isRight)
        sorts += 1
        justChanged = false
        if isRight {
            run += 1
            if run >= runTarget {
                rule = Rule.allCases.filter { $0 != rule }.randomElement(using: &rng)!
                run = 0
                runTarget = Int.random(in: Self.runRange(level: level), using: &rng)
                justChanged = true
            }
        } else {
            run = 0
        }
        deal(level: level, using: &rng)
        return Result(isRight: isRight, scored: !neutral)
    }
}

struct ShapeShiftView: View {
    let session: GameSession
    @State private var rng = SystemRandomNumberGenerator()
    @State private var logic: ShapeShiftLogic?
    @State private var cardID = 0
    @State private var last: ShapeShiftLogic.Result?
    @State private var lastID = 0
    @State private var drag: CGSize = .zero
    @State private var hover: Int?
    @State private var pileFrames: [Int: CGRect] = [:]

    private static let space = "shapeShift"

    var body: some View {
        VStack(spacing: 16) {
            Text("Drag the card to its pile.")
                .font(Theme.body(15))
                .foregroundStyle(GameInfo.shapeShift.ink)
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
                .background(Theme.card, in: Capsule())
            Spacer(minLength: 0)
            if let logic {
                let shape = Pennon(corner: 22, notch: 16)
                ShapeShiftFace(card: logic.card, size: 48)
                    .frame(width: 200, height: 230)
                    .background(Theme.card, in: shape)
                    .overlay(shape.stroke(Color.primary.opacity(0.08), lineWidth: 1))
                    .shadow(color: .black.opacity(0.14), radius: 12, y: 6)
                    .contentShape(Rectangle())
                    .scaleEffect(hover == nil ? 1 : 0.85)
                    .offset(drag)
                    .gesture(cardDrag)
                    .id(cardID)
                    .transition(.asymmetric(insertion: .scale(scale: 0.9).combined(with: .opacity),
                                            removal: .scale(scale: 0.5).combined(with: .opacity)))
                    .zIndex(1)
                    .accessibilityIdentifier("shapeShift.card")
            }
            feedback.frame(height: 30)
            Spacer(minLength: 0)
            if let logic {
                HStack(spacing: 10) {
                    ForEach(Array(logic.piles.enumerated()), id: \.offset) { i, pile in
                        let lit = hover == i
                        Button { sort(i) } label: {
                            ShapeShiftFace(card: pile, size: 24)
                        }
                        .buttonStyle(ShapeShiftPileStyle(lit: lit))
                        .accessibilityIdentifier("pile.\(i)")
                        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: { pileFrames[i] = $0 }
                    }
                }
                // The piles are flags on one cord that runs off both sides of the screen.
                .background(alignment: .top) {
                    Rectangle().fill(GameInfo.shapeShift.ink.opacity(0.5)).frame(height: 3).padding(.horizontal, -16).offset(y: 14)
                }
            }
        }
        .padding(16)
        .coordinateSpace(.named(Self.space))
        .task {
            if logic == nil { logic = ShapeShiftLogic(level: session.level, using: &rng) }
        }
    }

    /// Free drag: the card follows the finger, the pile under the finger lights up,
    /// letting go over a pile sorts to it and anywhere else springs the card back.
    private var cardDrag: some Gesture {
        DragGesture(coordinateSpace: .named(Self.space))
            .onChanged { v in
                drag = v.translation
                hover = pile(at: v.location)
            }
            .onEnded { v in
                if let target = pile(at: v.location) {
                    var t = Transaction()
                    t.disablesAnimations = true
                    withTransaction(t) {
                        drag = .zero
                        hover = nil
                    }
                    sort(target)
                } else {
                    hover = nil
                    withAnimation(Theme.motion(.spring(duration: 0.3, bounce: 0.35))) { drag = .zero }
                }
            }
    }

    private func pile(at p: CGPoint) -> Int? {
        logic?.piles.indices.first { pileFrames[$0]?.contains(p) == true }
    }

    @ViewBuilder private var feedback: some View {
        if let last {
            let c = last.isRight ? Color.dual(0x0F7A45, 0x63DFA0) : Color.dual(0xC02B2B, 0xFF9C96)
            let a: CGFloat = last.isRight || Theme.reduceMotion ? 0 : 7
            Label(last.isRight ? "Right" : "Wrong", systemImage: last.isRight ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(Theme.title(20))
                .foregroundStyle(c)
                .padding(.horizontal, 14)
                .padding(.vertical, 2)
                .background { Capsule(style: .circular).fill(Theme.card).stroke(c, lineWidth: 1.5) }
                // Plays once as each new result appears: a Wrong shakes, a Right just pops in.
                .keyframeAnimator(initialValue: CGFloat(0), repeating: false) { content, x in
                    content.offset(x: x)
                } keyframes: { _ in
                    KeyframeTrack {
                        LinearKeyframe(a, duration: 0.04)
                        LinearKeyframe(-a, duration: 0.06)
                        LinearKeyframe(a / 2, duration: 0.05)
                        LinearKeyframe(0, duration: 0.04)
                    }
                }
                .id(lastID)
                .transition(.scale(scale: 0.8).combined(with: .opacity))
                .accessibilityIdentifier("shapeShift.feedback")
        }
    }

    private func sort(_ pile: Int) {
        guard var l = logic else { return }
        let r = l.sort(pile: pile, level: session.level, using: &rng)
        if r.scored { if r.isRight { session.correct() } else { session.wrong() } }
        // Piles follow the level after scoring, so redeal if correct()/wrong() moved it across a pile-count step.
        if ShapeShiftLogic.pileCount(level: session.level) != l.piles.count { l.deal(level: session.level, using: &rng) }
        withAnimation(Theme.motion(.snappy(duration: 0.18))) {
            logic = l
            last = r
            lastID += 1
            cardID += 1
        }
    }
}

private struct ShapeShiftFace: View {
    let card: ShapeShiftLogic.Card
    let size: CGFloat

    var body: some View {
        let rows = card.count <= 2 ? [card.count] : card.count == 3 ? [1, 2] : [2, 2]
        VStack(spacing: size * 0.3) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, n in
                HStack(spacing: size * 0.3) {
                    ForEach(0..<n, id: \.self) { _ in
                        Image(systemName: Theme.shapes[card.shape]).font(.system(size: size)).colorMark(card.color, on: size * 1.1)
                    }
                }
            }
        }
        // Lit-to-deep steps of the same hue only, so the colour still reads at a glance.
        .foregroundStyle(Theme.gradient(Theme.palette[card.color]))
        // One shadow per face, not one per symbol.
        .compositingGroup()
        .shadow(color: .black.opacity(0.15), radius: 1.5, y: 1.5)
        .accessibilityElement()
        .accessibilityLabel("\(card.count) \(Theme.paletteNames[card.color].lowercased()) \(ShapeShiftLogic.shapeNames[card.shape])")
    }
}

/// A pile is a cloth flag on a darker lip that it sinks into when pressed, and glows while the card hovers over it.
/// Face plus lip keep the old 120 pt minimum height and the whole rectangle takes taps, notch included.
private struct ShapeShiftPileStyle: ButtonStyle {
    let lit: Bool

    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed
        let shape = Pennon(corner: 12, notch: 10)
        let tint = GameInfo.shapeShift.tint
        configuration.label
            .frame(maxWidth: .infinity, minHeight: 116)
            .background(Theme.card, in: shape)
            .overlay(shape.stroke(lit ? AnyShapeStyle(Theme.gradient(tint)) : AnyShapeStyle(Color.primary.opacity(0.1)),
                                  lineWidth: lit ? 3 : 1))
            .offset(y: down ? 4 : 0)
            .background(Color.dual(0xC493AF, 0x6B465C), in: shape.offset(y: 4))
            .padding(.bottom, 4)
            .shadow(color: lit ? tint.opacity(0.45) : .black.opacity(0.08), radius: lit ? 10 : 4, y: 3)
            .contentShape(Rectangle())
            .scaleEffect(lit ? 1.05 : 1)
            .animation(Theme.motion(.snappy(duration: 0.12)), value: lit)
            .animation(.snappy(duration: 0.1), value: down)
    }
}
