import SwiftUI

// Back Track - memory. Paradigm: n-back (does this item match the one N steps earlier?).

extension GameInfo {
    static let backTrack = GameInfo(
        id: "backTrack",
        name: String(localized: "Rewind"),
        area: .memory,
        tagline: String(localized: "Match the symbol from N steps back."),
        symbol: "arrow.uturn.backward.circle.fill",
        howTo: [
            HowToStep(symbol: "rectangle.stack.fill", title: String(localized: "A stream of symbols"),
                      text: String(localized: "Symbols arrive one at a time. Just memorise the first few.")),
            HowToStep(symbol: "2.circle.fill", title: String(localized: "Look N steps back"),
                      text: String(localized: "In 2-back, fling the card right if the symbol matches the one two steps earlier. Otherwise fling it left.")),
            HowToStep(symbol: "timer", title: String(localized: "Answer in time"),
                      text: String(localized: "Each symbol waits only so long. Later: more symbols, near misses and a bigger N.")),
        ],
        // ~38 right in 60 s: 21 at 2-back mean L4 (21*5*4*2 = 840) + 17 at 3-back mean L10 (17*5*10*3 = 2550) = 3390
        refScore: 3400,
        makeView: { AnyView(BackTrackView(session: $0)) }
    )
}

struct BackTrackLogic {
    struct Item: Equatable {
        let symbol: Int
        let n: Int
        /// nil for the first N items of a stream: nothing to compare yet.
        let isMatch: Bool?
    }

    private(set) var history: [Int] = []
    private(set) var n = 0

    static func back(level: Int) -> Int { level <= 7 ? 2 : level <= 14 ? 3 : 4 }
    /// 4 symbols at the start of each N band, one more per level inside it.
    static func symbolCount(level: Int) -> Int { 4 + (level - 1) % 7 }
    static func usesLures(level: Int) -> Bool { level >= 4 }
    static func deadline(level: Int) -> Double { max(1.5, 3.2 - 0.09 * Double(level)) }

    /// A rise in N starts a new stream; a drop keeps the history, which already reaches N back.
    mutating func next<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Item {
        let n = Self.back(level: level), count = Self.symbolCount(level: level)
        if n > self.n { history = [] }
        self.n = n
        guard history.count >= n else {
            let s = Int.random(in: 0..<count, using: &rng)
            history.append(s)
            return Item(symbol: s, n: n, isMatch: nil)
        }
        let target = history[history.count - n]
        let roll = Double.random(in: 0..<1, using: &rng)
        var symbol: Int
        if roll < 0.33 {
            symbol = target
        } else {
            // Lures: the item N-1 or N+1 back, which feels familiar but is not the answer.
            var lures = [history[history.count - n + 1]]
            if history.count > n { lures.append(history[history.count - n - 1]) }
            lures.removeAll { $0 == target }
            if Self.usesLures(level: level), roll < 0.6, let lure = lures.randomElement(using: &rng) {
                symbol = lure
            } else {
                // target may be >= count after a level drop; the modulo result then differs from it too.
                symbol = (target + Int.random(in: 1..<count, using: &rng)) % count
            }
        }
        history.append(symbol)
        return Item(symbol: symbol, n: n, isMatch: symbol == target)
    }
}

struct BackTrackView: View {
    let session: GameSession

    @State private var logic = BackTrackLogic()
    @State private var rng = SystemRandomNumberGenerator()
    @State private var item: BackTrackLogic.Item?
    @State private var itemID = 0
    @State private var shownN = 0
    @State private var announcing = false
    @State private var answerable = false
    @State private var dealtAt: TimeInterval = 0
    /// Bumped when a fling is ignored, so the card snaps back instead of staying off-screen.
    @State private var resets = 0

    /// The banner and the first N items of a stream are not answerable: no edge labels then.
    private var memorising: Bool { announcing || item?.isMatch == nil }

