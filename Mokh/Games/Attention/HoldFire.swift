import SwiftUI

// Hold Fire - attention. Paradigm: go/no-go (response inhibition).

extension GameInfo {
    static let holdFire = GameInfo(
        id: "holdFire",
        name: String(localized: "Hair Trigger"),
        area: .attention,
        tagline: String(localized: "Tap fast. Hold fire on the exceptions."),
        symbol: "hand.raised.fill",
        howTo: [
            HowToStep(symbol: "hand.tap.fill", title: String(localized: "Tap to fire"),
                      text: String(localized: "Shapes pop up one at a time. Tap anywhere before each one vanishes.")),
            HowToStep(symbol: "hand.raised.fill", title: String(localized: "Hold on the exception"),
                      text: String(localized: "The rule at the top names what to let pass. When one shows up, do nothing.")),
            HowToStep(symbol: "arrow.triangle.2.circlepath", title: String(localized: "Watch the rule"),
                      text: String(localized: "It speeds up, throws in look-alikes and two-part rules, and the rule can switch. A new rule shows at the top.")),
        ],
        refScore: 7600, // ~83 trials of ~0.72 s, ~76 correct at a mean level of ~10: 76 x 10 x 10
        makeView: { AnyView(HoldFireView(session: $0)) },
        art: GameArt(tint: Color(rgb: 0x54786A), ink: .dual(0x223F35, 0xC8E6D8),
                     backdrop: { LighthouseBackdrop() }, icon: { LighthouseIcon() })
    )
}

// MARK: - World: a lighthouse in fog

/// A stubby lighthouse in two stacked drums with a bell-shaped hood. `base` is the middle of its foot, `tall` its height.
private func drawLighthouse(_ ctx: GraphicsContext, base: CGPoint, tall: CGFloat,
                            wall: Color, shade: Color, trim: Color, lamp: Color) {
    func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: base.x + x * tall, y: base.y - y * tall) }
    func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat, _ color: Color) {
        let rect = CGRect(origin: at(x, y + h), size: CGSize(width: w * tall, height: h * tall))
        ctx.fill(Path(roundedRect: rect, cornerRadius: r * tall), with: .color(color))
    }
    let drums: [(low: CGFloat, high: CGFloat, foot: CGFloat, top: CGFloat)] = [(0, 0.4, 0.2, 0.165), (0.4, 0.7, 0.125, 0.105)]
    for d in drums {
        var face = Path(), side = Path()
        face.addLines([at(-d.foot, d.low), at(-d.top, d.high), at(d.top, d.high), at(d.foot, d.low)])
        side.addLines([at(0.25 * d.foot, d.low), at(0.25 * d.top, d.high), at(d.top, d.high), at(d.foot, d.low)])
        ctx.fill(face, with: .color(wall))
        ctx.fill(side, with: .color(shade))
    }
    box(-0.19, 0.38, 0.38, 0.045, 0.01, trim)
    box(-0.055, 0, 0.11, 0.17, 0.05, trim)
    box(-0.025, 0.52, 0.05, 0.1, 0.025, trim)
    box(-0.085, 0.73, 0.17, 0.15, 0, lamp)
    box(-0.16, 0.69, 0.32, 0.045, 0.01, trim)
    var hood = Path()
    hood.move(to: at(-0.14, 0.87))
    hood.addCurve(to: at(0, 1), control1: at(-0.07, 0.89), control2: at(-0.09, 0.99))
    hood.addCurve(to: at(0.14, 0.87), control1: at(0.09, 0.99), control2: at(0.07, 0.89))
    ctx.fill(hood, with: .color(trim))
}

