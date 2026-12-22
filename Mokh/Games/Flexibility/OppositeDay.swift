import SwiftUI

// Opposite Day - flexibility. Paradigm: cued pro/anti responses with spatial (Simon) conflict.

extension GameInfo {
    static let oppositeDay = GameInfo(
        id: "oppositeDay",
        name: String(localized: "Contrarian"),
        area: .flexibility,
        tagline: String(localized: "Follow the arrow, or swipe against it."),
        symbol: "arrow.uturn.left.circle.fill",
        howTo: [
            HowToStep(symbol: "arrow.right.circle.fill", title: String(localized: "Green: follow"),
                      text: String(localized: "Solid green arrow marked FOLLOW: swipe anywhere, the way it points.")),
            HowToStep(symbol: "arrow.left.circle", title: String(localized: "Red: opposite"),
                      text: String(localized: "Outlined red arrow marked OPPOSITE: swipe the other way.")),
            HowToStep(symbol: "arrow.down.square.fill", title: String(localized: "Blue: where it sits"),
                      text: String(localized: "Later you swipe up and down too, and the arrow drifts off centre. Blue square arrow marked WHERE IT SITS: swipe towards its spot, not where it points.")),
            HowToStep(symbol: "timer", title: String(localized: "Be quick"),
                      text: String(localized: "Swipe before the bar runs out. It shrinks as you climb.")),
        ],
        // ~58 correct at ~0.9 s each with ~4 slips or timeouts, level peaks near 15: average level ~8 -> 58 x 10 x 8 = 4640
        refScore: 4400,
        makeView: { AnyView(OppositeDayView(session: $0)) },
        art: GameArt(tint: Color(rgb: 0x7269B5), ink: .dual(0x403A78, 0xD3D0F8),
                     backdrop: { MirrorLakeBackdrop() }, icon: { MirrorLakeIcon() })
    )
}

// MARK: - World: a mirror lake

/// A still lake at first light: worn, snow-topped mountains and round trees at both sides, repeated upside down in the water.
/// Every summit is a broad dome and both sides weigh the same, so nothing in the scene points anywhere.
private struct MirrorLakeBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        LinearGradient(colors: [tone(0xF3F2FB, 0x14131F), tone(0xDDDAF2, 0x232138)], startPoint: .top, endPoint: .bottom)
            .overlay { Canvas { ctx, size in draw(ctx, size) } }
    }

    private func tone(_ light: UInt32, _ dark: UInt32) -> Color { Color(rgb: scheme == .dark ? dark : light) }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height, u = min(w, h)
        let shore: CGFloat = h - 0.32 * u
        let water = tone(0xD6D3EE, 0x1D1B30), glint = tone(0xEDEBF9, 0x4C4875)
        // Land above the shore, and the same path flipped below it in a colour closer to the water.
        let flip = CGAffineTransform(a: 1, b: 0, c: 0, d: -0.9, tx: 0, ty: 1.9 * shore)
        func twice(_ path: Path, _ land: Color, _ echo: Color) {
            ctx.fill(path, with: .color(land))
            ctx.fill(path.applying(flip), with: .color(echo))
        }
        func hump(_ x: CGFloat, _ half: CGFloat, _ height: CGFloat) -> Path {
            let top: CGFloat = shore - height * u, side: CGFloat = half * u
            var p = Path()
            p.move(to: CGPoint(x: x - side, y: shore))
            p.addCurve(to: CGPoint(x: x, y: top), control1: CGPoint(x: x - 0.55 * side, y: shore),
                       control2: CGPoint(x: x - 0.45 * side, y: top))
            p.addCurve(to: CGPoint(x: x + side, y: shore), control1: CGPoint(x: x + 0.45 * side, y: top),
                       control2: CGPoint(x: x + 0.55 * side, y: shore))
            p.closeSubpath()
            return p
        }
        ctx.fill(Path(CGRect(x: 0, y: shore, width: w, height: h - shore)), with: .color(water))

        // A low far range right across, then a tall mountain with a snowy top near each side.
        for x in [CGFloat(0.2), 0.5, 0.8] {
            twice(hump(x * w, 0.42, 0.1), tone(0xDAD7F0, 0x2B2944), tone(0xCDC9E9, 0x24223A))
        }
        for (x, height) in [(CGFloat(0.08) * u, CGFloat(0.31)), (w - 0.1 * u, 0.29)] {
            let mountain = hump(x, 0.36, height)
            twice(mountain, tone(0xC3BFE3, 0x3B3860), tone(0xBCB7DE, 0x2F2C4C))
            var cap = Path()
            cap.addRect(CGRect(x: x - 0.4 * u, y: shore - 0.4 * u, width: 0.8 * u, height: (0.47 - height) * u))
            for i in -3...3 {
                let drop: CGFloat = i % 2 == 0 ? 0.05 : 0.03
                cap.addEllipse(in: CGRect(x: x + (CGFloat(i) * 0.05 - 0.028) * u, y: shore + (0.07 - height - drop) * u,
                                          width: 0.056 * u, height: 2 * drop * u))
            }
            twice(cap.intersection(mountain), tone(0xF4F3FC, 0x6A6694), tone(0xE2E0F4, 0x47436C))
        }

        // Round trees on the bank.
        let trees: [(x: CGFloat, r: CGFloat)] = [(0.03 * u, 0.045), (0.115 * u, 0.034), (0.19 * u, 0.024),
                                                 (w - 0.18 * u, 0.026), (w - 0.105 * u, 0.036), (w - 0.02 * u, 0.044)]
        for tree in trees {
            let r: CGFloat = tree.r * u
            var shape = Path(ellipseIn: CGRect(x: tree.x - r, y: shore - 3 * r, width: 2 * r, height: 2.3 * r))
            shape.addRect(CGRect(x: tree.x - 0.12 * r, y: shore - 0.8 * r, width: 0.24 * r, height: 0.8 * r))
            twice(shape, tone(0x9690C6, 0x57528A), tone(0xA39DCF, 0x423E6A))
        }

        // The waterline, and a few level glints of light on the still water.
        ctx.fill(Path(CGRect(x: 0, y: shore - 0.004 * u, width: w, height: 0.008 * u)), with: .color(glint))
        let glints: [(x: CGFloat, y: CGFloat, width: CGFloat)] = [
            (0.02, 0.07, 0.2), (0.8, 0.06, 0.17), (0.4, 0.1, 0.2), (0.1, 0.16, 0.16), (0.72, 0.15, 0.2),
            (0.3, 0.21, 0.13), (0.56, 0.22, 0.14), (0.03, 0.26, 0.2), (0.78, 0.25, 0.19)]
        for g in glints {
            let line = CGRect(x: g.x * w, y: shore + g.y * u, width: g.width * w, height: 0.007 * u)
            ctx.fill(Path(roundedRect: line, cornerRadius: 0.0035 * u), with: .color(glint))
        }
    }
}

