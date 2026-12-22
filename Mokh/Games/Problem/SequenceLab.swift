import SwiftUI

// Sequence Lab - problem solving. Paradigm: number series completion (inductive reasoning).

extension GameInfo {
    static let sequenceLab = GameInfo(
        id: "sequenceLab",
        name: String(localized: "Next in Line"),
        area: .problem,
        tagline: String(localized: "Spot the rule, pick the next number."),
        symbol: "chart.line.uptrend.xyaxis",
        howTo: [
            HowToStep(symbol: "list.number", title: String(localized: "Read the row"),
                      text: String(localized: "A row of numbers follows a hidden rule. The last one is missing.")),
            HowToStep(symbol: "questionmark.circle.fill", title: String(localized: "Pick what comes next"),
                      text: String(localized: "Crack the rule and tap the number that continues it.")),
            HowToStep(symbol: "function", title: String(localized: "Rules get trickier"),
                      text: String(localized: "Adding and multiplying come first. Later rows alternate, grow, square or weave two rows into one.")),
        ],
        // ~19 puzzles: 9 at ~2.5 s (L1-3) + 6 at ~3 s (L4-5) + 4 at ~4.5 s (L6-7) = 58.5 s; (3 x (1+...+6) + 7) x 30 = 2100
        refScore: 2100,
        makeView: { AnyView(SequenceLabView(session: $0)) },
        art: GameArt(tint: Color(rgb: 0x1B5BEC), ink: .dual(0x163A9F, 0xA9BEFF),
                     backdrop: { ObservatoryBackdrop() }, icon: { ObservatoryIcon() })
    )
}

// MARK: - World: an observatory

/// The great dome in local units: radius 1, centred on its base line, y up.
private enum ObservatoryDome {
    static let shell: Path = {
        var p = Path()
        p.addArc(center: .zero, radius: 1, startAngle: .zero, endAngle: .degrees(180), clockwise: false)
        p.closeSubpath()
        return p
    }()

    /// A point `up` degrees along the shutter track, `side` away from its middle. The track faces front left.
    private static func track(_ up: Double, _ side: CGFloat) -> CGPoint {
        let a: Double = up * Double.pi / 180
        return CGPoint(x: -0.69 * CGFloat(cos(a)) + 0.72 * side, y: 0.98 * CGFloat(sin(a)))
    }

    /// The open shutter: a band from just above the base to just past the top.
    static func slit(_ half: CGFloat) -> Path {
        let steps: [Double] = Array(stride(from: 12.0, through: 92.0, by: 4.0))
        var p = Path()
        p.addLines(steps.map { track($0, -half) } + steps.reversed().map { track($0, half) })
        p.closeSubpath()
        return p
    }

    /// Seams between the panels, as meridians seen from the side.
    static let seams: Path = {
        var p = Path()
        for k in [CGFloat(-0.86), 0.12, 0.5, 0.8] {
            p.addLines((0...12).map { i in
                let a: Double = Double(i) * Double.pi / 24
                return CGPoint(x: k * CGFloat(cos(a)), y: CGFloat(sin(a)))
            })
        }
        return p
    }()

    /// The telescope lies along +x here, from the opening to its wide front end.
    static let aim = CGAffineTransform(rotationAngle: 2.09)
    static let tube = Path(roundedRect: CGRect(x: 0.78, y: -0.09, width: 0.4, height: 0.18), cornerRadius: 0.04)
    static let finder = Path(roundedRect: CGRect(x: 0.86, y: -0.15, width: 0.26, height: 0.07), cornerRadius: 0.03)
    static let hood = Path(roundedRect: CGRect(x: 1.08, y: -0.125, width: 0.26, height: 0.25), cornerRadius: 0.04)
}

