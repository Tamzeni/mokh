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
        makeView: { AnyView(PathEchoView(session: $0)) }
    )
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
                .background(Area.memory.color.opacity(0.14), in: Capsule())
                .overlay(Capsule().strokeBorder(Area.memory.color.opacity(0.25), lineWidth: 1))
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
        case .watch: return "Watch the trail"
        case .recall: return "Trace it: \(progress) of \(trial.sequence.count)"
        case .done: return miss == nil ? "Perfect" : "Not that one"
        }
    }

    private func dots(_ t: PathEchoLogic.Trial, side: CGFloat) -> some View {
        let cell = side / CGFloat(t.columns)
        let under = stage == .recall ? finger.flatMap { dot(at: $0, t, cell: cell) } : nil
        return ZStack(alignment: .topLeading) {
            VStack(spacing: 0) {
                ForEach(0..<t.columns, id: \.self) { r in
                    HStack(spacing: 0) {
                        ForEach(0..<t.columns, id: \.self) { c in
                            let i = r * t.columns + c
                            let shakes = i == miss && !Theme.reduceMotion
                            marble(i == under ? .lit : look(i, t), size: cell * 0.72)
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
            trace(t, cell: cell)
        }
        .frame(width: side, height: side)
        .background {
            Theme.shape.fill(Theme.card)
                .overlay(Theme.shape.strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
                .shadow(color: .black.opacity(0.08), radius: 10, y: 4)
        }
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
            path.stroke(Area.memory.color.opacity(0.18),
                        style: StrokeStyle(lineWidth: cell * 0.24, lineCap: .round, lineJoin: .round))
            path.stroke(Theme.gradient(Area.memory.color).opacity(0.85),
                        style: StrokeStyle(lineWidth: cell * 0.1, lineCap: .round, lineJoin: .round))
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private enum Look { case idle, lit, faint, bad }

    /// Idle dots are shallow wells in the board; lit ones are glowing marbles.
    @ViewBuilder private func marble(_ look: Look, size d: CGFloat) -> some View {
        if look == .idle {
            Circle()
                .fill(Color.primary.opacity(0.06))
                .overlay(Circle().fill(LinearGradient(colors: [.black.opacity(0.08), .clear], startPoint: .top, endPoint: .center)))
                .overlay(Circle().strokeBorder(Color.primary.opacity(0.10), lineWidth: 1))
        } else {
            let c = look == .bad ? Theme.bad : Area.memory.color
            Circle()
                .fill(RadialGradient(colors: [c.lit, c.deep], center: UnitPoint(x: 0.35, y: 0.3), startRadius: 0, endRadius: d * 0.7))
                .overlay(Circle().strokeBorder(.white.opacity(0.25), lineWidth: 1))
                // A soft halo from a radial gradient: a glow without a shadow or blur.
                .background(Circle()
                    .fill(RadialGradient(colors: [c.opacity(0.45), .clear], center: .center, startRadius: d * 0.4, endRadius: d * 0.72))
                    .frame(width: d * 1.45, height: d * 1.45))
                .opacity(look == .faint ? 0.5 : 1)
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
            if miss != nil, i == t.sequence[progress] { return .faint }
        }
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
