import SwiftUI

// Quick Sort - speed. Paradigm: speeded binary classification with rule switching.

extension GameInfo {
    static let quickSort = GameInfo(
        id: "quickSort",
        name: String(localized: "Bin Blitz"),
        area: .speed,
        tagline: String(localized: "Fling every shape into the right bin."),
        symbol: "arrow.left.arrow.right",
        howTo: [
            HowToStep(symbol: "tray.2.fill", title: String(localized: "Two bins"),
                      text: String(localized: "A bin waits on each side, showing what it takes. A shape appears in the middle.")),
            HowToStep(symbol: "hand.draw.fill", title: String(localized: "Sort it"),
                      text: String(localized: "Fling the shape left or right into its bin.")),
            HowToStep(symbol: "arrow.triangle.swap", title: String(localized: "Watch the rules"),
                      text: String(localized: "Later bins sort by colour, then by mixed rules. At higher levels the bins switch often, and glow when they do.")),
        ],
        // ~70 sorts in 60 s (about 0.85 s each), ~65 correct at a mean level near 9: 65 x 10 x 9 = 5850
        refScore: 6000,
        makeView: { AnyView(QuickSortView(session: $0)) },
        art: GameArt(tint: Color(rgb: 0xA86400), ink: .dual(0x7A4600, 0xF7BE5C),
                     backdrop: { QuickSortDepot() }, icon: { QuickSortIcon() })
    )
}

/// Steel and cardboard: neutral on purpose, so no part of the depot looks like a sorting colour.
private enum Depot {
    static let steel = Color.dual(0x5A6270, 0x8B93A1)
    static let belt = Color.dual(0xC9C3BC, 0x35323A)
    static let roller = Color.dual(0xB3ACA5, 0x48444D)
    static let kraft = Color.dual(0xD2B48F, 0x86694D)
    static let tape = Color.dual(0xEBDABF, 0xA98C6C)
}

