import SwiftUI

// Path Echo - memory. Paradigm: spatial span (repeat a sequence of locations in order).

extension GameInfo {
    static let pathEcho = GameInfo(
        id: "pathEcho",
        name: String(localized: "Light Trail"),
        area: .memory,
        tagline: String(localized: "Watch the trail, then trace it back."),
        symbol: "circle.grid.3x3.fill",
        howTo: [
            HowToStep(symbol: "eye.fill", title: String(localized: "Watch the trail"),
                      text: String(localized: "Dots light up one by one. Remember the order.")),
            HowToStep(symbol: "hand.draw.fill", title: String(localized: "Retrace it"),
                      text: String(localized: "Trace the trail in one stroke from the first dot, or tap the dots in order. One wrong dot ends the try.")),
            HowToStep(symbol: "speedometer", title: String(localized: "Longer and faster"),
                      text: String(localized: "Each level can add a step, and later levels play the trail faster.")),
        ],
        // ~12 trials of ~5 s, 3 per level L1-L4 at 5*L*len: 3*(15+30+60+80) = 555
        refScore: 550,
        makeView: { AnyView(PathEchoView(session: $0)) },
        art: GameArt(tint: Color(rgb: 0x484EC2), ink: .dual(0x2F348F, 0xB7BDFF),
                     backdrop: { LanternGardenBackdrop() }, icon: { LanternGardenIcon() })
    )
}

// MARK: - World: a garden path at lantern time

