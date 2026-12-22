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
        makeView: { AnyView(PairVaultView(session: $0)) }
    )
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
    /// Counts penalised misses only, to shake the two cards; a first-look miss is not an error.
    @State private var wrongs = 0

    var body: some View {
        VStack(spacing: 16) {
            Text(board.map { "Pairs left: \($0.pairs - $0.matched.count / 2)" } ?? "")
                .font(Theme.body(16).weight(.semibold))
                .foregroundStyle(.primary)
                .padding(.horizontal, 14)
                .padding(.vertical, 5)
                .background(Area.memory.color.opacity(0.14), in: Capsule())
                .overlay(Capsule().strokeBorder(Area.memory.color.opacity(0.25), lineWidth: 1))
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
            }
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
                Button { tap(i) } label: { card(i, b, width: w).frame(width: w, height: h - Self.lip) }
                    .buttonStyle(Sink(lip: faceUp ? .clear : Area.memory.color.deep.mix(with: .black, by: 0.2), down: faceUp))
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

    private func card(_ i: Int, _ b: PairVaultLogic, width: CGFloat) -> some View {
        let isMatched = b.matched.contains(i)
        let faceUp = isMatched || open.contains(i)
        let s = b.faces[i]
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        return ZStack {
            if faceUp {
                shape.fill(Theme.card)
                Image(systemName: Theme.shapes[s])
                    .font(.system(size: width * 0.42))
                    .foregroundStyle(Theme.gradient(Theme.palette[s % Theme.palette.count]))
            } else {
                // The back, in the style of the home cards: a gradient with two soft circles.
                shape.fill(Theme.gradient(Area.memory.color))
                Circle().fill(.white.opacity(0.14)).frame(width: width * 0.8, height: width * 0.8)
                    .offset(x: width * 0.38, y: -width * 0.42)
                Circle().fill(.white.opacity(0.10)).frame(width: width * 0.45, height: width * 0.45)
                    .offset(x: -width * 0.36, y: width * 0.5)
                Image(systemName: "lock.fill")
                    .font(.system(size: width * 0.22))
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(faceUp ? Color.primary.opacity(0.06) : .white.opacity(0.22), lineWidth: 1))
        .opacity(isMatched ? 0.45 : 1)
        .scaleEffect(faceUp && !isMatched ? 1.03 : 1)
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