/// The parcel depot at dawn: a saw-tooth roof, a low sun, chutes at the sides and a loaded belt along the bottom.
private struct QuickSortDepot: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let dark = scheme == .dark
        Canvas { ctx, size in
            let w = size.width, h = size.height, u = min(w, h)
            func tone(_ light: UInt32, _ night: UInt32) -> GraphicsContext.Shading { .color(Color(rgb: dark ? night : light)) }
            func box(_ x: CGFloat, _ y: CGFloat, _ bw: CGFloat, _ bh: CGFloat) -> CGRect { CGRect(x: x, y: y, width: bw, height: bh) }
            let full = Path(box(0, 0, w, h))
            let sky: [Color] = dark ? [Color(rgb: 0x171926), Color(rgb: 0x2A2230), Color(rgb: 0x452F30)]
                                    : [Color(rgb: 0xFFF6E6), Color(rgb: 0xFCEACB), Color(rgb: 0xF8D9AE)]
            ctx.fill(full, with: .linearGradient(Gradient(colors: sky), startPoint: .zero, endPoint: CGPoint(x: 0, y: h * 0.8)))

            // The sun, half up behind the depot floor.
            let floorY = h * 0.8
            for (radius, light, night) in [(0.42, 0xFADDB3, 0x4B3331), (0.28, 0xFCE3BC, 0x553932)] as [(CGFloat, UInt32, UInt32)] {
                let r = u * radius
                ctx.fill(Path(ellipseIn: box(w * 0.5 - r, floorY - r, 2 * r, 2 * r)), with: tone(light, night))
            }

            // Saw-tooth roof with a skylight in every tooth.
            let teeth = max(4, Int(w / (u * 0.25)))
            let tooth = w / CGFloat(teeth)
            let drop = h * 0.075
            for i in 0..<teeth {
                let x = CGFloat(i) * tooth
                var roof = Path()
                roof.addLines([CGPoint(x: x, y: 0), CGPoint(x: x + tooth, y: 0), CGPoint(x: x + tooth, y: drop), CGPoint(x: x, y: drop * 0.35)])
                roof.closeSubpath()
                ctx.fill(roof, with: tone(0xEBCFA3, 0x11121C))
                var pane = Path()
                pane.move(to: CGPoint(x: x + tooth * 0.9, y: drop * 0.12))
                pane.addLine(to: CGPoint(x: x + tooth * 0.9, y: drop * 0.72))
                ctx.stroke(pane, with: tone(0xFFF3DA, 0x5A4038), lineWidth: max(1, tooth * 0.05))
            }

            ctx.fill(Path(box(0, floorY, w, h - floorY)), with: tone(0xEFD6B2, 0x221C24))

            // A chute slides in from each side; it stays close to the edge.
            for side in [CGFloat(0), 1] {
                func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: side == 0 ? x * u : w - x * u, y: y * h) }
                var chute = Path()
                chute.move(to: at(-0.02, 0.5))
                chute.addCurve(to: at(0.24, 0.86), control1: at(0.1, 0.56), control2: at(0.06, 0.8))
                ctx.stroke(chute, with: tone(0xE0C49C, 0x3D3138), lineWidth: u * 0.1)
                ctx.stroke(chute, with: tone(0xEFD9B8, 0x4B3C41), lineWidth: u * 0.075)
                // Slats across the slide.
                ctx.stroke(chute, with: tone(0xE0C49C, 0x3D3138), style: StrokeStyle(lineWidth: u * 0.075, dash: [u * 0.01, u * 0.035]))
            }

            // Belt with rollers and parcels. Parcels stand in two groups and leave the centre empty.
            let beltY = h * 0.92, thick = u * 0.06
            for (x, pw, ph) in [(0.04, 0.17, 0.13), (0.23, 0.11, 0.09), (0.66, 0.12, 0.1), (0.8, 0.16, 0.15)] as [(CGFloat, CGFloat, CGFloat)] {
                let b = box(x * w, beltY - ph * u, pw * u, ph * u)
                ctx.fill(Path(roundedRect: b, cornerRadius: u * 0.008), with: tone(0xE2C294, 0x59443A))
                ctx.fill(Path(box(b.midX - b.width * 0.09, b.minY, b.width * 0.18, b.height)), with: tone(0xEED7B2, 0x634D3D))
            }
            ctx.fill(Path(box(0, beltY, w, thick)), with: tone(0xDCC3A0, 0x3B3239))
            let step = u * 0.09
            for i in 0...Int(w / step) {
                let r = thick * 0.3
                let c = CGPoint(x: (CGFloat(i) + 0.5) * step, y: beltY + thick * 0.5)
                ctx.fill(Path(ellipseIn: box(c.x - r, c.y - r, 2 * r, 2 * r)), with: tone(0xEFDDC2, 0x55474C))
            }
        }
        .clipped()
    }
}

/// A parcel on a belt, with an arrow to each side.
private struct QuickSortIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s = min(size.width, size.height)
            func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
                CGRect(x: x * s, y: y * s, width: w * s, height: h * s)
            }
            let tile = Path(roundedRect: box(0.02, 0.02, 0.96, 0.96), cornerRadius: s * 0.22, style: .continuous)
            ctx.fill(tile, with: .linearGradient(Gradient(colors: [Color(rgb: 0xC97E12), Color(rgb: 0x7E4700)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: s, y: s)))
            ctx.stroke(tile, with: .color(.white.opacity(0.45)), lineWidth: s * 0.025)

            // Parcel: front, darker lid, tape.
            ctx.fill(Path(roundedRect: box(0.3, 0.24, 0.4, 0.4), cornerRadius: s * 0.04), with: .color(Color(rgb: 0xFFE9C4)))
            ctx.fill(Path(box(0.3, 0.35, 0.4, 0.035)), with: .color(Color(rgb: 0xC99A5B)))
            ctx.fill(Path(box(0.455, 0.24, 0.09, 0.22)), with: .color(Color(rgb: 0xB5701A)))

            // Arrows to the two bins.
            for (tip, tail) in [(0.13, 0.215), (0.87, 0.785)] as [(CGFloat, CGFloat)] {
                var arrow = Path()
                arrow.addLines([CGPoint(x: tail * s, y: 0.32 * s), CGPoint(x: tip * s, y: 0.44 * s), CGPoint(x: tail * s, y: 0.56 * s)])
                ctx.stroke(arrow, with: .color(.white), style: StrokeStyle(lineWidth: s * 0.075, lineCap: .round, lineJoin: .round))
            }

            // Belt and rollers.
            ctx.fill(Path(roundedRect: box(0.12, 0.66, 0.76, 0.17), cornerRadius: s * 0.085), with: .color(Color(rgb: 0x2E3340)))
            for x in [CGFloat(0.165), 0.36, 0.555, 0.75] {
                ctx.fill(Path(ellipseIn: box(x, 0.705, 0.08, 0.08)), with: .color(Color(rgb: 0xC5CBD6)))
            }
        }
    }
}