/// A great dome with its shutter open and a small closed one, joined by an arcade, under faint star chart lines.
/// The chart is even rings whose centre is off the left edge and a few spokes, and the stars are loose dots: nothing to count or continue.
/// Everything is sized by the short side and pinned to an edge, so it fits a card header and an iPad alike.
private struct ObservatoryBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        LinearGradient(colors: [tone(0xEDF1FF, 0x0C1238), tone(0xC3D1FF, 0x1C2F84)], startPoint: .top, endPoint: .bottom)
            .overlay { Canvas { ctx, size in draw(ctx, size) } }
    }

    private func tone(_ light: UInt32, _ dark: UInt32) -> Color { Color(rgb: scheme == .dark ? dark : light) }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height, u = min(w, h)
        let stone = tone(0xDCE4FF, 0x31479F), trim = tone(0x9DB1EE, 0x4C65C4), hollow = tone(0xAABCF3, 0x182766)
        let lamp = tone(0xFFE3A6, 0xD9A650), brass = tone(0xB98A3C, 0xF0D7A0), seam = tone(0xB4C4F5, 0x3C55B2)

        // Star chart: even rings and spokes, fading out below the score.
        let pole = CGPoint(x: -0.08 * u, y: 0.3 * u)
        var chart = Path()
        for i in 1...12 {
            let r: CGFloat = CGFloat(i) * 0.19 * u
            chart.addEllipse(in: CGRect(x: pole.x - r, y: pole.y - r, width: 2 * r, height: 2 * r))
        }
        for i in 0..<3 {
            let a: Double = (Double(i) * 45 - 12) * Double.pi / 180
            let dx: CGFloat = CGFloat(cos(a)) * u, dy: CGFloat = CGFloat(sin(a)) * u
            chart.addLines([CGPoint(x: pole.x + 0.19 * dx, y: pole.y + 0.19 * dy), CGPoint(x: pole.x + 2.28 * dx, y: pole.y + 2.28 * dy)])
        }
        let line = tone(0xAFC1FA, 0x2F449C)
        let ink = GraphicsContext.Shading.linearGradient(Gradient(colors: [line.opacity(0), line.opacity(0.55)]),
                                                         startPoint: CGPoint(x: 0, y: 0.2 * u), endPoint: CGPoint(x: 0, y: 0.6 * u))
        ctx.stroke(chart, with: ink, lineWidth: 0.004 * u)

        // Loose stars near the side edges: x across the width, y down the open sky.
        let stars: [(x: CGFloat, y: CGFloat, r: CGFloat)] = [
            (0.05, 0.47, 0.006), (0.13, 0.31, 0.004), (0.09, 0.68, 0.004), (0.03, 0.86, 0.005), (0.21, 0.8, 0.006), (0.3, 0.97, 0.004),
            (0.96, 0.36, 0.005), (0.88, 0.28, 0.004), (0.93, 0.57, 0.006), (0.98, 0.74, 0.004), (0.4, 0.84, 0.004)]
        for s in stars {
            let box = CGRect(x: s.x * w - s.r * u, y: s.y * (h - 0.5 * u) - s.r * u, width: 2 * s.r * u, height: 2 * s.r * u)
            ctx.fill(Path(ellipseIn: box), with: .color(tone(0xFFFFFF, 0xC9D6FF)))
        }

        // The arcade between the two towers.
        func block(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ color: Color) {
            ctx.fill(Path(CGRect(x: x, y: h - (y + height) * u, width: width, height: height * u)), with: .color(color))
        }
        func arch(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ color: Color) {
            var p = Path(CGRect(x: x - width * u / 2, y: h - (y + height - width / 2) * u, width: width * u, height: (height - width / 2) * u))
            p.addEllipse(in: CGRect(x: x - width * u / 2, y: h - (y + height) * u, width: width * u, height: width * u))
            ctx.fill(p, with: .color(color))
        }
        block(0, 0, w, 0.24, stone)
        block(0, 0.225, w, 0.025, trim)
        var x: CGFloat = 0.02 * u
        while x < w + 0.1 * u {
            arch(x, 0.05, 0.085, 0.145, hollow)
            x += 0.12 * u
        }
        block(0, 0, w, 0.05, trim)

        // The small tower on the left, shut for the night.
        let small: CGFloat = 0.13 * u
        block(small - 0.085 * u, 0.05, 0.17 * u, 0.37, tone(0xE6ECFF, 0x3A52B0))
        arch(small, 0.28, 0.045, 0.09, lamp)
        let cap = CGAffineTransform(a: 0.1 * u, b: 0, c: 0, d: -0.1 * u, tx: small, ty: h - 0.43 * u)
        ctx.fill(ObservatoryDome.shell.applying(cap), with: .color(tone(0xF4F7FF, 0x5F7AD8)))
        ctx.stroke(ObservatoryDome.seams.applying(cap), with: .color(seam), lineWidth: 0.004 * u)
        block(small - 0.11 * u, 0.41, 0.22 * u, 0.025, trim)

        // The great dome on the right.
        let big: CGFloat = w - 0.36 * u, spring: CGFloat = 0.45, radius: CGFloat = 0.27 * u
        block(big - 0.24 * u, 0.05, 0.48 * u, spring - 0.05, tone(0xE6ECFF, 0x3A52B0))
        for side in [CGFloat(-0.15), 0, 0.15] { arch(big + side * u, 0.25, 0.06, 0.12, lamp) }
        arch(big, 0.05, 0.1, 0.14, hollow)
        let place = CGAffineTransform(a: radius, b: 0, c: 0, d: -radius, tx: big, ty: h - spring * u)
        ctx.fill(ObservatoryDome.shell.applying(place),
                 with: .linearGradient(Gradient(colors: [tone(0xFFFFFF, 0x7A93EA), tone(0xB7C6F6, 0x3F58BC)]),
                                       startPoint: CGPoint(x: big - radius, y: h - spring * u - radius), endPoint: CGPoint(x: big + radius, y: h - spring * u)))
        ctx.stroke(ObservatoryDome.seams.applying(place), with: .color(seam), lineWidth: 0.005 * u)
        ctx.fill(ObservatoryDome.slit(0.25).applying(place), with: .color(trim))
        ctx.fill(ObservatoryDome.slit(0.19).applying(place), with: .color(lamp))
        let aim = ObservatoryDome.aim.concatenating(place)
        ctx.fill(ObservatoryDome.finder.applying(aim), with: .color(trim))
        ctx.fill(ObservatoryDome.tube.applying(aim), with: .color(brass))
        ctx.fill(ObservatoryDome.hood.applying(aim), with: .color(tone(0x8A9FE4, 0x8CA2F0)))
        block(big - 0.3 * u, spring - 0.03, 0.6 * u, 0.035, trim)
    }
}

