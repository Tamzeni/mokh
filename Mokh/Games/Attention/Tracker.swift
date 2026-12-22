import SwiftUI

// Tracker - attention. Paradigm: multiple-object tracking.

extension GameInfo {
    static let tracker = GameInfo(
        id: "tracker",
        name: String(localized: "Shell Game"),
        area: .attention,
        tagline: String(localized: "Track the marked dots through the shuffle."),
        symbol: "point.3.connected.trianglepath.dotted",
        howTo: [
            HowToStep(symbol: "circle.circle.fill", title: String(localized: "Mark the targets"),
                      text: String(localized: "Some dots light up for a moment. Those are yours.")),
            HowToStep(symbol: "scope", title: String(localized: "Follow them"),
                      text: String(localized: "Every dot turns the same and the shuffle starts. Keep your eyes on yours.")),
            HowToStep(symbol: "hand.tap.fill", title: String(localized: "Find them again"),
                      text: String(localized: "When the dots stop, tap every target. One wrong tap ends the round. Later: more targets, more dots, more speed.")),
        ],
        refScore: 1400, // ~9 trials of ~6.5 s, all correct at levels 1,1,1,2,2,2,3,3,3 (sum 18), k = 2: 18 x 40 x 2
        makeView: { AnyView(TrackerView(session: $0)) }
    )
}

struct TrackerLogic {
    struct Dot {
        var start: CGPoint
        var velocity: CGVector
    }

    struct Trial {
        var dots: [Dot]
        var targets: Set<Int>
        /// Seconds of motion; the dots stop at this time.
        var duration: TimeInterval
        var size: CGSize

        func positions(at t: TimeInterval) -> [CGPoint] {
            dots.map { d in
                CGPoint(x: TrackerLogic.bounce(d.start.x + d.velocity.dx * t, within: size.width),
                        y: TrackerLogic.bounce(d.start.y + d.velocity.dy * t, within: size.height))
            }
        }
    }

    static let radius: CGFloat = 16
    /// Minimum centre distance at the start and at the stop, so each dot has its own 48 pt hit target.
    static let minGap: CGFloat = 48

    static func targetCount(level: Int) -> Int { min(2 + (level - 1) / 5, 5) }
    static func dotCount(level: Int) -> Int { min(6 + (level - 1) * 6 / 19, 12) }
    /// Points per second.
    static func speed(level: Int) -> Double { 80 + Double(level - 1) * 8 }
    static func trackTime(level: Int) -> TimeInterval { 3 + Double(level - 1) * 0.1 }
    /// About 8 s of work per trial, so a trial is worth several fast answers in other games.
    static func points(targets: Int, level: Int) -> Int { 40 * targets * level }

    /// Position on a segment of `length` for a dot that bounces off both ends (a triangle wave).
    static func bounce(_ p: CGFloat, within length: CGFloat) -> CGFloat {
        let span = length - 2 * radius
        guard span > 0 else { return length / 2 }
        var m = (p - radius).truncatingRemainder(dividingBy: 2 * span)
        if m < 0 { m += 2 * span }
        return radius + (m <= span ? m : 2 * span - m)
    }

    static func separated(_ ps: [CGPoint]) -> Bool {
        for i in ps.indices {
            for j in ps.indices where j > i {
                if hypot(ps[i].x - ps[j].x, ps[i].y - ps[j].y) < minGap { return false }
            }
        }
        return true
    }

    /// `size` must comfortably fit 12 dots `minGap` apart (the view waits for at least 280 x 280).
    static func make<R: RandomNumberGenerator>(level: Int, size: CGSize, using rng: inout R) -> Trial {
        let n = dotCount(level: level), speed = speed(level: level), base = trackTime(level: level)
        while true {
            var starts: [CGPoint] = []
            var tries = 0
            while starts.count < n && tries < 4000 {
                tries += 1
                let p = CGPoint(x: Double.random(in: radius...(size.width - radius), using: &rng),
                                y: Double.random(in: radius...(size.height - radius), using: &rng))
                if starts.allSatisfy({ hypot($0.x - p.x, $0.y - p.y) >= minGap }) { starts.append(p) }
            }
            guard starts.count == n else { continue }
            var dots: [Dot] = []
            for p in starts {
                let a = Double.random(in: 0..<(2 * .pi), using: &rng)
                dots.append(Dot(start: p, velocity: CGVector(dx: cos(a) * speed, dy: sin(a) * speed)))
            }
            let targets = Set((0..<n).shuffled(using: &rng).prefix(targetCount(level: level)))
            var trial = Trial(dots: dots, targets: targets, duration: base, size: size)
            // Stop at the first moment near the planned time when no two dots overlap.
            for step in 0...40 {
                trial.duration = base + Double(step) * 0.05
                if separated(trial.positions(at: trial.duration)) { return trial }
            }
        }
    }
}

struct TrackerView: View {
    enum Phase { case show, move, answer, result }

    /// Wall-clock time for smooth 60 fps motion that stands still while the round is paused.
    struct MotionClock {
        private var origin = Date()
        private var pausedAt: Date?

        func time(_ now: Date) -> TimeInterval { (pausedAt ?? now).timeIntervalSince(origin) }
        mutating func pause() { if pausedAt == nil { pausedAt = Date() } }
        mutating func resume() {
            guard let p = pausedAt else { return }
            origin += Date().timeIntervalSince(p)
            pausedAt = nil
        }
    }