struct QuickSortLogic {
    /// Indices into `Theme.shapes` and `Theme.palette`.
    struct Item: Equatable {
        var shape: Int
        var color: Int
    }

    enum Kind: Equatable { case shape, color, either, both }

    struct Rule: Equatable {
        var kind: Kind
        /// shape / color: the matching bin holds `a`, the other bin holds `b`.
        /// either / both: colour `a`, shape `b`; the other bin holds everything else.
        var a: Int
        var b: Int
        var matchOnLeft: Bool

        func matches(_ i: Item) -> Bool {
            switch kind {
            case .shape: i.shape == a
            case .color: i.color == a
            case .either: i.color == a || i.shape == b
            case .both: i.color == a && i.shape == b
            }
        }

        func goesLeft(_ i: Item) -> Bool { matches(i) == matchOnLeft }

        mutating func swapSides() {
            if kind == .shape || kind == .color { swap(&a, &b) } else { matchOnLeft.toggle() }
        }
    }

    struct Trial {
        var item: Item
        var rule: Rule
        var ruleChanged: Bool
        var goesLeft: Bool
    }

    private(set) var rule: Rule?
    private var remaining = 0

    static func kinds(level: Int) -> [Kind] {
        switch level {
        case ...3: [.shape]
        case 4...6: [.color]
        case 7...9: [.shape, .color]
        case 10...13: [.shape, .color, .either]
        default: [.shape, .color, .either, .both]
        }
    }

    static func shapeCount(level: Int) -> Int { min(3 + level / 3, 8) }
    static func colorCount(level: Int) -> Int { level < 4 ? 1 : min(2 + level / 4, 6) }

    /// Items sorted before the bins change.
    static func blockLength<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Int {
        switch level {
        case ..<10: 12
        case 10...14: Int.random(in: 4...7, using: &rng)
        default: Int.random(in: 3...5, using: &rng)
        }
    }

    static func makeRule<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Rule {
        let kinds = kinds(level: level)
        let kind = kinds[Int.random(in: 0..<kinds.count, using: &rng)]
        let ns = shapeCount(level: level), nc = colorCount(level: level)
        switch kind {
        case .shape:
            let a = Int.random(in: 0..<ns, using: &rng)
            return Rule(kind: kind, a: a, b: other(a, ns, &rng), matchOnLeft: true)
        case .color:
            let a = Int.random(in: 0..<nc, using: &rng)
            return Rule(kind: kind, a: a, b: other(a, nc, &rng), matchOnLeft: true)
        case .either, .both:
            return Rule(kind: kind, a: Int.random(in: 0..<nc, using: &rng), b: Int.random(in: 0..<ns, using: &rng),
                        matchOnLeft: Bool.random(using: &rng))
        }
    }

    /// A value in 0..<n different from x (n >= 2).
    private static func other<R: RandomNumberGenerator>(_ x: Int, _ n: Int, _ rng: inout R) -> Int {
        (x + Int.random(in: 1..<n, using: &rng)) % n
    }

    /// An item that falls in exactly one bin; matching and non-matching items are equally likely.
    static func item<R: RandomNumberGenerator>(for rule: Rule, level: Int, using rng: inout R) -> Item {
        let ns = shapeCount(level: level), nc = colorCount(level: level)
        let a = rule.a, b = rule.b
        switch rule.kind {
        case .shape:
            return Item(shape: Bool.random(using: &rng) ? a : b, color: Int.random(in: 0..<nc, using: &rng))
        case .color:
            return Item(shape: Int.random(in: 0..<ns, using: &rng), color: Bool.random(using: &rng) ? a : b)
        case .either:
            guard Bool.random(using: &rng) else { return Item(shape: other(b, ns, &rng), color: other(a, nc, &rng)) }
            switch Int.random(in: 0..<3, using: &rng) {
            case 0: return Item(shape: other(b, ns, &rng), color: a)
            case 1: return Item(shape: b, color: other(a, nc, &rng))
            default: return Item(shape: b, color: a)
            }
        case .both:
            if Bool.random(using: &rng) { return Item(shape: b, color: a) }
            switch Int.random(in: 0..<3, using: &rng) {
            case 0: return Item(shape: other(b, ns, &rng), color: a)
            case 1: return Item(shape: b, color: other(a, nc, &rng))
            default: return Item(shape: other(b, ns, &rng), color: other(a, nc, &rng))
            }
        }
    }

