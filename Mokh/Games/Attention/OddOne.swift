import SwiftUI

// Odd One - attention. Paradigm: visual search (feature, then conjunction search).

extension GameInfo {
    static let oddOne = GameInfo(
        id: "oddOne",
        name: String(localized: "Misfit"),
        area: .attention,
        tagline: String(localized: "Spot the one that does not fit."),
        symbol: "magnifyingglass",
        howTo: [
            HowToStep(symbol: "square.grid.3x3.fill", title: String(localized: "Scan the field"),
                      text: String(localized: "A crowd of look-alikes appears. Exactly one is different.")),
            HowToStep(symbol: "hand.tap.fill", title: String(localized: "Tap the misfit"),
                      text: String(localized: "Tap it fast. Miss, and it shows you where it was hiding.")),
            HowToStep(symbol: "paintpalette.fill", title: String(localized: "It gets subtle"),
                      text: String(localized: "Later: more items and smaller differences, like a slight turn, a shade of colour, or a mix of shapes and colours.")),
        ],
        refScore: 3100, // ~48 trials of ~1.25 s, ~44 correct at a mean level of ~7: 44 x 7 x 10
        makeView: { AnyView(OddOneView(session: $0)) },
        art: GameArt(tint: Color(rgb: 0x567A12), ink: .dual(0x3C5709, 0xC6E58A),
                     backdrop: { HaberdasheryBackdrop() }, icon: { HaberdasheryIcon() })
    )
}

// MARK: - World: a haberdashery