/// Tall cliffs either side of a grey-green inlet, a lighthouse on the right one, banks of fog across their feet.
/// The beam is a still, pale wedge. Everything is sized by the short side and pinned to an edge.
private struct LighthouseBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        LinearGradient(colors: [tone(0xEEF1EF, 0x101514), tone(0xD6DEDA, 0x202B28)], startPoint: .top, endPoint: .bottom)
            .overlay { Canvas { ctx, size in draw(ctx, size) } }
    }

    private func tone(_ light: UInt32, _ dark: UInt32) -> Color { Color(rgb: scheme == .dark ? dark : light) }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height, u = min(w, h)
        let fog = tone(0xEDF1EF, 0x53645E), glow = tone(0xFFFAE3, 0x515B4B)
        let rock = tone(0xA4B5AD, 0x31403B), face = tone(0xB7C5BE, 0x3C4C47), crack = tone(0x93A69D, 0x26322E)
        let far = tone(0xC8D3CE, 0x26312E), turf = tone(0x8FAC9C, 0x4B6659)

        /// A cliff from its edge of the screen inwards: `side` is 1 on the left and -1 on the right.
        func cliff(_ side: CGFloat, _ outline: [(x: CGFloat, y: CGFloat)], _ color: Color) {
            let edge: CGFloat = side > 0 ? 0 : w
            var mass = Path()
            mass.move(to: CGPoint(x: edge, y: h))
            for p in outline { mass.addLine(to: CGPoint(x: edge + side * p.x * u, y: h - p.y * u)) }
            mass.closeSubpath()
            ctx.fill(mass, with: .color(color))
        }
        /// A bank of fog: a lumpy top edge that dissolves downwards, gone before the lumps close again.
        func bank(_ x: CGFloat, _ y: CGFloat, _ lumps: [CGFloat]) {
            var cloud = Path()
            var left: CGFloat = x
            for r in lumps {
                cloud.addEllipse(in: CGRect(x: left, y: y - 0.5 * r * u, width: 2.6 * r * u, height: 2 * r * u))
                left += 1.7 * r * u
            }
            let depth: CGFloat = 1.3 * (lumps.min() ?? 0) * u
            ctx.fill(cloud, with: .linearGradient(Gradient(colors: [fog, fog.opacity(0)]),
                                                  startPoint: CGPoint(x: 0, y: y - 0.02 * u), endPoint: CGPoint(x: 0, y: y + depth)))
        }

        // The still beam, fading out before it reaches the far side, and the glow at the lamp.
        let foot = CGPoint(x: w - 0.078 * u, y: h - 0.47 * u), tall: CGFloat = 0.33 * u
        let lamp = CGPoint(x: foot.x, y: foot.y - 0.8 * tall)
        var beam = Path()
        beam.addLines([lamp, CGPoint(x: lamp.x - 0.95 * u, y: lamp.y - 0.27 * u), CGPoint(x: lamp.x - 0.95 * u, y: lamp.y - 0.02 * u)])
        ctx.fill(beam, with: .linearGradient(Gradient(colors: [glow, glow.opacity(0)]), startPoint: lamp,
                                             endPoint: CGPoint(x: lamp.x - 0.9 * u, y: lamp.y - 0.14 * u)))
        ctx.fill(Path(ellipseIn: CGRect(x: lamp.x - 0.14 * u, y: lamp.y - 0.14 * u, width: 0.28 * u, height: 0.28 * u)),
                 with: .radialGradient(Gradient(colors: [glow, glow.opacity(0)]), center: lamp, startRadius: 0, endRadius: 0.14 * u))

        // Headlands lost in the fog, then the sea with a few slow swells.
        cliff(1, [(0, 0.52), (0.26, 0.5), (0.31, 0.38), (0.36, 0.36), (0.42, 0.2)], far)
        cliff(-1, [(0, 0.4), (0.4, 0.38), (0.43, 0.29), (0.49, 0.27), (0.52, 0.2)], far)
        ctx.fill(Path(CGRect(x: 0, y: h - 0.24 * u, width: w, height: 0.24 * u)),
                 with: .linearGradient(Gradient(colors: [tone(0xC3D0CA, 0x2B3935), tone(0x9DB5AB, 0x35493F)]),
                                       startPoint: CGPoint(x: 0, y: h - 0.24 * u), endPoint: CGPoint(x: 0, y: h)))
        var swell = Path()
        for (x, y, half) in [(0.43, 0.185, 0.07), (0.57, 0.15, 0.09), (0.42, 0.105, 0.1), (0.6, 0.06, 0.12)] as [(CGFloat, CGFloat, CGFloat)] {
            swell.move(to: CGPoint(x: x * w - half * u, y: h - y * u))
            swell.addQuadCurve(to: CGPoint(x: x * w + half * u, y: h - y * u), control: CGPoint(x: x * w, y: h - (y + 0.022) * u))
        }
        ctx.stroke(swell, with: .color(tone(0xDCE6E1, 0x506860)), style: StrokeStyle(lineWidth: 0.007 * u, lineCap: .round))

        // The near cliffs: a dark mass, a paler sheer face, cracks and a strip of turf on top.
        cliff(1, [(0, 0.74), (0.08, 0.73), (0.12, 0.6), (0.17, 0.58), (0.2, 0.33), (0.26, 0.3), (0.31, 0)], rock)
        cliff(1, [(0, 0.71), (0.05, 0.7), (0.07, 0.52), (0.13, 0.5), (0.15, 0.24), (0.2, 0.2), (0.22, 0)], face)
        cliff(1, [(0, 0.755), (0.085, 0.74), (0.09, 0.715), (0, 0.725)], turf)
        cliff(-1, [(0, 0.47), (0.29, 0.47), (0.31, 0.32), (0.36, 0.3), (0.38, 0.12), (0.42, 0)], rock)
        cliff(-1, [(0, 0.44), (0.2, 0.44), (0.23, 0.27), (0.28, 0.25), (0.31, 0)], face)
        cliff(-1, [(0, 0.485), (0.29, 0.48), (0.3, 0.45), (0.2, 0.455), (0, 0.445)], turf)
        var cracks = Path()
        for (x, top, low) in [(0.03, 0.6, 0.38), (0.09, 0.42, 0.2), (0.045, 0.3, 0.1)] as [(CGFloat, CGFloat, CGFloat)] {
            cracks.addLines([CGPoint(x: x * u, y: h - top * u), CGPoint(x: (x + 0.012) * u, y: h - low * u)])
        }
        for (x, top, low) in [(0.06, 0.4, 0.22), (0.15, 0.36, 0.1), (0.24, 0.2, 0.06)] as [(CGFloat, CGFloat, CGFloat)] {
            cracks.addLines([CGPoint(x: w - x * u, y: h - top * u), CGPoint(x: w - (x + 0.012) * u, y: h - low * u)])
        }
        ctx.stroke(cracks, with: .color(crack), style: StrokeStyle(lineWidth: 0.007 * u, lineCap: .round))

        drawLighthouse(ctx, base: foot, tall: tall, wall: tone(0xF8F6EF, 0x8D9C95), shade: tone(0xDDE1DB, 0x74847D),
                       trim: tone(0x5E7F72, 0x3A5148), lamp: tone(0xF6DD94, 0xF0DA9A))

        // Fog in front: across the foot of each cliff and out over the water.
        let veil = CGRect(x: 0, y: h - 0.38 * u, width: w, height: 0.3 * u)
        ctx.fill(Path(veil), with: .linearGradient(Gradient(colors: [fog.opacity(0), fog.opacity(0.75), fog.opacity(0)]),
                                                   startPoint: CGPoint(x: 0, y: veil.minY), endPoint: CGPoint(x: 0, y: veil.maxY)))
        bank(-0.08 * u, h - 0.2 * u, [0.07, 0.09, 0.075, 0.06])
        bank(w - 0.5 * u, h - 0.12 * u, [0.055, 0.07, 0.09, 0.08])
        bank(-0.09 * u, h - 0.53 * u, [0.05, 0.06, 0.045])
    }
}

