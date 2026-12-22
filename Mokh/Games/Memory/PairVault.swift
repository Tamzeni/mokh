import SwiftUI

// Pair Vault - memory. Paradigm: concentration (location memory for matching pairs).

extension GameInfo {
    static let pairVault = GameInfo(
        id: "pairVault",
        name: String(localized: "Pair Heist"),
        area: .memory,
        tagline: String(localized: "Crack the board, one pair at a time."),
        symbol: "rectangle.on.rectangle.angled",
        howTo: [
            HowToStep(symbol: "lock.fill", title: String(localized: "Locked cards"),
                      text: String(localized: "Every card hides a symbol, and every symbol is on exactly two cards.")),
            HowToStep(symbol: "hand.tap.fill", title: String(localized: "Open two"),
                      text: String(localized: "Tap two cards. A match stays open. Anything else locks again.")),
            HowToStep(symbol: "brain.head.profile", title: String(localized: "Remember what you saw"),
                      text: String(localized: "A first look is free, but missing a card you have already seen costs you. Clear the board to unlock a bigger one.")),
        ],
        // ~20 pairs at ~3 s each, mean level ~5, mean board ~4.5 pairs, 3*L*pairs: 20 * 3*5*4.5 = 1350, minus misses
        refScore: 1300,
        makeView: { AnyView(PairVaultView(session: $0)) },
        art: GameArt(tint: Color(rgb: 0x456F91), ink: .dual(0x27506F, 0xA6CCE8),
                     backdrop: { VaultBackdrop() }, icon: { VaultIcon() })
    )
}

// MARK: - World: a bank vault