/// A broad, round snowy mountain over its own reflection. As heavy below as above and centred, so it points nowhere.
private struct MirrorLakeIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s: CGFloat = min(size.width, size.height)
            let square = CGRect(x: 0, y: 0, width: s, height: s)
            ctx.clip(to: Path(roundedRect: square, cornerRadius: 0.24 * s, style: .continuous))
            ctx.fill(Path(square), with: .linearGradient(Gradient(colors: [Color(rgb: 0xA8A1E4), Color(rgb: 0x837AC9)]),
                                                         startPoint: .zero, endPoint: CGPoint(x: 0, y: 0.55 * s)))
            let shore: CGFloat = 0.55 * s
            ctx.fill(Path(CGRect(x: 0, y: shore, width: s, height: s - shore)), with: .color(Color(rgb: 0x7167B7)))
            let flip = CGAffineTransform(a: 1, b: 0, c: 0, d: -0.9, tx: 0, ty: 1.9 * shore)
            let summits: [(x: CGFloat, half: CGFloat, height: CGFloat, land: UInt32, echo: UInt32)] = [
                (0.12, 0.36, 0.23, 0x5F56A6, 0x625AA8), (0.88, 0.36, 0.23, 0x5F56A6, 0x625AA8), (0.5, 0.47, 0.38, 0x3D3580, 0x51488F)]
            for m in summits {
                let x: CGFloat = m.x * s, half: CGFloat = m.half * s, top: CGFloat = shore - m.height * s
                var hill = Path()
                hill.move(to: CGPoint(x: x - half, y: shore))
                hill.addCurve(to: CGPoint(x: x, y: top), control1: CGPoint(x: x - 0.45 * half, y: shore), control2: CGPoint(x: x - 0.62 * half, y: top))
                hill.addCurve(to: CGPoint(x: x + half, y: shore), control1: CGPoint(x: x + 0.62 * half, y: top), control2: CGPoint(x: x + 0.45 * half, y: shore))
                ctx.fill(hill, with: .color(Color(rgb: m.land)))
                ctx.fill(hill.applying(flip), with: .color(Color(rgb: m.echo)))
                guard m.x == 0.5 else { continue }
                // Snow with two soft tongues of different length.
                var cap = Path(CGRect(x: 0, y: 0, width: s, height: top + 0.1 * s))
                cap.addEllipse(in: CGRect(x: x - 0.15 * s, y: top, width: 0.15 * s, height: 0.2 * s))
                cap.addEllipse(in: CGRect(x: x + 0.01 * s, y: top + 0.03 * s, width: 0.13 * s, height: 0.12 * s))
                let snow = cap.intersection(hill)
                ctx.fill(snow, with: .color(.white))
                ctx.fill(snow.applying(flip), with: .color(Color(rgb: 0xBDB7EA)))
            }
            // One level ripple through the reflection, then the bright waterline.
            ctx.fill(Path(CGRect(x: 0.14 * s, y: 0.66 * s, width: 0.72 * s, height: 0.03 * s)), with: .color(Color(rgb: 0x7167B7)))
            ctx.fill(Path(CGRect(x: 0, y: shore - 0.015 * s, width: s, height: 0.03 * s)), with: .color(Color(rgb: 0xDCD9F6)))
        }
    }
}