/// The lighthouse above a bank of fog, its lamp throwing one pale beam.
private struct LighthouseIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s: CGFloat = min(size.width, size.height)
            let tile = Path(roundedRect: CGRect(x: 0, y: 0, width: s, height: s), cornerRadius: 0.24 * s, style: .continuous)
            ctx.fill(tile, with: .linearGradient(Gradient(colors: [Color(rgb: 0x6F9686), Color(rgb: 0x2F5044)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: 0, y: s)))
            var scene = ctx
            scene.clip(to: tile)
            let lamp = CGPoint(x: 0.64 * s, y: 0.28 * s)
            var beam = Path()
            beam.addLines([lamp, CGPoint(x: -0.05 * s, y: 0.1 * s), CGPoint(x: -0.05 * s, y: 0.56 * s)])
            scene.fill(beam, with: .linearGradient(Gradient(colors: [Color(rgb: 0xFFEDB0), Color(rgb: 0xFFEDB0).opacity(0.25)]),
                                                   startPoint: lamp, endPoint: CGPoint(x: 0, y: 0.33 * s)))
            drawLighthouse(scene, base: CGPoint(x: 0.64 * s, y: 0.9 * s), tall: 0.8 * s, wall: Color(rgb: 0xFCFAF3),
                           shade: Color(rgb: 0xD5DDD6), trim: Color(rgb: 0x1F3A31), lamp: Color(rgb: 0xFFD873))
            for (x, y, r) in [(0.1, 0.93, 0.17), (0.36, 0.98, 0.17), (0.62, 0.97, 0.13), (0.88, 0.94, 0.16)] as [(CGFloat, CGFloat, CGFloat)] {
                scene.fill(Path(ellipseIn: CGRect(x: (x - 1.2 * r) * s, y: (y - r) * s, width: 2.4 * r * s, height: 2 * r * s)),
                           with: .color(Color(rgb: 0xC9D9D1)))
            }
        }
    }
}