/// A plated steel wall with one great round door in the bottom right corner and its time locks on the left.
/// The door and dials are round, pale and far from card size, so nothing can pass for a card.
/// Everything is sized by the short side and pinned to an edge, so it fits a card header and an iPad alike.
private struct VaultBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        LinearGradient(colors: [tone(0xF2F6F9, 0x10171D), tone(0xDCE5EC, 0x1A252E)], startPoint: .top, endPoint: .bottom)
            .overlay { Canvas { ctx, size in draw(ctx, size) } }
            .clipped()
    }

    private func tone(_ light: UInt32, _ dark: UInt32) -> Color { Color(rgb: scheme == .dark ? dark : light) }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height, u = min(w, h)
        let seam = tone(0xC6D3DD, 0x2A3945), rim = tone(0xB3C5D3, 0x31444F), face = tone(0xCBD8E2, 0x263640)
        let well = tone(0xDDE6ED, 0x1C2831), bolt = tone(0x9BB1C2, 0x42596A), brass = tone(0xD8C08C, 0x74603A)
        func disc(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: Color) {
            ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)), with: .color(color))
        }

        // Wall plates: staggered seams with a row of rivets under each long one. The top strip stays bare.
        let course: CGFloat = 0.46 * u
        var y: CGFloat = h - 0.36 * u, row = 0
        while y > 0.3 * u {
            var joints = Path()
            joints.addLines([CGPoint(x: 0, y: y), CGPoint(x: w, y: y)])
            var x: CGFloat = row % 2 == 0 ? 0.3 * u : 0.62 * u
            while x < w {
                joints.addLines([CGPoint(x: x, y: y), CGPoint(x: x, y: y + course)])
                x += 0.68 * u
            }
            ctx.stroke(joints, with: .color(seam), lineWidth: 0.005 * u)
            for i in 0...Int(w / (0.085 * u)) { disc((CGFloat(i) + 0.5) * 0.085 * u, y + 0.028 * u, 0.006 * u, seam) }
            y -= course
            row += 1
        }

        // Two time locks with brass hands, with a conduit running up and out of the left edge.
        var conduit = Path()
        conduit.move(to: CGPoint(x: 0.11 * u, y: h - 0.2 * u))
        conduit.addLine(to: CGPoint(x: 0.11 * u, y: h - 0.47 * u))
        conduit.addQuadCurve(to: CGPoint(x: 0.05 * u, y: h - 0.53 * u), control: CGPoint(x: 0.11 * u, y: h - 0.53 * u))
        conduit.addLine(to: CGPoint(x: 0, y: h - 0.53 * u))
        ctx.stroke(conduit, with: .color(rim), lineWidth: 0.018 * u)
        ctx.fill(Path(roundedRect: CGRect(x: 0.05 * u, y: h - 0.2 * u, width: 0.235 * u, height: 0.14 * u), cornerRadius: 0.025 * u),
                 with: .color(rim))
        let hands: [CGFloat] = [-0.7, 2.2]
        for (i, turn) in hands.enumerated() {
            let x: CGFloat = (0.115 + 0.105 * CGFloat(i)) * u, y: CGFloat = h - 0.13 * u
            disc(x, y, 0.042 * u, well)
            let hand = CGAffineTransform(translationX: x, y: y).rotated(by: turn)
            ctx.fill(Path(CGRect(x: -0.004 * u, y: -0.032 * u, width: 0.008 * u, height: 0.036 * u)).applying(hand), with: .color(brass))
            disc(x, y, 0.008 * u, bolt)
        }

        // The door, cropped by the corner: its seat, the bolts shot into it, the rim, a sunk face and a five-arm wheel.
        let r: CGFloat = 0.36 * u, cx: CGFloat = w - 0.24 * u, cy: CGFloat = h - 0.27 * u
        disc(cx, cy, 1.2 * r, seam)
        disc(cx, cy, 1.15 * r, face)
        for i in 0..<16 {
            let around = CGAffineTransform(translationX: cx, y: cy).rotated(by: CGFloat(i) * .pi / 8)
            ctx.fill(Path(roundedRect: CGRect(x: -0.05 * r, y: -1.1 * r, width: 0.1 * r, height: 0.2 * r), cornerRadius: 0.025 * r)
                .applying(around), with: .color(bolt))
        }
        disc(cx, cy, r, rim)
        disc(cx, cy, 0.8 * r, seam)
        disc(cx, cy, 0.77 * r, face)
        for i in 0..<12 {
            let a: CGFloat = (CGFloat(i) + 0.5) * .pi / 6
            disc(cx + 0.9 * r * cos(a), cy + 0.9 * r * sin(a), 0.028 * r, bolt)
        }
        disc(cx, cy, 0.4 * r, well)
        for i in 0..<5 {
            let arm = CGAffineTransform(translationX: cx, y: cy).rotated(by: 0.3 + CGFloat(i) * .pi * 0.4)
            ctx.fill(Path(CGRect(x: -0.03 * r, y: -0.5 * r, width: 0.06 * r, height: 0.5 * r)).applying(arm), with: .color(bolt))
            ctx.fill(Path(roundedRect: CGRect(x: -0.055 * r, y: -0.62 * r, width: 0.11 * r, height: 0.2 * r), cornerRadius: 0.055 * r)
                .applying(arm), with: .color(brass))
        }
        disc(cx, cy, 0.15 * r, bolt)
        disc(cx, cy, 0.07 * r, brass)
    }
}

/// A keyhole on a plate: a round top and a flared slot, in units of the plate's size around its centre.
private func keyhole(at c: CGPoint, size s: CGFloat) -> Path {
    var p = Path(ellipseIn: CGRect(x: c.x - 0.15 * s, y: c.y - 0.28 * s, width: 0.3 * s, height: 0.3 * s))
    p.addLines([CGPoint(x: c.x - 0.06 * s, y: c.y - 0.08 * s), CGPoint(x: c.x + 0.06 * s, y: c.y - 0.08 * s),
                CGPoint(x: c.x + 0.14 * s, y: c.y + 0.28 * s), CGPoint(x: c.x - 0.14 * s, y: c.y + 0.28 * s)])
    p.closeSubpath()
    return p
}