/// A cabinet of pigeonholes along the bottom (thread, folded cloth, buttons) over one wide drawer, a tape measure
/// down the left edge and a loose thread down the right. Sized by the short side and pinned to the edges.
/// Buttons here are pale and always have holes, so they never pass for the solid shapes of the board.
private struct HaberdasheryBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        LinearGradient(colors: [tone(0xF6F7F0, 0x12160F), tone(0xE8EDDC, 0x1C2217)], startPoint: .top, endPoint: .bottom)
            .overlay { Canvas { ctx, size in draw(ctx, size) } }
    }

    private func tone(_ light: UInt32, _ dark: UInt32) -> Color { Color(rgb: scheme == .dark ? dark : light) }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height, u = min(w, h)
        let paint = tone(0xD6DEC6, 0x2A3525), edge = tone(0xBCC8A7, 0x3D4932), hollow = tone(0xC5D0B2, 0x171D14)
        let wood = tone(0xEBDFC3, 0x5C5138), brass = tone(0xDCC58F, 0x7A6737)
        let leaf = tone(0xA3BB8A, 0x4F6836), moss = tone(0xB7C89B, 0x3D512B), cream = tone(0xF3EDDC, 0x515844)
        func box(_ x: CGFloat, _ y: CGFloat, _ bw: CGFloat, _ bh: CGFloat, _ r: CGFloat, _ color: Color) {
            ctx.fill(Path(roundedRect: CGRect(x: x, y: y, width: bw, height: bh), cornerRadius: r), with: .color(color))
        }
        func disc(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: Color) {
            ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)), with: .color(color))
        }

        // Tape measure hanging down the left edge, ticks but no numbers.
        let top = h - 0.6 * u
        box(0.012 * u, 0.3 * u, 0.05 * u, top - 0.3 * u, 0, wood)
        var ticks = Path()
        for i in 0..<Int((top - 0.32 * u) / (0.025 * u)) {
            let long: CGFloat = i % 4 == 0 ? 0.026 : 0.014
            ticks.addRect(CGRect(x: 0.012 * u, y: (0.32 + 0.025 * CGFloat(i)) * u, width: long * u, height: 0.003 * u))
        }
        ctx.fill(ticks, with: .color(brass))

        // Cabinet, and the drawer front with two cup pulls. Its middle stays plain: text sits there.
        box(0, top, w, 0.6 * u, 0, paint)
        box(0, top, w, 0.018 * u, 0, edge)
        let front = CGRect(x: 0.025 * u, y: h - 0.215 * u, width: w - 0.05 * u, height: 0.19 * u)
        ctx.stroke(Path(roundedRect: front, cornerRadius: 0.02 * u), with: .color(edge), lineWidth: 0.006 * u)
        for x in [0.14 * u, w - 0.14 * u] {
            var pull = Path()
            pull.move(to: CGPoint(x: x - 0.055 * u, y: h - 0.1 * u))
            pull.addCurve(to: CGPoint(x: x + 0.055 * u, y: h - 0.1 * u),
                          control1: CGPoint(x: x - 0.05 * u, y: h - 0.165 * u), control2: CGPoint(x: x + 0.05 * u, y: h - 0.165 * u))
            pull.closeSubpath()
            ctx.fill(pull, with: .color(brass))
        }

        // Pigeonholes, counted from the right: thread, cloth, buttons, and again on a wide screen.
        let count = max(3, Int((3 * w / u).rounded())), cell: CGFloat = w / CGFloat(count)
        let floor = h - 0.245 * u
        for i in 0..<count {
            let mid: CGFloat = w - (CGFloat(i) + 0.5) * cell
            box(mid - cell / 2 + 0.014 * u, top + 0.04 * u, cell - 0.028 * u, floor - top - 0.04 * u, 0.012 * u, hollow)
            switch i % 3 {
            case 0:
                let spools: [(dx: CGFloat, tall: CGFloat, thread: Color)] = [(-0.088, 0.2, leaf), (0.0, 0.15, brass), (0.088, 0.2, moss)]
                for spool in spools {
                    let x: CGFloat = mid + spool.dx * u, tall: CGFloat = spool.tall * u
                    box(x - 0.029 * u, floor - tall + 0.012 * u, 0.058 * u, tall - 0.024 * u, 0.008 * u, spool.thread)
                    for turn in 1..<6 {
                        box(x - 0.029 * u, floor - tall * CGFloat(turn) / 6, 0.058 * u, 0.003 * u, 0, hollow.opacity(0.6))
                    }
                    box(x - 0.037 * u, floor - tall, 0.074 * u, 0.02 * u, 0.006 * u, wood)
                    box(x - 0.037 * u, floor - 0.02 * u, 0.074 * u, 0.02 * u, 0.006 * u, wood)
                }
            case 1:
                let folds: [(inset: CGFloat, cloth: Color)] = [(0, moss), (0.012, cream), (0.004, leaf), (0.02, wood)]
                for (n, fold) in folds.enumerated() {
                    let y: CGFloat = floor - 0.05 * u * CGFloat(n + 1), left: CGFloat = mid - (0.125 - fold.inset) * u
                    box(left, y, (0.25 - 2 * fold.inset) * u, 0.047 * u, 0.022 * u, fold.cloth)
                    box(left + 0.02 * u, y + 0.022 * u, (0.23 - 2 * fold.inset) * u, 0.004 * u, 0, hollow)
                }
            default:
                let buttons: [(dx: CGFloat, up: CGFloat, r: CGFloat, color: Color)] =
                    [(0.02, 0.15, 0.05, moss), (-0.07, 0.062, 0.062, cream), (0.066, 0.07, 0.07, leaf)]
                for b in buttons {
                    let x: CGFloat = mid + b.dx * u, y: CGFloat = floor - b.up * u, r: CGFloat = b.r * u
                    disc(x, y, r, b.color)
                    ctx.stroke(Path(ellipseIn: CGRect(x: x - 0.72 * r, y: y - 0.72 * r, width: 1.44 * r, height: 1.44 * r)),
                               with: .color(hollow), lineWidth: 0.09 * r)
                    for dx in [-0.24 * r, 0.24 * r] {
                        for dy in [-0.24 * r, 0.24 * r] { disc(x + dx, y + dy, 0.12 * r, hollow) }
                    }
                }
            }
        }

        // A loose thread rising from the nearest spool up the right edge.
        var thread = Path()
        thread.move(to: CGPoint(x: w - cell / 2 + 0.117 * u, y: floor - 0.19 * u))
        thread.addCurve(to: CGPoint(x: w - 0.02 * u, y: h - 0.8 * u),
                        control1: CGPoint(x: w + 0.03 * u, y: h - 0.55 * u), control2: CGPoint(x: w - 0.09 * u, y: h - 0.68 * u))
        thread.addQuadCurve(to: CGPoint(x: w, y: h - 0.9 * u), control: CGPoint(x: w + 0.005 * u, y: h - 0.86 * u))
        ctx.stroke(thread, with: .color(moss), style: StrokeStyle(lineWidth: 0.006 * u, lineCap: .round))
    }
}