/// The open dome with its telescope and one star, on a royal blue tile.
private struct ObservatoryIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s: CGFloat = min(size.width, size.height)
            let tile = Path(roundedRect: CGRect(x: 0, y: 0, width: s, height: s), cornerRadius: 0.24 * s, style: .continuous)
            ctx.fill(tile, with: .linearGradient(Gradient(colors: [Color(rgb: 0x4F7DFF), Color(rgb: 0x1737A8)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: s, y: s)))
            let place = CGAffineTransform(a: 0.33 * s, b: 0, c: 0, d: -0.33 * s, tx: 0.55 * s, ty: 0.68 * s)
            let aim = CGAffineTransform(scaleX: 1.08, y: 1.5).concatenating(ObservatoryDome.aim).concatenating(place)
            ctx.fill(ObservatoryDome.shell.applying(place), with: .color(Color(rgb: 0xF3F6FF)))
            ctx.fill(ObservatoryDome.slit(0.26).applying(place), with: .color(Color(rgb: 0x132C86)))
            ctx.fill(ObservatoryDome.tube.applying(aim), with: .color(Color(rgb: 0xFFC55C)))
            ctx.fill(ObservatoryDome.hood.applying(aim), with: .color(Color(rgb: 0xFFDD98)))
            ctx.fill(Path(CGRect(x: 0.26 * s, y: 0.68 * s, width: 0.58 * s, height: 0.14 * s)), with: .color(Color(rgb: 0xB9C9FF)))
            ctx.fill(Path(roundedRect: CGRect(x: 0.18 * s, y: 0.66 * s, width: 0.74 * s, height: 0.06 * s), cornerRadius: 0.02 * s),
                     with: .color(.white))
            // A four-pointed star, up where the telescope looks.
            let c = CGPoint(x: 0.19 * s, y: 0.22 * s), r: CGFloat = 0.09 * s
            var star = Path()
            star.move(to: CGPoint(x: c.x, y: c.y - r))
            for tip in [CGPoint(x: c.x + r, y: c.y), CGPoint(x: c.x, y: c.y + r), CGPoint(x: c.x - r, y: c.y), CGPoint(x: c.x, y: c.y - r)] {
                star.addQuadCurve(to: tip, control: c)
            }
            ctx.fill(star, with: .color(.white))
        }
    }
}