/// Clipped hedges close in from both sides on a winding path, with one dim lantern in each bottom corner.
/// The lanterns are small, square-shouldered and muted, so they cannot pass for a lit stone.
/// Everything is sized by the short side and pinned to an edge, so it fits a card header and an iPad alike.
private struct LanternGardenBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        LinearGradient(colors: [tone(0xF3F3FC, 0x111327), tone(0xE1E4F6, 0x1D2142)], startPoint: .top, endPoint: .bottom)
            .overlay { Canvas { ctx, size in draw(ctx, size) } }
    }

    private func tone(_ light: UInt32, _ dark: UInt32) -> Color { Color(rgb: scheme == .dark ? dark : light) }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height, u = min(w, h)
        let far = tone(0xD3D8EE, 0x232A4C), lawn = tone(0xC9D8DC, 0x1B2C3B), gravel = tone(0xE6E6F1, 0x2C3352)
        let slab = tone(0xCFD2E4, 0x3A4266), iron = tone(0x8E96BC, 0x474F78)

        // Far hedge with clipped domes, then the lawn in front of it.
        var row = Path(CGRect(x: 0, y: h - 0.3 * u, width: w, height: 0.12 * u))
        let domes: Int = Int((w / (0.16 * u)).rounded(.up))
        for i in 0...domes {
            let r: CGFloat = i % 3 == 1 ? 0.06 * u : 0.04 * u
            row.addEllipse(in: CGRect(x: CGFloat(i) * 0.16 * u - r, y: h - 0.3 * u - r, width: 2 * r, height: 2 * r))
        }
        ctx.fill(row, with: .color(far))
        ctx.fill(Path(CGRect(x: 0, y: h - 0.2 * u, width: w, height: 0.2 * u)), with: .color(lawn))

        // The path winds from the bottom edge to a gap in the hedge.
        let mid: CGFloat = w / 2
        var path = Path()
        path.move(to: CGPoint(x: mid - 0.2 * u, y: h))
        path.addCurve(to: CGPoint(x: mid + 0.035 * u, y: h - 0.2 * u),
                      control1: CGPoint(x: mid - 0.12 * u, y: h - 0.13 * u), control2: CGPoint(x: mid + 0.13 * u, y: h - 0.11 * u))
        path.addLine(to: CGPoint(x: mid + 0.065 * u, y: h - 0.2 * u))
        path.addCurve(to: CGPoint(x: mid + 0.14 * u, y: h),
                      control1: CGPoint(x: mid + 0.22 * u, y: h - 0.1 * u), control2: CGPoint(x: mid + 0.08 * u, y: h - 0.09 * u))
        path.closeSubpath()
        ctx.fill(path, with: .color(gravel))
        let slabs: [(x: CGFloat, y: CGFloat, r: CGFloat)] = [(-0.03, 0.025, 0.085), (0.035, 0.075, 0.055), (0.088, 0.115, 0.038),
                                                            (0.1, 0.148, 0.026), (0.075, 0.174, 0.018)]
        for s in slabs {
            let box = CGRect(x: mid + (s.x - s.r) * u, y: h - (s.y + 0.24 * s.r) * u, width: 2 * s.r * u, height: 0.48 * s.r * u)
            ctx.fill(Path(ellipseIn: box), with: .color(slab))
        }

        // Each side: a tall hedge running toward the gap, a clipped cone and a lantern. The right side is a little smaller.
        let sides: [CGAffineTransform] = [CGAffineTransform(a: u, b: 0, c: 0, d: -u, tx: 0, ty: h),
                                          CGAffineTransform(a: -0.88 * u, b: 0, c: 0, d: -0.84 * u, tx: w, ty: h)]
        for place in sides {
            var hedge = Path()
            hedge.addLines([CGPoint(x: 0, y: 0.6), CGPoint(x: 0.34, y: 0.31), CGPoint(x: 0.34, y: 0.19), CGPoint(x: 0, y: 0.1)])
            hedge.closeSubpath()
            var crown = Path()
            for i in 0...8 {
                let t: CGFloat = CGFloat(i) / 8, r: CGFloat = 0.036 - 0.018 * t
                crown.addEllipse(in: CGRect(x: 0.33 * t - r, y: 0.595 - 0.285 * t - r, width: 2 * r, height: 2 * r))
            }
            ctx.fill(crown.applying(place), with: .color(tone(0xBACBD6, 0x2A4054)))
            ctx.fill(hedge.applying(place), with: .color(tone(0xADC0CE, 0x243749)))

            var cone = Path()
            cone.move(to: CGPoint(x: -0.03, y: 0.09))
            cone.addQuadCurve(to: CGPoint(x: 0.045, y: 0.86), control: CGPoint(x: -0.04, y: 0.5))
            cone.addQuadCurve(to: CGPoint(x: 0.12, y: 0.09), control: CGPoint(x: 0.13, y: 0.5))
            cone.addQuadCurve(to: CGPoint(x: -0.03, y: 0.09), control: CGPoint(x: 0.045, y: 0.05))
            ctx.fill(cone.applying(place), with: .color(tone(0x9DB3C4, 0x15212F)))

            // Lantern: a post, a tapered glass box and a pitched cap.
            let lamp = CGPoint(x: 0.2, y: 0.185).applying(place)
            let pool = CGRect(x: lamp.x - 0.13 * u, y: lamp.y - 0.13 * u, width: 0.26 * u, height: 0.26 * u)
            let warm = tone(0xDFCBA2, 0x80623C)
            ctx.fill(Path(ellipseIn: pool), with: .radialGradient(Gradient(colors: [warm.opacity(0.35), warm.opacity(0)]),
                                                                center: lamp, startRadius: 0, endRadius: 0.13 * u))
            var frame = Path(CGRect(x: 0.193, y: 0.02, width: 0.014, height: 0.13))
            frame.addRect(CGRect(x: 0.172, y: 0.142, width: 0.056, height: 0.012))
            frame.addLines([CGPoint(x: 0.156, y: 0.222), CGPoint(x: 0.2, y: 0.26), CGPoint(x: 0.244, y: 0.222)])
            frame.closeSubpath()
            var glass = Path()
            glass.addLines([CGPoint(x: 0.178, y: 0.154), CGPoint(x: 0.168, y: 0.222), CGPoint(x: 0.232, y: 0.222), CGPoint(x: 0.222, y: 0.154)])
            glass.closeSubpath()
            ctx.fill(glass.applying(place), with: .color(warm))
            ctx.fill(frame.applying(place), with: .color(iron))
        }
    }
}