/// A round door standing ajar over a dark opening, its bolts drawn back, on a steel-blue tile.
private struct VaultIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s: CGFloat = min(size.width, size.height)
            let tile = Path(roundedRect: CGRect(x: 0, y: 0, width: s, height: s), cornerRadius: 0.24 * s, style: .continuous)
            ctx.fill(tile, with: .linearGradient(Gradient(colors: [Color(rgb: 0x6592B6), Color(rgb: 0x2A4A65)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: s, y: s)))
            func disc(_ x: CGFloat, _ r: CGFloat, _ color: UInt32) {
                ctx.fill(Path(ellipseIn: CGRect(x: (x - r) * s, y: (0.5 - r) * s, width: 2 * r * s, height: 2 * r * s)),
                         with: .color(Color(rgb: color)))
            }
            disc(0.42, 0.34, 0xA9C1D4)
            disc(0.42, 0.29, 0x0F1D28)
            for turn in [CGFloat(-0.62), 0, 0.62] {
                let place = CGAffineTransform(translationX: 0.6 * s, y: 0.5 * s).rotated(by: turn)
                ctx.fill(Path(roundedRect: CGRect(x: -0.39 * s, y: -0.04 * s, width: 0.14 * s, height: 0.08 * s), cornerRadius: 0.02 * s)
                    .applying(place), with: .color(Color(rgb: 0xE9C877)))
            }
            disc(0.6, 0.31, 0x8FAABF)
            disc(0.6, 0.28, 0xF1F6FA)
            disc(0.6, 0.19, 0xC5D5E2)
            ctx.fill(keyhole(at: CGPoint(x: 0.6 * s, y: 0.5 * s), size: 0.42 * s), with: .color(Color(rgb: 0x1B3345)))
        }
    }
}

struct PairVaultLogic {
    enum Outcome: Equatable { case match, miss, memoryMiss }

    /// Symbol index (into Theme.shapes) of each card.
    let faces: [Int]
    private(set) var matched: Set<Int> = []
    private(set) var seen: Set<Int> = []

    init(faces: [Int]) { self.faces = faces }

    static func pairCount(level: Int) -> Int { min(3 + (level - 1) / 2, 10) }

    static func deal<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> PairVaultLogic {
        let symbols = Array((0..<Theme.shapes.count).shuffled(using: &rng).prefix(pairCount(level: level)))
        return PairVaultLogic(faces: (symbols + symbols).shuffled(using: &rng))
    }

    var pairs: Int { faces.count / 2 }
    var isCleared: Bool { matched.count == faces.count }

    /// Resolves one turn of two different unmatched cards. A miss counts as a memory
    /// error only when one of the two cards had been seen before.
    mutating func turn(_ a: Int, _ b: Int) -> Outcome {
        precondition(a != b, "a turn needs two different cards")
        defer { seen.formUnion([a, b]) }
        if faces[a] == faces[b] {
            matched.formUnion([a, b])
            return .match
        }
        return seen.contains(a) || seen.contains(b) ? .memoryMiss : .miss
    }
}

struct PairVaultView: View {
    let session: GameSession

    @State private var rng = SystemRandomNumberGenerator()
    @State private var board: PairVaultLogic?
    @State private var open: [Int] = []
    @State private var boardID = 0
    @State private var missID = 0
    /// The pair just found: it keeps its open, coloured faces for a moment before it settles. Never blocks a tap.
    @State private var fresh: [Int] = []
    /// Counts penalised misses only, to shake the two cards; a first-look miss is not an error.
    @State private var wrongs = 0