struct HoldFireLogic {
    struct Item: Equatable {
        var shape: Int
        var color: Int
    }

    /// The no-go set: items matching the rule must not be tapped.
    enum Rule: Equatable {
        case color(Int)
        case shape(Int)
        case both(shape: Int, color: Int)

        var isConjunction: Bool { if case .both = self { true } else { false } }

        func isNoGo(_ item: Item) -> Bool {
            switch self {
            case .color(let c): item.color == c
            case .shape(let s): item.shape == s
            case .both(let s, let c): item.shape == s && item.color == c
            }
        }

        /// What to leave alone, as one whole phrase from the tables below.
        var text: String {
            switch self {
            case .color(let c): String(localized: HoldFireLogic.colorRules[c])
            case .shape(let s): String(localized: HoldFireLogic.shapeRules[s])
            case .both(let s, let c): String(localized: HoldFireLogic.bothRules[s][c])
            }
        }
    }

    struct Trial {
        var item: Item
        var isGo: Bool
        var rule: Rule
        /// True when this trial starts a new rule (not for the very first rule).
        var ruleChanged: Bool
    }

    static let shapes = ["circle.fill", "square.fill", "triangle.fill", "diamond.fill",
                         "hexagon.fill", "star.fill", "seal.fill", "pentagon.fill"]
    /// Whole phrases, never built from parts: colour words change with the noun and move around it in other languages.
    /// Each stands alone under "Tap everything except:". Colours are indexed like `Theme.palette`, shapes like `shapes`.
    static let colorRules: [LocalizedStringResource] = [
        "anything red", "anything blue", "anything yellow", "anything green", "anything purple", "anything orange"]
    static let shapeRules: [LocalizedStringResource] = [
        "all circles", "all squares", "all triangles", "all diamonds", "all hexagons", "all stars", "all badges", "all pentagons"]
    static let bothRules: [[LocalizedStringResource]] = [
        ["red circles", "blue circles", "yellow circles", "green circles", "purple circles", "orange circles"],
        ["red squares", "blue squares", "yellow squares", "green squares", "purple squares", "orange squares"],
        ["red triangles", "blue triangles", "yellow triangles", "green triangles", "purple triangles", "orange triangles"],
        ["red diamonds", "blue diamonds", "yellow diamonds", "green diamonds", "purple diamonds", "orange diamonds"],
        ["red hexagons", "blue hexagons", "yellow hexagons", "green hexagons", "purple hexagons", "orange hexagons"],
        ["red stars", "blue stars", "yellow stars", "green stars", "purple stars", "orange stars"],
        ["red badges", "blue badges", "yellow badges", "green badges", "purple badges", "orange badges"],
        ["red pentagons", "blue pentagons", "yellow pentagons", "green pentagons", "purple pentagons", "orange pentagons"],
    ]
    /// Nearest-looking other shape: circle-badge, square-diamond, triangle-star, hexagon-pentagon.
    static let lookalikeShape = [6, 3, 5, 1, 7, 2, 0, 4]
    /// Nearest-looking other colour, indexed like `Theme.palette`.
    static let lookalikeColor = [5, 4, 5, 1, 1, 0]
    static let goShare = 0.75

    /// 1.1 s at level 1 down to 0.45 s at level 20.
    static func window(level: Int) -> TimeInterval { 1.1 - 0.65 * Double(min(max(level, 1), 20) - 1) / 19 }
    static func lookalikeChance(level: Int) -> Double { level < 3 ? 0 : min(0.6, 0.04 * Double(level)) }
    static func conjunction(level: Int) -> Bool { level >= 7 }
    static func switching(level: Int) -> Bool { level >= 10 }

