import SwiftUI

// Ink Clash - flexibility. Paradigm: Stroop colour-word interference with cued task switching.

extension GameInfo {
    static let inkClash = GameInfo(
        id: "inkClash",
        name: String(localized: "Ink Trap"),
        area: .flexibility,
        tagline: String(localized: "Ink or word? Do not take the bait."),
        symbol: "paintpalette.fill",
        howTo: [
            HowToStep(symbol: "paintbrush.pointed.fill", title: String(localized: "Ink"),
                      text: String(localized: "A colour word appears in coloured ink. When the cue says INK, tap the colour of the ink.")),
            HowToStep(symbol: "textformat", title: String(localized: "Word"),
                      text: String(localized: "Later the cue can say WORD. Then tap the colour the word spells, whatever its ink.")),
            HowToStep(symbol: "bolt.fill", title: String(localized: "Do not take the bait"),
                      text: String(localized: "Later: more colours, more clashes between word and ink, and a cue that switches without warning.")),
        ],
        // ~46 correct at ~1.2 s each with ~4 slips, level peaks near 11: average level ~6 -> 46 x 10 x 6 = 2760
        refScore: 2800,
        makeView: { AnyView(InkClashView(session: $0)) }
    )
}

struct InkClashLogic {
    enum Cue: Equatable { case ink, word }

    struct Trial: Equatable {
        var word: Int
        var ink: Int
        var cue: Cue
        /// Palette indices shown as answer buttons, in palette order. Always contains word and ink.
        var options: [Int]
        var answer: Int { cue == .ink ? ink : word }
    }

    static func colorCount(level: Int) -> Int {
        switch level {
        case ..<3: 2
        case ..<5: 3
        case ..<8: 4
        case ..<10: 5
        case ..<12: 6
        // Cue switching starts at 12: drop back to 4 colours and grow again.
        default: min(4 + (level - 12) / 3, 6)
        }
    }

    static func congruentChance(level: Int) -> Double { level <= 3 ? 0.65 : 0.2 }
    static func cueSwitches(level: Int) -> Bool { level >= 12 }

    static func trial<R: RandomNumberGenerator>(level: Int, using rng: inout R) -> Trial {
        let n = colorCount(level: level)
        let options = Array(Array(0..<Theme.palette.count).shuffled(using: &rng).prefix(n)).sorted()
        let ink = options.randomElement(using: &rng)!
        var word = ink
        if Double.random(in: 0..<1, using: &rng) >= congruentChance(level: level) {
            word = options.filter { $0 != ink }.randomElement(using: &rng)!
        }
        let cue: Cue = cueSwitches(level: level) && Bool.random(using: &rng) ? .word : .ink
        return Trial(word: word, ink: ink, cue: cue, options: options)
    }
}

struct InkClashView: View {
    let session: GameSession
    @State private var rng = SystemRandomNumberGenerator()
    @State private var trial: InkClashLogic.Trial?
    @State private var trialID = 0

    var body: some View {
        VStack(spacing: 20) {
            Spacer(minLength: 8)
            if let trial {
                cueLabel(trial.cue)
                Text(Theme.paletteNames[trial.word])
                    .font(Theme.title(56))
                    .foregroundStyle(Theme.palette[trial.ink])
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .frame(maxWidth: .infinity, minHeight: 160)
                    .card()
                    .id(trialID)
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
                    .accessibilityIdentifier("inkClash.word")
            }
            Spacer(minLength: 8)
            if let trial {
                buttons(trial.options)
                    .inkClashShake(session.wrongCount)
            }
        }
        .padding(16)
        .task { deal() }
    }

    /// INK is a solid pill, WORD an outlined one. Both neutral grey: a coloured cue would be one more ink to ignore.
    private func cueLabel(_ cue: InkClashLogic.Cue) -> some View {
        let ink = cue == .ink
        return Label(ink ? "INK" : "WORD", systemImage: ink ? "drop.fill" : "textformat")
            .font(Theme.title(24))
            .foregroundStyle(ink ? Color.white : Color.primary)
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
            .background(ink ? AnyShapeStyle(Theme.gradient(Color(.systemGray))) : AnyShapeStyle(Theme.card), in: Capsule())
            .overlay(Capsule().strokeBorder(.primary.opacity(ink ? 0 : 0.8), lineWidth: 2))
            .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
            .accessibilityIdentifier("inkClash.cue")
    }

    private func buttons(_ options: [Int]) -> some View {
        let split = options.count <= 3 ? options.count : (options.count + 1) / 2
        let rows = [Array(options[..<split]), Array(options[split...])].filter { !$0.isEmpty }
        return VStack(spacing: 12) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 12) {
                    ForEach(row, id: \.self) { c in
                        Button { answer(c) } label: {
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(Theme.gradient(Theme.palette[c]))
                                    .frame(width: 16, height: 16)
                                    .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                                Text(Theme.paletteNames[c])
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.6)
                            }
                            .padding(.horizontal, 8)
                        }
                        .buttonStyle(ChoiceButtonStyle(tint: Color(.systemGray)))
                        .accessibilityIdentifier("answer.\(Theme.paletteIDs[c])")
                    }
                }
            }
        }
    }

    private func deal() {
        let t = InkClashLogic.trial(level: session.level, using: &rng)
        withAnimation(Theme.motion(.snappy(duration: 0.18))) {
            trial = t
            trialID += 1
        }
    }

    private func answer(_ color: Int) {
        guard let trial else { return }
        if color == trial.answer { session.correct() } else { session.wrong() }
        deal()
    }
}

private extension View {
    /// A short sideways shake (under 0.2 s) each time `trigger` changes. Display only.
    func inkClashShake(_ trigger: Int) -> some View {
        let still = Theme.reduceMotion
        return keyframeAnimator(initialValue: CGFloat(0), trigger: trigger) { content, x in
            content.offset(x: still ? 0 : x)
        } keyframes: { _ in
            KeyframeTrack {
                LinearKeyframe(7, duration: 0.04)
                LinearKeyframe(-7, duration: 0.06)
                LinearKeyframe(3.5, duration: 0.05)
                LinearKeyframe(0, duration: 0.04)
            }
        }
    }
}