/// Two buttons that do not match: a big round cream one, sewn on, and a small brass one with a wavy rim.
private struct HaberdasheryIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s: CGFloat = min(size.width, size.height)
            let tile = Path(roundedRect: CGRect(x: 0, y: 0, width: s, height: s), cornerRadius: 0.24 * s, style: .continuous)
            ctx.fill(tile, with: .linearGradient(Gradient(colors: [Color(rgb: 0x6C942E), Color(rgb: 0x3A5611)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: s, y: s)))
            func disc(_ c: CGPoint, _ r: CGFloat) -> Path {
                Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
            }
            let dark = Color(rgb: 0x3A5615)
            let big = CGPoint(x: 0.42 * s, y: 0.42 * s)
            ctx.fill(disc(CGPoint(x: big.x, y: big.y + 0.025 * s), 0.3 * s), with: .color(.black.opacity(0.22)))
            ctx.fill(disc(big, 0.3 * s), with: .color(Color(rgb: 0xFBF5E4)))
            ctx.stroke(disc(big, 0.225 * s), with: .color(Color(rgb: 0xD9CDAE)), lineWidth: 0.025 * s)
            // Two level stitches, not a cross.
            for dy in [-0.08 * s, 0.08 * s] {
                var stitch = Path()
                stitch.move(to: CGPoint(x: big.x - 0.08 * s, y: big.y + dy))
                stitch.addLine(to: CGPoint(x: big.x + 0.08 * s, y: big.y + dy))
                ctx.stroke(stitch, with: .color(Color(rgb: 0x81A84E)), lineWidth: 0.035 * s)
                for dx in [-0.08 * s, 0.08 * s] {
                    ctx.fill(disc(CGPoint(x: big.x + dx, y: big.y + dy), 0.038 * s), with: .color(dark))
                }
            }
            let small = CGPoint(x: 0.71 * s, y: 0.71 * s)
            var wavy = disc(small, 0.15 * s)
            for i in 0..<8 {
                let a: CGFloat = CGFloat(i) * .pi / 4
                wavy.addPath(disc(CGPoint(x: small.x + 0.135 * s * cos(a), y: small.y + 0.135 * s * sin(a)), 0.06 * s))
            }
            ctx.stroke(wavy, with: .color(dark), lineWidth: 0.05 * s)
            ctx.fill(wavy, with: .color(Color(rgb: 0xF2C14E)))
            for dx in [-0.05 * s, 0.05 * s] {
                ctx.fill(disc(CGPoint(x: small.x + dx, y: small.y), 0.032 * s), with: .color(dark))
            }
        }
    }
}

struct OddOneLogic {
    enum Kind { case shape, rotation, color, conjunction }

    struct Item: Equatable {
        var shape: Int
        var rotation: Double
        var hue: Double
    }

    struct Trial {
        var kind: Kind
        var items: [Item]
        var odd: Int
        var columns: Int
        var rows: Int
        /// Grid cell of each item, row-major.
        var cells: [Int]
        /// Offset of each item inside its cell, in cell units.
        var jitter: [CGVector]
    }

    static let shapes = ["drop.fill", "heart.fill", "moon.fill", "flag.fill", "location.north.fill",
                         "circle.fill", "square.fill", "triangle.fill", "star.fill", "hexagon.fill"]
    /// These have no rotational symmetry, so any turn shows.
    static let turnable = 0..<5
    static let plain = 5..<10
    static let hues: [Double] = [0.98, 0.58, 0.13, 0.38, 0.76]

    static func kind(level: Int) -> Kind {
        switch level {
        case ..<5: .shape
        case ..<10: .rotation
        case ..<15: .color
        default: .conjunction
        }
    }

    /// 6 items at level 1, 40 from level 18.
    static func count(level: Int) -> Int { min(4 + 2 * level, 40) }
    static func turn(level: Int) -> Double { [180, 90, 60, 45, 30][min(max(level - 5, 0), 4)] }
    static func hueShift(level: Int) -> Double { max(0.05, 0.09 - 0.01 * Double(level - 10)) }

    static func color(_ hue: Double) -> Color {
        Color(hue: hue - hue.rounded(.down), saturation: 0.72, brightness: 0.86)
    }