struct SequenceLabLogic {
    enum Family: CaseIterable {
        case add, subtract, multiply, alternate, growing, squares, triangular, fibonacci, interleaved
    }

    struct Puzzle {
        let family: Family
        let terms: [Int]
        let options: [Int]
        /// Index of the correct option.
        let answer: Int
    }

    static let limit = 1000

    static func families(level: Int) -> [Family] {
        var f: [Family] = [.add]
        if level >= 2 { f.append(.subtract) }
        if level >= 4 { f.append(.multiply) }
        if level >= 6 { f.append(.alternate) }
        if level >= 8 { f.append(.growing) }
        if level >= 10 { f += [.squares, .triangular] }
        if level >= 12 { f.append(.fibonacci) }
        if level >= 14 { f.append(.interleaved) }
        return f
    }

    static func puzzle<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Puzzle {
        let fams = families(level: level)
        while true {
            let family = fams.randomElement(using: &rng)!
            let seq = sequence(family, level: level, using: &rng)
            let terms = Array(seq.dropLast()), next = seq.last!
            // Rejects rows that another common rule would continue differently (e.g. 2, 3, 5, 8).
            guard seq.allSatisfy({ abs($0) < limit }), predictions(terms) == [next] else { continue }
            let options = ([next] + distractors(terms: terms, answer: next, using: &rng)).shuffled(using: &rng)
            guard options.count == 4 else { continue }
            return Puzzle(family: family, terms: terms, options: options, answer: options.firstIndex(of: next)!)
        }
    }