struct OppositeDayLogic {
    enum Dir: Int, CaseIterable, Equatable {
        case up, right, down, left
        var opposite: Dir { Dir(rawValue: (rawValue + 2) % 4)! }
        var name: String {
            switch self {
            case .up: "up"
            case .right: "right"
            case .down: "down"
            case .left: "left"
            }
        }
    }

    enum Cue: CaseIterable, Equatable { case follow, opposite, place }

    struct Trial: Equatable {
        var dir: Dir
        var cue: Cue
        /// Where the arrow sits; nil means the centre.
        var position: Dir?
        var answer: Dir {
            switch cue {
            case .follow: dir
            case .opposite: dir.opposite
            case .place: position ?? dir
            }
        }
    }

    static func directions(level: Int) -> [Dir] { level < 4 ? [.left, .right] : Dir.allCases }
    static func offCentre(level: Int) -> Bool { level >= 9 }
    // The place cue needs an off-centre arrow, so it must start no earlier than offCentre.
    static func cues(level: Int) -> [Cue] { level >= 14 ? Cue.allCases : [.follow, .opposite] }
    static func deadline(level: Int) -> TimeInterval { max(1.2, 3.0 - 0.1 * Double(level - 1)) }

    static func trial<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Trial {
        let dirs = directions(level: level)
        let dir = dirs.randomElement(using: &rng)!
        let cue = cues(level: level).randomElement(using: &rng)!
        var position: Dir?
        if offCentre(level: level) {
            let conflict = cue == .place || Double.random(in: 0..<1, using: &rng) < 0.75
            position = conflict ? dirs.filter { $0 != dir }.randomElement(using: &rng)! : dir
        }
        return Trial(dir: dir, cue: cue, position: position)
    }
}

struct OppositeDayView: View {
    let session: GameSession
    @State private var rng = SystemRandomNumberGenerator()
    @State private var trial: OppositeDayLogic.Trial?
    @State private var trialID = 0
    @State private var start: TimeInterval = 0
    @State private var deadline: TimeInterval = 3

    private var dirs: [OppositeDayLogic.Dir] { OppositeDayLogic.directions(level: session.level) }