    private(set) var rule: Rule?
    private var untilChange = 0

    mutating func next<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Trial {
        let wantsBoth = Self.conjunction(level: level)
        var changed = false
        if rule == nil || rule?.isConjunction != wantsBoth || (Self.switching(level: level) && untilChange <= 0) {
            let old = rule
            var r: Rule
            repeat { r = Self.makeRule(conjunction: wantsBoth, using: &rng) } while r == old
            rule = r
            changed = old != nil
            untilChange = Int.random(in: 8...14, using: &rng)
        }
        untilChange -= 1
        let rule = self.rule!
        let isGo = Double.random(in: 0..<1, using: &rng) < Self.goShare
        let item = isGo ? Self.goItem(for: rule, level: level, using: &rng) : Self.noGoItem(for: rule, using: &rng)
        return Trial(item: item, isGo: isGo, rule: rule, ruleChanged: changed)
    }

    static func makeRule<R: RandomNumberGenerator>(conjunction: Bool, using rng: inout R) -> Rule {
        let s = Int.random(in: 0..<shapes.count, using: &rng)
        let c = Int.random(in: 0..<Theme.palette.count, using: &rng)
        if conjunction { return .both(shape: s, color: c) }
        return Bool.random(using: &rng) ? .color(c) : .shape(s)
    }

    static func randomItem<R: RandomNumberGenerator>(using rng: inout R) -> Item {
        Item(shape: Int.random(in: 0..<shapes.count, using: &rng),
             color: Int.random(in: 0..<Theme.palette.count, using: &rng))
    }

    static func noGoItem<R: RandomNumberGenerator>(for rule: Rule, using rng: inout R) -> Item {
        var item = randomItem(using: &rng)
        switch rule {
        case .color(let c): item.color = c
        case .shape(let s): item.shape = s
        case .both(let s, let c): item = Item(shape: s, color: c)
        }
        return item
    }

    /// A go item; with a level-dependent chance it is a look-alike of the no-go set.
    static func goItem<R: RandomNumberGenerator>(for rule: Rule, level: Int, using rng: inout R) -> Item {
        let lookalike = Double.random(in: 0..<1, using: &rng) < lookalikeChance(level: level)
        var item: Item
        repeat {
            item = randomItem(using: &rng)
            guard lookalike else { continue }
            switch rule {
            case .color(let c): item.color = lookalikeColor[c]
            case .shape(let s): item.shape = lookalikeShape[s]
            case .both(let s, let c):
                // Shares exactly one feature with the no-go item.
                if Bool.random(using: &rng) { item.shape = s } else { item.color = c }
            }
        } while rule.isNoGo(item)
        return item
    }
}

struct HoldFireView: View {
    let session: GameSession
    @State private var logic = HoldFireLogic()
    @State private var rng = SystemRandomNumberGenerator()
    @State private var rule: HoldFireLogic.Rule?
    @State private var trial: HoldFireLogic.Trial?
    @State private var window: TimeInterval = 1.1
    @State private var newRule = false
    @State private var ruleCount = 0
    @State private var shown = 0
    @State private var serial = 0
    @State private var touchStart: CGPoint?