    /// The visible terms plus the hidden next term.
    static func sequence<R: RandomNumberGenerator>(_ family: Family, level: Int, using rng: inout R) -> [Int] {
        let easy = level < 6
        let n = easy ? 5 : Int.random(in: 4...5, using: &rng)
        switch family {
        case .add:
            let k = Int.random(in: 1...(easy ? 5 : 15), using: &rng)
            let s = Int.random(in: 0...(easy ? 20 : 80), using: &rng)
            return (0...n).map { s + $0 * k }
        case .subtract:
            let k = Int.random(in: 1...(easy ? 5 : 15), using: &rng)
            let s = (level < 10 ? k * n : 0) + Int.random(in: 1...40, using: &rng)
            return (0...n).map { s - $0 * k }
        case .multiply:
            let k = Int.random(in: 2...(level < 12 ? 3 : 4), using: &rng)
            let s = Int.random(in: 1...5, using: &rng)
            return (0...4).map { i in (0..<i).reduce(s) { v, _ in v * k } }
        case .alternate:
            let a = Int.random(in: 2...9, using: &rng)
            var b = Int.random(in: 1...8, using: &rng)
            if b == a { b -= 1 }
            var t = [Int.random(in: 1...30, using: &rng)]
            for i in 0..<Int.random(in: 5...6, using: &rng) { t.append(t[i] + (i % 2 == 0 ? a : -b)) }
            return t
        case .growing:
            var d = Int.random(in: 1...5, using: &rng)
            let step = Int.random(in: 1...3, using: &rng)
            var t = [Int.random(in: 1...20, using: &rng)]
            for _ in 0..<5 { t.append(t.last! + d); d += step }
            return t
        case .squares:
            let o = Int.random(in: 1...15, using: &rng)
            return (0...n).map { (o + $0) * (o + $0) }
        case .triangular:
            let o = Int.random(in: 1...20, using: &rng)
            return (0...n).map { (o + $0) * (o + $0 + 1) / 2 }
        case .fibonacci:
            var t = [Int.random(in: 1...6, using: &rng), Int.random(in: 1...8, using: &rng)]
            while t.count < 6 { t.append(t[t.count - 1] + t[t.count - 2]) }
            return t
        case .interleaved:
            let k1 = Int.random(in: 1...6, using: &rng) * (Bool.random(using: &rng) ? 1 : -1)
            var k2 = Int.random(in: 1...9, using: &rng) * (Bool.random(using: &rng) ? 1 : -1)
            if k2 == k1 { k2 = -k2 }
            let s1 = Int.random(in: 1...30, using: &rng), s2 = Int.random(in: 10...60, using: &rng)
            return (0..<7).map { $0 % 2 == 0 ? s1 + $0 / 2 * k1 : s2 + $0 / 2 * k2 }
        }
    }

    /// Next term according to every rule family that fits the visible terms exactly.
    static func predictions(_ t: [Int]) -> Set<Int> {
        let n = t.count
        guard n >= 3 else { return [] }
        var p = Set<Int>()
        let d = zip(t.dropFirst(), t).map { $0 - $1 }
        if Set(d).count == 1 { p.insert(t[n - 1] + d[0]) }
        if t[0] != 0, t[1] % t[0] == 0 {
            let r = t[1] / t[0]
            if zip(t.dropFirst(), t).allSatisfy({ $0 == $1 * r }) { p.insert(t[n - 1] * r) }
        }
        if n >= 5, d.indices.allSatisfy({ d[$0] == d[$0 % 2] }) { p.insert(t[n - 1] + d[(n - 1) % 2]) }
        let dd = zip(d.dropFirst(), d).map { $0 - $1 }
        if dd.count >= 2, Set(dd).count == 1 { p.insert(t[n - 1] + d[n - 2] + dd[0]) }
        if n >= 4, (2..<n).allSatisfy({ t[$0] == t[$0 - 1] + t[$0 - 2] }) { p.insert(t[n - 1] + t[n - 2]) }
        if n >= 6 {
            let even = stride(from: 0, to: n, by: 2).map { t[$0] }, odd = stride(from: 1, to: n, by: 2).map { t[$0] }
            func step(_ s: [Int]) -> Int? {
                let e = zip(s.dropFirst(), s).map { $0 - $1 }
                return Set(e).count == 1 ? e[0] : nil
            }
            if let a = step(even), let b = step(odd) { p.insert(n % 2 == 0 ? even.last! + a : odd.last! + b) }
        }
        return p
    }

    /// Near misses: a wrong rule continued, an off-by-one step, or a small slip.
    static func distractors<R: RandomNumberGenerator>(terms t: [Int], answer: Int, using rng: inout R) -> [Int] {
        let last = t[t.count - 1], prev = t[t.count - 2]
        let d = last - prev
        let rules = [last + d, last - d, answer + d, answer - d, last + prev].shuffled(using: &rng)
        let slips = [answer + 1, answer - 1, answer + 2, answer - 2, answer + 10, answer - 10].shuffled(using: &rng)
        let nonNegative = t.allSatisfy { $0 >= 0 }
        var out: [Int] = []
        for v in rules + slips where out.count < 3 && v != answer && !out.contains(v)
            && abs(v) < limit && (!nonNegative || v >= 0) {
            out.append(v)
        }
        return out
    }
}