    var body: some View {
        VStack(spacing: 12) {
            FlexDeadlineBar(session: session, start: start, duration: deadline, tint: GameInfo.oppositeDay.ink)
            GeometryReader { geo in
                // SwipeSurface makes each trialID a new card: it pops in, and the answered one flies off
                // the way it was swiped (or fades on a timeout).
                SwipeSurface(directions: Set(SwipeDirection.allCases.filter { dirs.contains(Self.dir($0)) }),
                             tint: GameInfo.oppositeDay.ink, id: trialID) { s in
                    answer(Self.dir(s))
                } card: {
                    ZStack {
                        if let trial {
                            arrow(trial)
                                .offset(offset(for: trial.position, in: geo.size))
                        }
                    }
                }
                .accessibilityIdentifier("swipe.surface")
            }
            Text(hint)
                .font(Theme.body(14))
                .foregroundStyle(GameInfo.oppositeDay.ink)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .padding(16)
        .task(id: trialID) {
            if trial == nil { deal(); return }
            // An answer in the same tick as the timeout must not also be charged as a miss.
            let id = trialID
            if await session.sleep(deadline), id == trialID {
                session.wrong()
                deal()
            }
        }
    }

    private var hint: String {
        OppositeDayLogic.cues(level: session.level).contains(.place)
            ? String(localized: "FOLLOW: its way. OPPOSITE: the other way. WHERE IT SITS: towards it.")
            : String(localized: "FOLLOW: swipe its way. OPPOSITE: swipe the other way.")
    }

    /// A plate afloat on the lake: the arrow above the waterline, its cue word below.
    private func arrow(_ t: OppositeDayLogic.Trial) -> some View {
        // One flat colour per cue, dark on the light plate and bright on the dark one.
        // Solid disc, open ring and solid square keep the cues apart without colour.
        let (symbol, color, label): (String, Color, String) = switch t.cue {
        case .follow: ("arrow.\(t.dir.name).circle.fill", .dual(0x157A48, 0x45D08C), String(localized: "FOLLOW"))
        case .opposite: ("arrow.\(t.dir.name).circle", .dual(0xC8322F, 0xFF7A73), String(localized: "OPPOSITE"))
        case .place: ("arrow.\(t.dir.name).square.fill", .dual(0x1769AE, 0x5DB4F5), String(localized: "WHERE IT SITS"))
        }
        let plate = RoundedRectangle(cornerRadius: 30, style: .continuous)
        return VStack(spacing: 0) {
            Image(systemName: symbol).font(.system(size: 136, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: Self.plate.width, height: 156)
            Text(label).font(Theme.body(15).weight(.heavy))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(Theme.card)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(color, in: Capsule())
                .padding(.horizontal, 8)
                .frame(width: Self.plate.width, height: Self.plate.height - 156)
                .background(GameInfo.oppositeDay.tint.opacity(0.2), in: UnevenRoundedRectangle(
                    bottomLeadingRadius: 30, bottomTrailingRadius: 30, style: .continuous))
        }
        .overlay(plate.strokeBorder(GameInfo.oppositeDay.tint.opacity(0.45), lineWidth: 1.5))
        .background(plate.fill(Theme.card).shadow(color: .black.opacity(0.14), radius: 8, y: 5))
        .accessibilityElement()
        .accessibilityLabel(Self.spoken(t))
        .accessibilityIdentifier("oppositeDay.arrow")
    }

    private static let plate = CGSize(width: 156, height: 200)

    /// Whole phrases, so a translation never has to be glued together from a cue and a direction.
    /// Where the plate sits is spoken only when the rule asks for it.
    private static func spoken(_ t: OppositeDayLogic.Trial) -> String {
        guard t.cue == .place, let position = t.position else { return cueAndArrow(t) }
        let spot = switch position {
        case .up: String(localized: "plate at the top")
        case .right: String(localized: "plate on the right")
        case .down: String(localized: "plate at the bottom")
        case .left: String(localized: "plate on the left")
        }
        return cueAndArrow(t) + ", " + spot
    }

    private static func cueAndArrow(_ t: OppositeDayLogic.Trial) -> String {
        switch (t.cue, t.dir) {
        case (.follow, .up): String(localized: "follow, arrow pointing up")
        case (.follow, .right): String(localized: "follow, arrow pointing right")
        case (.follow, .down): String(localized: "follow, arrow pointing down")
        case (.follow, .left): String(localized: "follow, arrow pointing left")
        case (.opposite, .up): String(localized: "opposite, arrow pointing up")
        case (.opposite, .right): String(localized: "opposite, arrow pointing right")
        case (.opposite, .down): String(localized: "opposite, arrow pointing down")
        case (.opposite, .left): String(localized: "opposite, arrow pointing left")
        case (.place, .up): String(localized: "where it sits, arrow pointing up")
        case (.place, .right): String(localized: "where it sits, arrow pointing right")
        case (.place, .down): String(localized: "where it sits, arrow pointing down")
        case (.place, .left): String(localized: "where it sits, arrow pointing left")
        }
    }

    /// Off-centre spots reach the edges of the play area; the margins are half the plate's size.
    private func offset(for position: OppositeDayLogic.Dir?, in size: CGSize) -> CGSize {
        let dx = max(0, (size.width - Self.plate.width) / 2), dy = max(0, (size.height - Self.plate.height) / 2)
        switch position {
        case nil: return .zero
        case .up: return CGSize(width: 0, height: -dy)
        case .down: return CGSize(width: 0, height: dy)
        case .left: return CGSize(width: -dx, height: 0)
        case .right: return CGSize(width: dx, height: 0)
        }
    }

    private static func dir(_ s: SwipeDirection) -> OppositeDayLogic.Dir {
        switch s {
        case .up: .up
        case .right: .right
        case .down: .down
        case .left: .left
        }
    }

    private func deal() {
        let t = OppositeDayLogic.trial(level: session.level, using: &rng)
        start = session.elapsed
        deadline = OppositeDayLogic.deadline(level: session.level)
        withAnimation(Theme.motion(.snappy(duration: 0.15))) {
            trial = t
            trialID += 1
        }
    }

    private func answer(_ d: OppositeDayLogic.Dir) {
        guard let trial else { return }
        if d == trial.answer { session.correct() } else { session.wrong() }
        deal()
    }
}