/// A lantern over three stepping stones that brighten as they climb, on a night-indigo tile.
private struct LanternGardenIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s: CGFloat = min(size.width, size.height)
            let scale = CGAffineTransform(scaleX: s, y: s)
            let tile = Path(roundedRect: CGRect(x: 0, y: 0, width: s, height: s), cornerRadius: 0.24 * s, style: .continuous)
            ctx.fill(tile, with: .linearGradient(Gradient(colors: [Color(rgb: 0x5A61D6), Color(rgb: 0x262A72)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: s, y: s)))
            ctx.fill(tile, with: .radialGradient(Gradient(colors: [Color(rgb: 0xFFD98A).opacity(0.55), Color(rgb: 0xFFD98A).opacity(0)]),
                                                 center: CGPoint(x: 0.44 * s, y: 0.4 * s), startRadius: 0, endRadius: 0.42 * s))
            let stones: [(box: CGRect, color: UInt32)] = [(CGRect(x: 0.08, y: 0.74, width: 0.36, height: 0.17), 0x8288D6),
                                                          (CGRect(x: 0.47, y: 0.7, width: 0.27, height: 0.13), 0xBDC0F2),
                                                          (CGRect(x: 0.72, y: 0.57, width: 0.2, height: 0.1), 0xFFF3CF)]
            for stone in stones {
                ctx.fill(Path(ellipseIn: stone.box.applying(scale)), with: .color(Color(rgb: stone.color)))
            }
            var glass = Path()
            glass.addLines([CGPoint(x: 0.25, y: 0.29), CGPoint(x: 0.63, y: 0.29), CGPoint(x: 0.565, y: 0.59), CGPoint(x: 0.315, y: 0.59)])
            glass.closeSubpath()
            ctx.fill(glass.applying(scale), with: .color(Color(rgb: 0xFFE9AE)))
            var frame = Path()
            frame.addLines([CGPoint(x: 0.17, y: 0.3), CGPoint(x: 0.44, y: 0.1), CGPoint(x: 0.71, y: 0.3)])
            frame.closeSubpath()
            frame.addRoundedRect(in: CGRect(x: 0.275, y: 0.58, width: 0.33, height: 0.07), cornerSize: CGSize(width: 0.02, height: 0.02))
            ctx.fill(frame.applying(scale), with: .color(Color(rgb: 0x171A4A)))
        }
    }
}

struct PathEchoLogic {
    struct Trial: Equatable {
        let level: Int
        let columns: Int
        let sequence: [Int]
        let onTime: Double
    }

    static let gap = 0.15

    static func columns(level: Int) -> Int { level < 7 ? 3 : 4 }
    static func length(level: Int) -> Int { min(3 + (level - 1) / 2, 11) }
    static func onTime(level: Int) -> Double { max(0.35, 0.62 - 0.014 * Double(level)) }

    /// Distinct dots, so the length never exceeds the grid (9 dots up to level 6, 16 after).
    static func trial<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Trial {
        let c = columns(level: level)
        let seq = Array((0..<c * c).shuffled(using: &rng).prefix(length(level: level)))
        return Trial(level: level, columns: c, sequence: seq, onTime: onTime(level: level))
    }

    static func points(_ t: Trial) -> Int { 5 * t.level * t.sequence.count }
}

struct PathEchoView: View {
    let session: GameSession
    enum Stage { case watch, recall, done }

    @State private var rng = SystemRandomNumberGenerator()
    @State private var trial: PathEchoLogic.Trial?
    @State private var stage = Stage.watch
    @State private var lit: Int?
    @State private var progress = 0
    @State private var miss: Int?
    @State private var round = 0
    @State private var rest = 0.0
    // Stroke state: finger position, the dot last entered, and the trial the stroke belongs to.
    @State private var finger: CGPoint?
    @State private var lastHit: Int?
    @State private var strokeRound: Int?