    var body: some View {
        VStack(spacing: 16) {
            Text(board.map { String(localized: "Pairs left: \($0.pairs - $0.matched.count / 2)") } ?? "")
                .font(Theme.body(16).weight(.semibold))
                .foregroundStyle(.primary)
                .padding(.horizontal, 14)
                .padding(.vertical, 5)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(GameInfo.pairVault.tint.opacity(0.4), lineWidth: 1))
                .opacity(board == nil ? 0 : 1)
                .frame(height: 32)
            GeometryReader { geo in
                if let board { cards(board, size: geo.size) }
            }
        }
        .padding(16)
        .task(id: boardID) {
            if boardID > 0 {
                guard await session.sleep(0.45) else { return }
            }
            let b = PairVaultLogic.deal(level: session.level, using: &rng)
            withAnimation(Theme.motion(.snappy(duration: 0.25))) {
                board = b
                open = []
                fresh = []
            }
        }
        .task(id: fresh) {
            guard !fresh.isEmpty, await session.sleep(0.45) else { return }
            withAnimation(Theme.motion(.snappy(duration: 0.2))) { fresh = [] }
        }
        .task(id: missID) {
            guard missID > 0, await session.sleep(0.8) else { return }
            if open.count == 2 { withAnimation(Theme.motion(.snappy(duration: 0.15))) { open = [] } }
        }
    }

    private func cards(_ b: PairVaultLogic, size: CGSize) -> some View {
        let gap: CGFloat = 8
        let cols = b.faces.count <= 6 ? 3 : 4
        let rows = (b.faces.count + cols - 1) / cols
        let w = (size.width - gap * CGFloat(cols - 1)) / CGFloat(cols)
        let h = min((size.height - gap * CGFloat(rows - 1)) / CGFloat(rows), w * 1.35)
        return LazyVGrid(columns: Array(repeating: GridItem(.fixed(w), spacing: gap), count: cols), spacing: gap) {
            ForEach(b.faces.indices, id: \.self) { i in
                let faceUp = b.matched.contains(i) || open.contains(i)
                let shakes = open.count == 2 && open.contains(i) && !Theme.reduceMotion
                // The label is `lip` pt short; the style adds the lip back, so the button stays w x h.
                Button { tap(i) } label: { card(i, b, side: min(w, h)).frame(width: w, height: h - Self.lip) }
                    .buttonStyle(Sink(lip: faceUp ? .clear : GameInfo.pairVault.tint.deep.mix(with: .black, by: 0.2), down: faceUp))
                    .accessibilityIdentifier("tile.\(i)")
                    .keyframeAnimator(initialValue: 0.0, trigger: wrongs) { v, x in
                        v.offset(x: shakes ? x : 0)
                    } keyframes: { _ in
                        KeyframeTrack {
                            LinearKeyframe(6, duration: 0.04)
                            LinearKeyframe(-6, duration: 0.06)
                            LinearKeyframe(3, duration: 0.04)
                            LinearKeyframe(0, duration: 0.04)
                        }
                    }
            }
        }
        // One shadow for the whole board, not one per card.
        .compositingGroup()
        .shadow(color: .black.opacity(0.12), radius: 6, y: 3)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private static let lip: CGFloat = 3

    /// A card on a darker lip that it presses into; face-up cards stay pressed in.
    private struct Sink: ButtonStyle {
        let lip: Color
        let down: Bool
        func makeBody(configuration: Configuration) -> some View {
            let d = down || configuration.isPressed
            let s = RoundedRectangle(cornerRadius: 12, style: .continuous)
            configuration.label
                .offset(y: d ? PairVaultView.lip : 0)
                .background(lip, in: s.offset(y: PairVaultView.lip))
                .padding(.bottom, PairVaultView.lip)
                .animation(.snappy(duration: 0.1), value: d)
        }
    }

    /// Three states that share no fill: a steel door (locked), a dark box with a bright symbol (open),
    /// and a flat plate with a small grey-blue symbol (matched, out of play).
    private func card(_ i: Int, _ b: PairVaultLogic, side: CGFloat) -> some View {
        let faceUp = b.matched.contains(i) || open.contains(i)
        let isMatched = b.matched.contains(i) && !fresh.contains(i)
        let s = b.faces[i]
        let hue: Color = Theme.palette[s % Theme.palette.count]
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        return ZStack {
            if isMatched {
                shape.fill(Theme.card.opacity(0.85))
                Image(systemName: Theme.shapes[s])
                    .font(.system(size: side * 0.36))
                    .foregroundStyle(GameInfo.pairVault.ink.opacity(0.4))
            } else if faceUp {
                shape.fill(Color(rgb: 0x101E29))
                Image(systemName: Theme.shapes[s])
                    .font(.system(size: side * 0.56))
                    .foregroundStyle(LinearGradient(colors: [hue.lit, hue], startPoint: .topLeading, endPoint: .bottomTrailing))
            } else {
                BoxDoor().accessibilityElement().accessibilityLabel("Locked")
            }
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(isMatched ? GameInfo.pairVault.ink.opacity(0.25) : faceUp ? Color(rgb: 0x9DB8CC) : .white.opacity(0.22),
                                    lineWidth: faceUp && !isMatched ? 3 : 1))
        .scaleEffect(faceUp && !isMatched ? 1.03 : 1)
    }

    /// The front of a locked box. It takes no input, so every locked card is drawn exactly the same.
    private struct BoxDoor: View {
        var body: some View {
            Canvas { ctx, size in
                let tint = GameInfo.pairVault.tint
                let w = size.width, h = size.height, u = min(w, h)
                let all = Path(CGRect(origin: .zero, size: size))
                // Brushed steel: a soft band of light across the door, then fine level strokes.
                ctx.fill(all, with: .linearGradient(Gradient(colors: [tint.lit, tint, tint.lit, tint.deep]),
                                                    startPoint: .zero, endPoint: CGPoint(x: w, y: h)))
                var brushed = Path()
                for i in 1..<12 { brushed.addRect(CGRect(x: 0, y: h * CGFloat(i) / 12, width: w, height: 0.007 * u)) }
                ctx.fill(brushed, with: .color(.white.opacity(0.1)))
                // A pressed panel, two hinges on the left and a rivet in each corner.
                let panel = Path(roundedRect: CGRect(x: 0.13 * u, y: 0.13 * u, width: w - 0.26 * u, height: h - 0.26 * u), cornerRadius: 0.07 * u)
                ctx.stroke(panel, with: .color(.black.opacity(0.22)), lineWidth: 0.022 * u)
                var metal = Path()
                for y in [0.3 * h, 0.7 * h] {
                    metal.addRoundedRect(in: CGRect(x: 0.03 * u, y: y - 0.08 * u, width: 0.06 * u, height: 0.16 * u),
                                         cornerSize: CGSize(width: 0.03 * u, height: 0.03 * u))
                }
                for x in [0.2 * u, w - 0.2 * u] {
                    for y in [0.2 * u, h - 0.2 * u] {
                        metal.addEllipse(in: CGRect(x: x - 0.024 * u, y: y - 0.024 * u, width: 0.048 * u, height: 0.048 * u))
                    }
                }
                ctx.fill(metal, with: .color(.white.opacity(0.5)))
                // The lock: a round plate with a keyhole.
                let c = CGPoint(x: w / 2, y: h / 2), r: CGFloat = 0.21 * u
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)), with: .color(Color(rgb: 0xD3E0EA)))
                ctx.fill(keyhole(at: c, size: 0.42 * u), with: .color(Color(rgb: 0x1B3345)))
            }
        }
    }

    private func tap(_ i: Int) {
        guard var b = board, !b.matched.contains(i) else { return }
        // A shown miss closes on the next tap, so play never waits for it.
        if open.count == 2 { open = [] }
        guard !open.contains(i) else { return }
        withAnimation(Theme.motion(.snappy(duration: 0.15))) { open.append(i) }
        guard open.count == 2 else { return }
        switch b.turn(open[0], open[1]) {
        case .match:
            session.correct(points: 3 * session.level * b.pairs)
            fresh = open
            withAnimation(Theme.motion(.snappy(duration: 0.15))) { open = [] }
        case .miss:
            missID += 1
        case .memoryMiss:
            wrongs += 1
            session.wrong()
            missID += 1
        }
        board = b
        if b.isCleared { boardID += 1 }
    }
}