    static func make<R: RandomNumberGenerator>(level: Int, colorSafe: Bool = false, using rng: inout R) -> Trial {
        let n = count(level: level)
        // Without colour vision a shade cannot be the only difference: those rounds turn into rotation rounds.
        let normal = Self.kind(level: level), kind = colorSafe && normal == .color ? Kind.rotation : normal
        let hue = hues.randomElement(using: &rng)!
        let sign: Double = Bool.random(using: &rng) ? 1 : -1
        var items: [Item]
        var odd: Item
        switch kind {
        case .shape:
            let s = Array(shapes.indices).shuffled(using: &rng)
            items = Array(repeating: Item(shape: s[0], rotation: 0, hue: hue), count: n)
            odd = Item(shape: s[1], rotation: 0, hue: hue)
        case .rotation:
            let base = Item(shape: Int.random(in: turnable, using: &rng),
                            rotation: Double(Int.random(in: 0..<12, using: &rng) * 30), hue: hue)
            items = Array(repeating: base, count: n)
            odd = base
            odd.rotation += sign * turn(level: level)
        case .color:
            let base = Item(shape: Int.random(in: plain, using: &rng), rotation: 0, hue: hue)
            items = Array(repeating: base, count: n)
            odd = base
            odd.hue += sign * hueShift(level: level)
        case .conjunction:
            let s = Array(plain).shuffled(using: &rng)
            // Blue against yellow stays readable with every common kind of colour blindness.
            let h = (colorSafe ? [0.58, 0.13] : hues).shuffled(using: &rng)
            odd = Item(shape: s[0], rotation: 0, hue: h[0])
            let sameShape = Item(shape: s[0], rotation: 0, hue: h[1])
            let sameHue = Item(shape: s[1], rotation: 0, hue: h[0])
            items = (0..<n).map { $0.isMultiple(of: 2) ? sameShape : sameHue }
        }
        let oddIndex = Int.random(in: 0..<n, using: &rng)
        items[oddIndex] = odd

        let columns = max(2, Int((Double(n) * 0.6).squareRoot().rounded(.up)))
        let rows = (n + columns - 1) / columns
        let cells = Array(Array(0..<columns * rows).shuffled(using: &rng).prefix(n))
        var jitter: [CGVector] = []
        for _ in 0..<n {
            jitter.append(CGVector(dx: Double.random(in: -0.12...0.12, using: &rng),
                                   dy: Double.random(in: -0.12...0.12, using: &rng)))
        }
        return Trial(kind: kind, items: items, odd: oddIndex, columns: columns, rows: rows, cells: cells, jitter: jitter)
    }
}

struct OddOneView: View {
    let session: GameSession
    @State private var rng = SystemRandomNumberGenerator()
    @State private var trial: OddOneLogic.Trial?
    @State private var shown = 0
    @State private var serial = 0
    @State private var revealing = false
    /// The last wrong tap, shaken briefly. Display only.
    @State private var missed: Int?
    @State private var misses = 0

    var body: some View {
        VStack(spacing: 12) {
            Text("Tap the misfit")
                .font(Theme.body())
                .foregroundStyle(.primary)
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
                .background { SewnLabel() }
            GeometryReader { geo in field(in: geo.size) }
                .background { DrawerTray() }
        }
        .padding(16)
        .task(id: serial) { await step() }
    }