    var body: some View {
        VStack(spacing: 16) {
            Text(prompt)
                .font(Theme.body(16).weight(.semibold))
                .foregroundStyle(.primary)
                .padding(.horizontal, 14)
                .padding(.vertical, 5)
                .background(Theme.card, in: Capsule())
                .overlay(Capsule().strokeBorder(GameInfo.pathEcho.tint.opacity(0.4), lineWidth: 1))
                .opacity(prompt.isEmpty ? 0 : 1)
                .frame(height: 32)
            GeometryReader { geo in
                if let trial {
                    dots(trial, side: min(geo.size.width, geo.size.height))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .padding(16)
        .task(id: round) { await play() }
    }

    private var prompt: String {
        guard let trial else { return "" }
        switch stage {
        case .watch: return String(localized: "Watch the trail")
        case .recall: return String(localized: "Trace it: \(progress) of \(trial.sequence.count)")
        case .done: return miss == nil ? String(localized: "Perfect") : String(localized: "Not that one")
        }
    }

    private func dots(_ t: PathEchoLogic.Trial, side: CGFloat) -> some View {
        let cell = side / CGFloat(t.columns)
        let under = stage == .recall ? finger.flatMap { dot(at: $0, t, cell: cell) } : nil
        return ZStack(alignment: .topLeading) {
            // Under the stones, so a line that passes a stone never seems to include it.
            trace(t, cell: cell)
            VStack(spacing: 0) {
                ForEach(0..<t.columns, id: \.self) { r in
                    HStack(spacing: 0) {
                        ForEach(0..<t.columns, id: \.self) { c in
                            let i = r * t.columns + c
                            let shakes = i == miss && !Theme.reduceMotion
                            stone(i == under ? .lit : look(i, t), index: i, size: cell * 0.72)
                                .scaleEffect(i == under ? 0.92 : 1)
                                .animation(Theme.motion(.snappy(duration: 0.1)), value: under)
                                .keyframeAnimator(initialValue: 0.0, trigger: miss) { v, x in
                                    v.offset(x: shakes ? x : 0)
                                } keyframes: { _ in
                                    KeyframeTrack {
                                        LinearKeyframe(6, duration: 0.04)
                                        LinearKeyframe(-6, duration: 0.06)
                                        LinearKeyframe(3, duration: 0.04)
                                        LinearKeyframe(0, duration: 0.04)
                                    }
                                }
                                .frame(width: cell * 0.72, height: cell * 0.72)
                                .accessibilityElement()
                                .accessibilityLabel("Dot \(i + 1)")
                                .accessibilityAddTraits(.isButton)
                                .accessibilityIdentifier("tile.\(i)")
                                .accessibilityAction { tap(i) }
                                .frame(width: cell, height: cell)
                        }
                    }
                }
            }
        }
        .frame(width: side, height: side)
        .background { GardenBed().padding(-8) }
        .contentShape(Rectangle())
        .gesture(stroke(t, cell: cell))
    }

    /// The accepted dots joined by a line, plus a live segment to the finger.
    private func trace(_ t: PathEchoLogic.Trial, cell: CGFloat) -> some View {
        let path = Path { p in
            let points = t.sequence.prefix(progress).map { center($0, t, cell: cell) }
            guard let first = points.first else { return }
            p.move(to: first)
            for q in points.dropFirst() { p.addLine(to: q) }
            if stage == .recall, let finger { p.addLine(to: finger) }
        }
        // A wide faint stroke under the line stands in for a glow (no blur: it redraws as the finger moves).
        return ZStack {
            path.stroke(Self.glow.opacity(0.2),
                        style: StrokeStyle(lineWidth: cell * 0.24, lineCap: .round, lineJoin: .round))
            path.stroke(Self.glow,
                        style: StrokeStyle(lineWidth: cell * 0.1, lineCap: .round, lineJoin: .round))
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private enum Look { case idle, lit, traced, missed, bad }

    /// Lantern light: the lit stones and the traced line.
    private static let glow = Color(rgb: 0xFFE6A6)

    /// A stepping stone. Each state differs in brightness or shape, not only in hue: idle is plain slate,
    /// lit is bright all over with a halo, traced is dark with a bright rim, missed has a bright core, wrong has a cross.
    private func stone(_ look: Look, index: Int, size d: CGFloat) -> some View {
        let s = StoneShape(turn: index)
        let top: Color = switch look {
        case .lit: Color(rgb: 0xFFFBEE)
        case .traced: GameInfo.pathEcho.tint
        case .bad: Theme.bad
        case .idle, .missed: Color(rgb: 0x7783A8)
        }
        let edge: Color = look == .lit ? Self.glow : top.deep
        return s
            .fill(RadialGradient(colors: [top, edge], center: UnitPoint(x: 0.42, y: 0.36), startRadius: d * 0.1, endRadius: d * 0.6))
            .background(s.fill(Color(rgb: 0x0E1524)).offset(y: d * 0.045))
            .overlay {
                switch look {
                case .idle:
                    EmptyView()
                case .lit:
                    s.stroke(.white, lineWidth: d * 0.03)
                case .traced:
                    s.stroke(Self.glow, lineWidth: d * 0.07).padding(d * 0.035)
                case .missed:
                    Circle().fill(Self.glow).frame(width: d * 0.4, height: d * 0.4)
                case .bad:
                    Image(systemName: "xmark").font(.system(size: d * 0.42, weight: .heavy)).foregroundStyle(.white)
                }
            }
            // A soft halo from a radial gradient: a glow without a shadow or blur.
            .background {
                if look == .lit {
                    Circle()
                        .fill(RadialGradient(colors: [Self.glow.opacity(0.6), Self.glow.opacity(0)], center: .center,
                                             startRadius: d * 0.4, endRadius: d * 0.74))
                        .frame(width: d * 1.48, height: d * 1.48)
                }
            }
    }

    /// A worn, not quite round outline inside its frame. `turn` rotates it so neighbours differ a little.
    private struct StoneShape: Shape {
        let turn: Int
        func path(in rect: CGRect) -> Path {
            let phase: Double = Double(turn) * 2.4, half: Double = Double(min(rect.width, rect.height)) / 2
            var p = Path()
            p.addLines((0..<48).map { k -> CGPoint in
                let a: Double = Double(k) * .pi / 24
                let r: Double = half * (0.95 + 0.03 * cos(2 * a + phase) + 0.02 * cos(3 * a - phase))
                return CGPoint(x: rect.midX + CGFloat(r * cos(a)), y: rect.midY + CGFloat(r * sin(a)))
            })
            p.closeSubpath()
            return p
        }
    }

    /// The board: a bed of night moss inside a low clipped hedge. No inputs, so it is not redrawn while a finger moves.
    private struct GardenBed: View {
        var body: some View {
            Canvas { ctx, size in
                let side: CGFloat = min(size.width, size.height), count: Int = max(8, Int(side / 14))
                let step: CGFloat = (side - 20) / CGFloat(count)
                var leaves = Path(), tips = Path()
                for i in 0..<(4 * count) {
                    let along: CGFloat = 10 + CGFloat(i % count) * step
                    let c: CGPoint = switch i / count {
                    case 0: CGPoint(x: along, y: 10)
                    case 1: CGPoint(x: side - 10, y: along)
                    case 2: CGPoint(x: side - along, y: side - 10)
                    default: CGPoint(x: 10, y: side - along)
                    }
                    let r: CGFloat = i % 3 == 0 ? 10 : 9
                    leaves.addEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
                    if i % 3 != 1 { tips.addEllipse(in: CGRect(x: c.x - 0.6 * r, y: c.y - 0.7 * r, width: 0.6 * r, height: 0.4 * r)) }
                }
                ctx.fill(leaves, with: .color(Color(rgb: 0x35566A)))
                ctx.fill(tips, with: .color(Color(rgb: 0x426779)))
                let bed = CGRect(x: 12, y: 12, width: side - 24, height: side - 24)
                ctx.fill(Path(roundedRect: bed, cornerRadius: 14, style: .continuous),
                         with: .linearGradient(Gradient(colors: [Color(rgb: 0x23344A), Color(rgb: 0x182338)]),
                                               startPoint: .zero, endPoint: CGPoint(x: 0, y: side)))
            }
        }
    }

    /// One touch: a tap is a stroke that never leaves its dot. Each dot entered counts once.
    private func stroke(_ t: PathEchoLogic.Trial, cell: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { v in
                if strokeRound == nil { strokeRound = round }
                // A stroke never carries over into the next trial.
                guard strokeRound == round else { finger = nil; return }
                finger = v.location
                guard let i = dot(at: v.location, t, cell: cell), i != lastHit else { return }
                lastHit = i
                tap(i)
            }
            .onEnded { _ in
                finger = nil
                lastHit = nil
                strokeRound = nil
            }
    }

    private func center(_ i: Int, _ t: PathEchoLogic.Trial, cell: CGFloat) -> CGPoint {
        CGPoint(x: (CGFloat(i % t.columns) + 0.5) * cell, y: (CGFloat(i / t.columns) + 0.5) * cell)
    }

    /// The dot whose circle contains `p`, if any.
    private func dot(at p: CGPoint, _ t: PathEchoLogic.Trial, cell: CGFloat) -> Int? {
        guard p.x >= 0, p.y >= 0 else { return nil }
        let c = Int(p.x / cell), r = Int(p.y / cell)
        guard c < t.columns, r < t.columns else { return nil }
        let i = r * t.columns + c
        let o = center(i, t, cell: cell)
        return hypot(p.x - o.x, p.y - o.y) <= cell * 0.36 ? i : nil
    }

    private func look(_ i: Int, _ t: PathEchoLogic.Trial) -> Look {
        if i == lit { return .lit }
        if stage == .done {
            if i == miss { return .bad }
            if miss != nil, i == t.sequence[progress] { return .missed }
        }
        if t.sequence.prefix(progress).contains(i) { return .traced }
        return .idle
    }

    private func play() async {
        if round > 0 {
            guard await session.sleep(rest) else { return }
        }
        let t = PathEchoLogic.trial(level: session.level, using: &rng)
        withAnimation(Theme.motion(.snappy(duration: 0.2))) {
            trial = t
            progress = 0
            miss = nil
            lit = nil
            stage = .watch
        }
        guard await session.sleep(0.4) else { return }
        for i in t.sequence {
            withAnimation(Theme.motion(.snappy(duration: 0.1))) { lit = i }
            guard await session.sleep(t.onTime) else { return }
            withAnimation(Theme.motion(.snappy(duration: 0.1))) { lit = nil }
            guard await session.sleep(PathEchoLogic.gap) else { return }
        }
        stage = .recall
    }

    private func tap(_ i: Int) {
        guard stage == .recall, let t = trial else { return }
        // Dots never repeat in a path, so a tap on the dot just accepted is a double tap.
        guard progress == 0 || t.sequence[progress - 1] != i else { return }
        if t.sequence[progress] == i {
            progress += 1
            guard progress == t.sequence.count else { return }
            session.correct(points: PathEchoLogic.points(t))
            end(rest: 0.3)
        } else {
            miss = i
            session.wrong()
            end(rest: 0.9)
        }
    }

    private func end(rest: Double) {
        withAnimation(Theme.motion(.snappy(duration: 0.15))) { stage = .done }
        self.rest = rest
        round += 1
    }
}