    mutating func next<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Trial {
        var changed = false
        let kinds = Self.kinds(level: level)
        if rule == nil || remaining <= 0 || !kinds.contains(rule!.kind) {
            var r = Self.makeRule(level: level, using: &rng)
            if let old = rule {
                changed = true
                if level >= 10, kinds.contains(old.kind), Bool.random(using: &rng) {
                    r = old
                    r.swapSides()
                } else if r == old {
                    r.swapSides()
                }
            }
            rule = r
            remaining = Self.blockLength(level: level, using: &rng)
        }
        remaining -= 1
        let r = rule!
        let item = Self.item(for: r, level: level, using: &rng)
        return Trial(item: item, rule: r, ruleChanged: changed, goesLeft: r.goesLeft(item))
    }
}

struct QuickSortView: View {
    let session: GameSession
    @State private var logic = QuickSortLogic()
    @State private var rng = SystemRandomNumberGenerator()
    @State private var trial: QuickSortLogic.Trial?
    @State private var ready = false
    @State private var trialID = 0
    @State private var dealtAt: TimeInterval = 0
    /// Bumped when a fling is ignored, so the card snaps back instead of staying off-screen.
    @State private var resets = 0

    private var cue: Bool { trial?.ruleChanged == true }

    var body: some View {
        VStack(spacing: 16) {
            Text(cue ? "New rules!" : "Fling the shape into its bin")
                .font(Theme.body(16).weight(cue ? .heavy : .semibold))
                .foregroundStyle(cue ? Color.white : Color.primary)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(cue ? AnyShapeStyle(Theme.gradient(GameInfo.quickSort.tint)) : AnyShapeStyle(Theme.card),
                            in: Capsule())
                .overlay(Capsule().strokeBorder(cue ? Color.white.opacity(0.22) : GameInfo.quickSort.ink.opacity(0.35), lineWidth: 1))
            ZStack {
                QuickSortBelt()
                // The bins sit at the side the card is flung toward.
                if let rule = trial?.rule {
                    HStack(spacing: 0) {
                        QuickSortBin(rule: rule, matching: rule.matchOnLeft, highlight: cue)
                        Spacer(minLength: 0)
                        QuickSortBin(rule: rule, matching: !rule.matchOnLeft, highlight: cue)
                    }
                    .scaleEffect(cue && !ready ? 1.05 : 1)
                    .animation(Theme.motion(.snappy(duration: 0.2)), value: ready)
                }
                SwipeSurface(tint: GameInfo.quickSort.tint, isEnabled: ready, id: [trialID, resets],
                             onSwipe: { answer(left: $0 == .left) }) {
                    if ready, let item = trial?.item {
                        let hue = Theme.palette[item.color]
                        Image(systemName: Theme.shapes[item.shape])
                            .font(.system(size: 76))
                            .foregroundStyle(Theme.gradient(hue))
                            .colorMark(item.color, on: 76)
                            .shadow(color: hue.deep.opacity(0.35), radius: 4, y: 3)
                            .frame(width: 130, height: 130)
                            .background { QuickSortParcel() }
                            .id(trialID)
                            .transition(.asymmetric(insertion: .scale(scale: 0.9).combined(with: .opacity), removal: .opacity))
                    }
                }
                .accessibilityIdentifier("swipe.surface")
            }
        }
        .padding(16)
        .onAppear { if trial == nil { deal() } }
        .task(id: trialID) {
            guard !ready else { return }
            if await session.sleep(0.3) { withAnimation(Theme.motion(.snappy(duration: 0.15))) { ready = true } }
        }
    }

    private func deal() {
        let t = logic.next(level: session.level, using: &rng)
        withAnimation(Theme.motion(.spring(duration: 0.15, bounce: 0.35))) {
            trial = t
            ready = !t.ruleChanged
            trialID += 1
        }
        dealtAt = session.elapsed
    }