    var body: some View {
        VStack(spacing: 16) {
            ruleBanner
            ZStack {
                if let trial {
                    let c = Theme.palette[trial.item.color]
                    Image(systemName: HoldFireLogic.shapes[trial.item.shape])
                        .font(.system(size: 130))
                        .foregroundStyle(Theme.gradient(c))
                        .colorMark(trial.item.color, on: 130)
                        .shadow(color: c.deep.opacity(0.35), radius: 8, y: 5)
                        // A soft pool of its own colour underneath. A radial gradient, not a blur.
                        .background {
                            Circle()
                                .fill(RadialGradient(colors: [c.opacity(0.22), .clear], center: .center,
                                                     startRadius: 0, endRadius: 130))
                                .frame(width: 260, height: 260)
                        }
                        .id(shown)
                        .transition(.scale(scale: 0.9).combined(with: .opacity))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background { LanternPane().frame(maxWidth: 266, maxHeight: 300) }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Tap area")
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("answer.tap")
            Text("Tap anywhere")
                .font(Theme.body(15))
                .foregroundStyle(GameInfo.holdFire.ink)
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
                .background(Theme.card, in: Capsule())
                .overlay(Capsule().strokeBorder(GameInfo.holdFire.tint.opacity(0.4), lineWidth: 1))
        }
        .padding(16)
        .contentShape(Rectangle())
        // Fires on touch down, so reaction time is not padded by the lift.
        .gesture(DragGesture(minimumDistance: 0).onChanged { v in
            guard v.startLocation != touchStart else { return }
            touchStart = v.startLocation
            tap()
        }.onEnded { _ in touchStart = nil })
        .sensoryFeedback(.warning, trigger: ruleCount)
        .task(id: serial) { await step() }
    }

    /// The clear pane of the lantern room that the shapes light up in. Its glass is the app's plain background,
    /// so every colour keeps the contrast it was picked for, whatever the scene behind.
    private struct LanternPane: View {
        var body: some View {
            let pane = RoundedRectangle(cornerRadius: 30, style: .continuous)
            pane.fill(Theme.background)
                .strokeBorder(GameInfo.holdFire.tint, lineWidth: 5)
                .overlay(pane.inset(by: 9).strokeBorder(GameInfo.holdFire.tint.opacity(0.3), lineWidth: 1.5))
        }
    }

    private var ruleBanner: some View {
        HStack(spacing: 14) {
            if let rule {
                ruleIcon(rule)
                    .font(.system(size: 26, weight: .semibold))
                    .shadow(color: .black.opacity(0.15), radius: 1.5, y: 1)
                    .frame(width: 48, height: 48)
                    .background(Color.primary.opacity(0.06), in: Circle())
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(newRule ? "NEW RULE - tap everything except:" : "Tap everything except:")
                    .font(Theme.text(.footnote, .heavy))
                    .foregroundStyle(newRule ? GameInfo.holdFire.ink : .primary.opacity(0.75))
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                Text(rule?.text ?? " ")
                    .font(Theme.title(26))
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .card()
        .overlay {
            Theme.shape.strokeBorder(GameInfo.holdFire.tint, lineWidth: newRule ? 5 : 1)
        }
        // A new rule glows in the colour of the world. The glow sits on the card shape only, so it never smudges the words.
        .background(Theme.shape.fill(Theme.card).shadow(color: GameInfo.holdFire.tint.opacity(newRule ? 0.7 : 0), radius: 12, y: 4))
        .scaleEffect(newRule ? 1.04 : 1)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("holdFire.rule")
    }

    @ViewBuilder private func ruleIcon(_ rule: HoldFireLogic.Rule) -> some View {
        switch rule {
        case .color(let c):
            Image(systemName: "paintbrush.pointed.fill").foregroundStyle(Theme.gradient(Theme.palette[c])).colorMark(c, on: 44)
        case .shape(let s):
            Image(systemName: HoldFireLogic.shapes[s]).foregroundStyle(Theme.gradient(Color(.systemGray)))
        case .both(let s, let c):
            Image(systemName: HoldFireLogic.shapes[s]).foregroundStyle(Theme.gradient(Theme.palette[c])).colorMark(c, on: 44)
        }
    }

    private func tap() {
        guard let trial else { return }
        if trial.isGo { session.correct() } else { session.wrong() }
        clear()
    }

    private func clear() {
        withAnimation(Theme.motion(.snappy(duration: 0.08))) { trial = nil }
        serial += 1
    }

    private func step() async {
        if let trial {
            let s = serial
            guard await session.sleep(window), serial == s else { return }
            // No tap in time: a miss on go, a correct hold on no-go.
            if trial.isGo { session.wrong() } else { session.correct() }
            clear()
            return
        }
        guard await session.sleep(0.2) else { return }
        let level = session.level
        let t = logic.next(level: level, using: &rng)
        // The first rule is announced too, before item 1 appears.
        if t.ruleChanged || rule == nil {
            withAnimation(Theme.motion(.snappy)) {
                rule = t.rule
                newRule = true
            }
            ruleCount += 1
            guard await session.sleep(1.0) else { return }
        }
        rule = t.rule
        window = HoldFireLogic.window(level: level)
        withAnimation(Theme.motion(.snappy(duration: 0.1))) {
            newRule = false
            trial = t
            shown += 1
        }
        serial += 1
    }
}