    let session: GameSession
    @State private var rng = SystemRandomNumberGenerator()
    @State private var trial: TrackerLogic.Trial?
    @State private var phase = Phase.show
    @State private var picks: [Int] = []
    @State private var won = false
    @State private var clock = MotionClock()
    @State private var field: CGSize = .zero
    @State private var serial = 0

    var body: some View {
        VStack(spacing: 12) {
            Text(prompt)
                .font(Theme.body())
                .foregroundStyle(.secondary)
                .frame(height: 24)
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
                .background(Area.attention.color.opacity(0.12), in: Capsule())
            ZStack {
                TimelineView(.animation(paused: phase != .move || !session.isRunning)) { tl in
                    let t = time(at: tl.date)
                    Canvas { ctx, _ in draw(&ctx, at: t) }
                }
                if phase == .answer, let trial { answerButtons(trial) }
            }
            // A raised card. Its shadow sits on the static background, so the per-frame canvas never redraws it.
            .background {
                Theme.shape.fill(Theme.card)
                    .overlay(Theme.shape.strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
                    .shadow(color: .black.opacity(0.07), radius: 10, y: 4)
            }
            .onGeometryChange(for: CGSize.self) { $0.size } action: { field = $0 }
        }
        .padding(16)
        .onChange(of: session.isRunning) { _, running in
            if running { clock.resume() } else { clock.pause() }
        }
        .task(id: serial) { await step() }
    }

    private var prompt: String {
        guard let trial else { return " " }
        let k = trial.targets.count
        switch phase {
        case .show: return "Lock on to the \(k) lit dots"
        case .move: return "Keep tracking"
        case .answer: return "Tap the \(k) dots (\(picks.count) of \(k))"
        case .result: return won ? "All found" : "These were yours"
        }
    }

    private func time(at date: Date) -> TimeInterval {
        guard let trial else { return 0 }
        switch phase {
        case .show: return 0
        case .move: return min(clock.time(date), trial.duration)
        case .answer, .result: return trial.duration
        }
    }

    private func draw(_ ctx: inout GraphicsContext, at t: TimeInterval) {
        guard let trial else { return }
        for (i, p) in trial.positions(at: t).enumerated() {
            let isTarget = trial.targets.contains(i)
            // A picked dot pops up slightly. Drawing only: the 48 pt hit targets are separate buttons.
            let r = TrackerLogic.radius * (picks.contains(i) ? 1.12 : 1)
            let rect = CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r)
            var fill = Color(.systemGray2)
            var ring: Color?
            switch phase {
            case .show:
                if isTarget { fill = Area.attention.color; ring = Area.attention.color }
            case .move:
                break
            case .answer, .result:
                if picks.contains(i) {
                    fill = isTarget ? Theme.good : Theme.bad
                } else if phase == .result && isTarget {
                    ring = Area.attention.color
                }
            }
            // A sphere: contact shadow, lit-to-deep body lit from the top left, specular highlight.
            // Plain fills, no filters, so 12 of them stay cheap at 60 fps.
            ctx.fill(Path(ellipseIn: rect.offsetBy(dx: 0, dy: 2.5)), with: .color(.black.opacity(0.16)))
            ctx.fill(Path(ellipseIn: rect),
                     with: .radialGradient(Gradient(colors: [fill.lit, fill, fill.deep]),
                                           center: CGPoint(x: p.x - r * 0.35, y: p.y - r * 0.4),
                                           startRadius: 0, endRadius: r * 1.6))
            ctx.fill(Path(ellipseIn: CGRect(x: p.x - r * 0.58, y: p.y - r * 0.68, width: r * 0.62, height: r * 0.42)),
                     with: .color(.white.opacity(0.5)))
            if let ring {
                let halo = Path(ellipseIn: rect.insetBy(dx: -6, dy: -6))
                ctx.stroke(halo, with: .color(ring.opacity(0.25)), lineWidth: 8)
                ctx.stroke(halo, with: .color(ring), lineWidth: 3)
            }
        }
    }

    private func answerButtons(_ trial: TrackerLogic.Trial) -> some View {
        let ps = trial.positions(at: trial.duration)
        return ForEach(ps.indices, id: \.self) { i in
            Button { pick(i) } label: {
                Color.clear
                    .frame(width: TrackerLogic.minGap, height: TrackerLogic.minGap)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .position(ps[i])
            .accessibilityLabel("Dot \(i + 1)")
            .accessibilityIdentifier(trial.targets.contains(i) ? "tracker.target.\(i)" : "tracker.dot.\(i)")
        }
    }

    private func pick(_ i: Int) {
        guard phase == .answer, let trial, !picks.contains(i) else { return }
        picks.append(i)
        if !trial.targets.contains(i) {
            session.wrong()
            won = false
        } else if picks.count == trial.targets.count {
            session.correct(points: TrackerLogic.points(targets: trial.targets.count, level: session.level))
            won = true
        } else {
            return
        }
        phase = .result
        serial += 1
    }

    private func step() async {
        if phase == .result {
            guard await session.sleep(won ? 0.5 : 1.1) else { return }
        }
        while field.width < 280 || field.height < 280 {
            guard await session.sleep(0.05) else { return }
        }
        let t = TrackerLogic.make(level: session.level, size: field, using: &rng)
        withAnimation(Theme.motion(.snappy(duration: 0.15))) {
            trial = t
            picks = []
            phase = .show
        }
        guard await session.sleep(1.5) else { return }
        clock = MotionClock()
        if !session.isRunning { clock.pause() }
        phase = .move
        guard await session.sleep(t.duration) else { return }
        phase = .answer
    }
}