    /// The hint, on a cloth label held by a running stitch.
    private struct SewnLabel: View {
        var body: some View {
            RoundedRectangle(cornerRadius: 7).fill(Theme.card)
                .overlay(RoundedRectangle(cornerRadius: 5).inset(by: 3)
                    .stroke(GameInfo.oddOne.tint.opacity(0.55), style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
        }
    }

    /// The stage: an open drawer with a painted rim around a plain lining. The lining and its faint hem are neutral, so
    /// subtle colour differences are not judged against a tint; the hem hugs the rim, clear of the items.
    private struct DrawerTray: View {
        var body: some View {
            Theme.shape.fill(Theme.card)
                .overlay(Theme.shape.inset(by: 4).stroke(Color.primary.opacity(0.14), style: StrokeStyle(lineWidth: 1, dash: [5, 4])))
                .overlay(Theme.shape.strokeBorder(Color.primary.opacity(0.1), lineWidth: 1))
                .background {
                    RoundedRectangle(cornerRadius: Theme.corner + 6, style: .continuous)
                        .fill(Color.dual(0xB2CBAF, 0x354B39))
                        .shadow(color: .black.opacity(0.12), radius: 8, y: 4)
                        .padding(-6)
                }
        }
    }

    @ViewBuilder private func field(in size: CGSize) -> some View {
        if let trial {
            let cw = size.width / CGFloat(trial.columns)
            let ch = size.height / CGFloat(trial.rows)
            let side = min(cw, ch)
            ZStack {
                ForEach(trial.items.indices, id: \.self) { i in
                    let item = trial.items[i]
                    let cell = trial.cells[i]
                    Button { tap(i) } label: {
                        Image(systemName: OddOneLogic.shapes[item.shape])
                            .font(.system(size: min(side * 0.5, 72)))
                            .rotationEffect(.degrees(item.rotation))
                            .foregroundStyle(Self.fill(item.hue, kind: trial.kind))
                            .oddOneShake(misses, amount: i == missed ? 7 : 0)
                            .offset(x: trial.jitter[i].dx * cw, y: trial.jitter[i].dy * ch)
                            .frame(width: cw, height: ch)
                            .contentShape(Rectangle())
                            .overlay {
                                if revealing && i == trial.odd {
                                    Circle().strokeBorder(Theme.good, lineWidth: 4)
                                        .shadow(color: Theme.good.opacity(0.6), radius: 6)
                                        .frame(width: side * 0.9, height: side * 0.9)
                                        .offset(x: trial.jitter[i].dx * cw, y: trial.jitter[i].dy * ch)
                                        .transition(.scale(scale: 1.3).combined(with: .opacity))
                                }
                            }
                    }
                    .buttonStyle(.plain)
                    .position(x: (CGFloat(cell % trial.columns) + 0.5) * cw,
                              y: (CGFloat(cell / trial.columns) + 0.5) * ch)
                    .accessibilityIdentifier(i == trial.odd ? "oddOne.odd" : "oddOne.item.\(i)")
                }
            }
            .frame(width: size.width, height: size.height)
            // One soft shadow for the whole field (up to 40 items), not one per item.
            .compositingGroup()
            .shadow(color: .black.opacity(0.18), radius: 1.5, y: 1.5)
            .id(shown)
            .transition(.scale(scale: 0.96).combined(with: .opacity))
        }
    }

    /// Lit-to-deep fill of the item's own hue. Rotation and colour trials stay flat: a gradient
    /// would turn with the odd item (an extra orientation cue) or mask a small hue shift.
    private static func fill(_ hue: Double, kind: OddOneLogic.Kind) -> AnyShapeStyle {
        let c = OddOneLogic.color(hue)
        switch kind {
        case .shape, .conjunction: return AnyShapeStyle(Theme.gradient(c))
        case .rotation, .color: return AnyShapeStyle(c)
        }
    }

    private func tap(_ i: Int) {
        guard let trial, !revealing else { return }
        if i == trial.odd {
            session.correct()
            clear()
        } else {
            session.wrong()
            missed = i
            misses += 1
            withAnimation(Theme.motion(.snappy(duration: 0.15))) { revealing = true }
            serial += 1
        }
    }

    private func clear() {
        withAnimation(Theme.motion(.snappy(duration: 0.1))) { trial = nil }
        serial += 1
    }

    private func step() async {
        if revealing {
            guard await session.sleep(0.35) else { return }
            revealing = false
            clear()
            return
        }
        guard trial == nil, await session.sleep(0.12) else { return }
        let t = OddOneLogic.make(level: session.level, colorSafe: Theme.colorSafe, using: &rng)
        withAnimation(Theme.motion(.snappy(duration: 0.15))) {
            trial = t
            shown += 1
        }
    }
}

private extension View {
    /// A short sideways shake (under 0.2 s) each time `trigger` changes. Display only.
    func oddOneShake(_ trigger: Int, amount: CGFloat) -> some View {
        let still = Theme.reduceMotion
        return keyframeAnimator(initialValue: CGFloat(0), trigger: trigger) { content, x in
            content.offset(x: still ? 0 : x)
        } keyframes: { _ in
            KeyframeTrack {
                LinearKeyframe(amount, duration: 0.04)
                LinearKeyframe(-amount, duration: 0.06)
                LinearKeyframe(amount / 2, duration: 0.05)
                LinearKeyframe(0, duration: 0.04)
            }
        }
    }
}