    var body: some View {
        VStack(spacing: 20) {
            Text("\(shownN)-BACK")
                .font(Theme.title(20))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.18), radius: 1, y: 1)
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
                .background(Theme.gradient(Area.memory.color), in: Capsule())
                .overlay(Capsule().strokeBorder(.white.opacity(0.22), lineWidth: 1))
                .shadow(color: Area.memory.color.opacity(0.35), radius: 6, y: 3)
                .opacity(shownN == 0 ? 0 : 1)
                .contentTransition(.numericText())
                .accessibilityIdentifier("backtrack.n")
            SwipeSurface(labels: memorising ? [:] : [.left: "No match", .right: "Match"],
                         tint: Area.memory.color, isEnabled: answerable, id: [itemID, resets],
                         onSwipe: { answer($0 == .right) }) {
                if announcing {
                    VStack(spacing: 12) {
                        Text("\(shownN)-back")
                            .font(Theme.title(44))
                            .foregroundStyle(Theme.gradient(Area.memory.color))
                            .shadow(color: Area.memory.color.opacity(0.3), radius: 4, y: 3)
                        Text("Match the symbol from \(shownN) steps ago")
                            .font(Theme.body())
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(24)
                    .frame(maxWidth: 300)
                    .background { Face(radius: 28, deco: 140) }
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
                } else if let item {
                    let hue = Theme.palette[item.symbol % Theme.palette.count]
                    Image(systemName: Theme.shapes[item.symbol % Theme.shapes.count])
                        .font(.system(size: 120))
                        .foregroundStyle(Theme.gradient(hue))
                        .shadow(color: hue.deep.opacity(0.35), radius: 6, y: 4)
                        .frame(width: 190, height: 320)
                        .background { Face(radius: 28, deco: 150) }
                        .id(itemID)
                        .transition(.asymmetric(insertion: .scale(scale: 0.9).combined(with: .opacity), removal: .opacity))
                }
            }
            .accessibilityIdentifier("swipe.surface")
            Text(prompt)
                .font(Theme.body(16).weight(.semibold))
                .foregroundStyle(.primary)
                .padding(.horizontal, 14)
                .padding(.vertical, 5)
                .background(Area.memory.color.opacity(0.14), in: Capsule())
                .overlay(Capsule().strokeBorder(Area.memory.color.opacity(0.25), lineWidth: 1))
                .opacity(prompt.isEmpty ? 0 : 1)
                .frame(height: 32)
        }
        .padding(16)
        .task(id: itemID) { await step() }
    }

    /// Raised card: card colour, two faint tint circles in the corners, hairline edge, soft shadow.
    private struct Face: View {
        var radius: CGFloat
        var deco: CGFloat
        var body: some View {
            let s = RoundedRectangle(cornerRadius: radius, style: .continuous)
            let tint = Area.memory.color
            s.fill(Theme.card)
                .overlay(alignment: .topTrailing) {
                    Circle().fill(tint.opacity(0.08)).frame(width: deco, height: deco).offset(x: deco * 0.35, y: -deco * 0.35)
                }
                .overlay(alignment: .bottomLeading) {
                    Circle().fill(tint.opacity(0.06)).frame(width: deco * 0.6, height: deco * 0.6).offset(x: -deco * 0.2, y: deco * 0.2)
                }
                .clipShape(s)
                .overlay(s.strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
                .shadow(color: .black.opacity(0.10), radius: 12, y: 6)
        }
    }

    private var prompt: String {
        guard !announcing, let item else { return "" }
        if item.isMatch == nil { return "Remember \(min(logic.history.count, item.n)) of \(item.n)" }
        return "Same as \(item.n) back?"
    }

    private func step() async {
        let level = session.level
        let next = logic.next(level: level, using: &rng)
        if next.n != shownN {
            // A drop in N keeps the stream (no memorise phase), so its banner is brief.
            let banner = next.n > shownN ? 1.4 : 0.6
            withAnimation(Theme.motion(.snappy(duration: 0.2))) {
                announcing = true
                shownN = next.n
            }
            guard await session.sleep(banner) else { return }
            withAnimation(Theme.motion(.snappy(duration: 0.2))) { announcing = false }
        }
        withAnimation(Theme.motion(.spring(duration: 0.18, bounce: 0.35))) { item = next }
        dealtAt = session.elapsed
        answerable = next.isMatch != nil
        guard await session.sleep(next.isMatch == nil ? 0.9 : BackTrackLogic.deadline(level: level)) else { return }
        if answerable {
            answerable = false
            session.wrong()
        }
        itemID += 1
    }

    private func answer(_ match: Bool) {
        // A second answer straight after a deal was meant for the symbol before it.
        guard answerable, let item, let isMatch = item.isMatch, session.elapsed - dealtAt >= 0.15 else { resets += 1; return }
        answerable = false
        if match == isMatch { session.correct(points: 5 * session.level * item.n) } else { session.wrong() }
        itemID += 1
    }
}