    private func answer(left: Bool) {
        // A second answer straight after a deal was meant for the item before it.
        guard ready, let trial, session.elapsed - dealtAt >= 0.15 else { resets += 1; return }
        if left == trial.goesLeft { session.correct() } else { session.wrong() }
        deal()
    }
}

/// The belt that carries parcels between the two bins, edge to edge.
private struct QuickSortBelt: View {
    var body: some View {
        Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Depot.belt))
            var seams = Path()
            for x in stride(from: CGFloat(12), to: size.width, by: 24) {
                seams.move(to: CGPoint(x: x, y: 10))
                seams.addLine(to: CGPoint(x: x, y: size.height - 10))
            }
            ctx.stroke(seams, with: .color(Depot.roller), lineWidth: 2)
            for y in [CGFloat(0), size.height - 6] {
                ctx.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 6)), with: .color(Depot.steel))
            }
        }
        .frame(height: 164)
        // The iPad board is at most 560 points wide in a window that can be about 1100 board points wide.
        .padding(.horizontal, stageIsPad ? -500 : -16)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// A taped cardboard box with a plain label, so the shape on it always sits on the card colour.
private struct QuickSortParcel: View {
    var body: some View {
        let s = RoundedRectangle(cornerRadius: 14, style: .continuous)
        s.fill(Depot.kraft)
            .overlay(Rectangle().fill(Depot.tape).frame(width: 28))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Theme.card).padding(8))
            .overlay(s.strokeBorder(Color.black.opacity(0.16), lineWidth: 1))
            .shadow(color: .black.opacity(0.16), radius: 10, y: 6)
    }
}

private struct QuickSortBin: View {
    let rule: QuickSortLogic.Rule
    let matching: Bool
    let highlight: Bool

    var body: some View {
        let tint = GameInfo.quickSort.tint
        VStack(spacing: 6) { content }
            .padding(8)
            .frame(width: 104)
            .frame(minHeight: 220)
            .background {
                // A chute mouth: a plain panel between two roller bars. The bars and frame turn amber when the rules change.
                Theme.shape.fill(Theme.card)
                    .overlay(tint.opacity(highlight ? 0.16 : 0))
                    .overlay(alignment: .top) { rollers }
                    .overlay(alignment: .bottom) { rollers }
                    .clipShape(Theme.shape)
                    .shadow(color: highlight ? tint.opacity(0.35) : .black.opacity(0.12), radius: 10, y: 4)
            }
            .overlay(Theme.shape.strokeBorder(highlight ? tint : Depot.steel, lineWidth: highlight ? 4 : 2))
    }

    private var rollers: some View {
        HStack(spacing: 6) {
            ForEach(0..<4, id: \.self) { _ in Capsule().fill(.white.opacity(0.55)).frame(width: 12, height: 4) }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 16)
        .background(highlight ? GameInfo.quickSort.tint : Depot.steel)
    }

    @ViewBuilder private var content: some View {
        switch (rule.kind, matching) {
        case (.shape, _):
            shape(matching ? rule.a : rule.b, size: 56)
        case (.color, _):
            chip(matching ? rule.a : rule.b)
        case (.either, true), (.both, true):
            chip(rule.a)
            Text(rule.kind == .either ? "or" : "and")
                .font(Theme.body(15))
                .foregroundStyle(.secondary)
            shape(rule.b, size: 36)
        default:
            Text("Anything else")
                .font(Theme.body(17).weight(.bold))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    private func shape(_ i: Int, size: CGFloat) -> some View {
        Image(systemName: Theme.shapes[i])
            .font(.system(size: size))
            .foregroundStyle(.primary)
            .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
    }

    private func chip(_ i: Int) -> some View {
        VStack(spacing: 4) {
            ColorMark(color: i, size: 24)
            Text(Theme.paletteNames[i])
                .font(Theme.body(15).weight(.heavy))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.18), radius: 1, y: 1)
            .padding(.horizontal, 8)
            .padding(.vertical, 8)
            .background(Theme.gradient(Theme.palette[i]), in: Capsule())
            .overlay(Capsule().strokeBorder(.white.opacity(0.22), lineWidth: 1))
            .shadow(color: Theme.palette[i].opacity(0.35), radius: 4, y: 2)
    }
}