struct SequenceLabView: View {
    let session: GameSession
    @State private var rng = SystemRandomNumberGenerator()
    @State private var puzzle: SequenceLabLogic.Puzzle?
    @State private var reveal: Int?
    @State private var puzzleID = 0

    private var accent: Color { GameInfo.sequenceLab.tint }

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("What comes next?")
                .font(Theme.body(16).weight(.bold))
                .foregroundStyle(GameInfo.sequenceLab.ink)
                .padding(.horizontal, 14).padding(.vertical, 6)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(accent.opacity(0.4), lineWidth: 1))
            if let puzzle {
                row(puzzle.terms)
                    .id(puzzleID)
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
            }
            Spacer()
            if let puzzle {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
                    ForEach(puzzle.options.indices, id: \.self) { i in
                        Button { answer(i) } label: {
                            Text(verbatim: "\(puzzle.options[i])").font(Theme.number(30)).minimumScaleFactor(0.6)
                        }
                        .buttonStyle(ChoiceButtonStyle(tint: tint(i, puzzle)))
                        .opacity(reveal == nil || reveal == i ? 1 : 0.35)
                        // Dimmed answers fade against a plain surface, not against the building behind them.
                        .background { Theme.shape.fill(Theme.card).padding(.bottom, 4).opacity(reveal == nil ? 0 : 1) }
                        .scaleEffect(reveal == i ? 1.04 : 1)
                        .animation(Theme.motion(.snappy(duration: 0.15)), value: reveal)
                        .accessibilityIdentifier("option.\(i)")
                    }
                }
                .modifier(SequenceLabShake(trigger: session.wrongCount))
            }
        }
        .padding(16)
        .task { if puzzle == nil { deal() } }
    }

    /// A dome-topped window: every term sits in one, all the same.
    private static let window = UnevenRoundedRectangle(topLeadingRadius: 20, bottomLeadingRadius: 8,
                                                       bottomTrailingRadius: 8, topTrailingRadius: 20, style: .continuous)

    /// The row sits on a raised card: terms in quiet windows, the missing one lit in the game's blue.
    private func row(_ terms: [Int]) -> some View {
        HStack(spacing: 6) {
            ForEach(terms.indices, id: \.self) { i in
                chip(Text(verbatim: "\(terms[i])"))
                    .background(accent.opacity(0.08), in: Self.window)
            }
            chip(Text("?").foregroundStyle(.white))
                .background {
                    Self.window
                        .fill(Theme.gradient(accent))
                        .shadow(color: accent.opacity(0.45), radius: 6, y: 3)
                }
        }
        .padding(10)
        .background {
            Theme.shape.fill(Theme.card)
                .overlay(Theme.shape.strokeBorder(accent.opacity(0.35), lineWidth: 1.5))
                .shadow(color: .black.opacity(0.07), radius: 10, y: 4)
        }
        .accessibilityElement(children: .combine)
    }

    private func chip(_ text: Text) -> some View {
        text
            .font(Theme.number(26))
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity, minHeight: 64)
    }

    private func tint(_ i: Int, _ p: SequenceLabLogic.Puzzle) -> Color {
        reveal != nil && i == p.answer ? Theme.good : accent
    }

    private func deal() {
        let p = SequenceLabLogic.puzzle(level: session.level, using: &rng)
        withAnimation(Theme.motion(.snappy(duration: 0.18))) {
            puzzle = p
            reveal = nil
            puzzleID += 1
        }
    }

    private func answer(_ i: Int) {
        guard reveal == nil, let puzzle else { return }
        if i == puzzle.answer {
            session.correct(points: 30 * session.level)
            deal()
        } else {
            session.wrong()
            reveal = puzzle.answer
            Task { if await session.sleep(0.6) { deal() } }
        }
    }
}

/// A short sideways shake (0.17 s) each time the trigger changes; offset only, so input is never blocked.
private struct SequenceLabShake: ViewModifier {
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
