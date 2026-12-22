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
        makeView: { AnyView(InkClashView(session: $0)) },
        art: GameArt(tint: Color(rgb: 0xA8338C), ink: .dual(0x731C5F, 0xF2B4E0),
                     backdrop: { PaintStudioBackdrop() }, icon: { PaintStudioIcon() })
    )
}

// MARK: - World: a paint studio

/// Colours of the board's furniture. Greys and one dusty magenta only: a brighter paint would be one more ink to ignore.
private enum Studio {
    static let wood = Color.dual(0xC9BFC4, 0x574D53)
    static let frame = Color.dual(0xDDD5D9, 0x423A3F)
    /// The sheet under the word, dark in both modes: yellow and orange cannot be read on white.
    static let sheet = Color(rgb: 0x2B2230)
    static let paint = Color.dual(0xAD7A9F, 0x8C5F80)
    /// Answer buttons and the INK cue: white text and any paint dab stand out on it.
    static let slate = Color.dual(0x645B61, 0x625960)

    /// Paint running down from a straight top edge: one rounded run per length, rounded notches between them.
    static func run(x: CGFloat, y: CGFloat, width: CGFloat, notch: CGFloat, lengths: [CGFloat]) -> Path {
        let r: CGFloat = width / 2, g: CGFloat = width / 4
        var p = Path()
        var left: CGFloat = x
        p.move(to: CGPoint(x: x, y: y))
        for (i, length) in lengths.enumerated() {
            p.addArc(center: CGPoint(x: left + r, y: y + length - r), radius: r,
                     startAngle: .degrees(180), endAngle: .degrees(0), clockwise: true)
            left += width
            if i < lengths.count - 1 {
                p.addArc(center: CGPoint(x: left + g, y: y + notch + g), radius: g,
                         startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
                left += 2 * g
            }
        }
        p.addLine(to: CGPoint(x: left, y: y))
        p.closeSubpath()
        return p
    }
}

/// Pale paint running down the wall from both top corners, a workbench along the bottom with a dripping tin
/// on the left and a jar of brushes on the right. Dusty magenta and warm greys only.
/// Everything is sized by the short side and pinned to an edge, so it fits a card header and an iPad alike.
private struct PaintStudioBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        LinearGradient(colors: [tone(0xF8F4F7, 0x191318), tone(0xECE2E9, 0x281D26)], startPoint: .top, endPoint: .bottom)
            .overlay { Canvas { ctx, size in draw(ctx, size) } }
    }

    private func tone(_ light: UInt32, _ dark: UInt32) -> Color { Color(rgb: scheme == .dark ? dark : light) }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height, u = min(w, h)
        let wash = tone(0xEADAE5, 0x30212D), paint = tone(0xB989AC, 0x7C5371), deep = tone(0x9C6C8F, 0x5D3C54)
        let steel = tone(0xD3CACF, 0x4F464C), pale = tone(0xF4EFF2, 0x6A6067), wood = tone(0xBFB4BA, 0x5A5056)
        func oval(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
            Path(ellipseIn: CGRect(x: x - rx, y: y - ry, width: 2 * rx, height: 2 * ry))
        }

        // Old paint on the wall, close to the wall's own colour because the score and time sit over it.
        let left = Studio.run(x: -0.03 * u, y: 0, width: 0.055 * u, notch: 0.16 * u, lengths: [0.62 * u, 0.36 * u, 0.24 * u])
        let right = Studio.run(x: -0.035 * u, y: 0, width: 0.055 * u, notch: 0.13 * u, lengths: [0.5 * u, 0.7 * u, 0.29 * u, 0.2 * u])
        ctx.fill(left, with: .color(wash))
        ctx.fill(right.applying(CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: w, ty: 0)), with: .color(wash))

        // The bench: a worn top and a front that a spill runs down.
        let bench: CGFloat = h - 0.13 * u
        ctx.fill(Path(CGRect(x: 0, y: bench - 0.03 * u, width: w, height: 0.05 * u)), with: .color(steel))
        ctx.fill(Path(CGRect(x: 0, y: bench + 0.02 * u, width: w, height: h - bench)), with: .color(wood))
        ctx.fill(oval(0.47 * u, bench + 0.004 * u, 0.13 * u, 0.016 * u), with: .color(paint))
        ctx.fill(Studio.run(x: 0.39 * u, y: bench + 0.008 * u, width: 0.03 * u, notch: 0.022 * u,
                            lengths: [0.06 * u, 0.1 * u, 0.05 * u, 0.075 * u]), with: .color(paint))

        /// A brush standing head up in the jar, leaning by `lean`. Flat brushes end square, round ones in a point.
        func brush(_ foot: CGPoint, lean: CGFloat, long: CGFloat, half: CGFloat, flat: Bool, _ head: Color) {
            let place = CGAffineTransform(translationX: foot.x, y: foot.y).rotated(by: lean)
            let top: CGFloat = -long * u, a: CGFloat = half * u
            var stick = Path(), tip = Path()
            stick.addLines([CGPoint(x: -0.4 * a, y: 0), CGPoint(x: -0.7 * a, y: top + 0.13 * u),
                            CGPoint(x: 0.7 * a, y: top + 0.13 * u), CGPoint(x: 0.4 * a, y: 0)])
            tip.move(to: CGPoint(x: -a, y: top + 0.09 * u))
            if flat {
                tip.addLines([CGPoint(x: -a, y: top + 0.09 * u), CGPoint(x: -1.15 * a, y: top + 0.01 * u),
                              CGPoint(x: 1.15 * a, y: top), CGPoint(x: a, y: top + 0.09 * u)])
            } else {
                tip.addQuadCurve(to: CGPoint(x: 0.2 * a, y: top), control: CGPoint(x: -1.7 * a, y: top + 0.045 * u))
                tip.addQuadCurve(to: CGPoint(x: a, y: top + 0.09 * u), control: CGPoint(x: 1.7 * a, y: top + 0.055 * u))
            }
            ctx.fill(stick.applying(place), with: .color(wood))
            ctx.fill(tip.applying(place), with: .color(head))
            ctx.fill(Path(CGRect(x: -a, y: top + 0.085 * u, width: 2 * a, height: 0.05 * u)).applying(place), with: .color(steel))
        }
        let jar = CGRect(x: w - 0.24 * u, y: bench - 0.18 * u, width: 0.17 * u, height: 0.18 * u)
        let foot = CGPoint(x: jar.midX, y: jar.maxY - 0.02 * u)
        brush(foot, lean: -0.26, long: 0.44, half: 0.018, flat: false, deep)
        brush(foot, lean: 0.24, long: 0.42, half: 0.024, flat: true, paint)
        brush(foot, lean: -0.03, long: 0.53, half: 0.03, flat: true, deep)
        // Glass with murky rinsing water in it.
        ctx.fill(Path(roundedRect: jar, cornerRadius: 0.025 * u), with: .color(pale.opacity(0.55)))
        ctx.fill(Path(roundedRect: CGRect(x: jar.minX + 0.012 * u, y: jar.minY + 0.07 * u, width: 0.146 * u, height: 0.098 * u),
                      cornerRadius: 0.016 * u), with: .color(paint.opacity(0.6)))
        ctx.fill(Path(roundedRect: CGRect(x: jar.minX - 0.008 * u, y: jar.minY, width: 0.186 * u, height: 0.022 * u),
                      cornerRadius: 0.011 * u), with: .color(pale))

        // The tin: a stirring stick, an open mouth, and paint over the lip.
        let tin = CGRect(x: 0.06 * u, y: bench - 0.2 * u, width: 0.23 * u, height: 0.2 * u)
        let stir = CGAffineTransform(translationX: 0.18 * u, y: tin.minY + 0.01 * u).rotated(by: 0.3)
        ctx.fill(Path(roundedRect: CGRect(x: -0.014 * u, y: -0.24 * u, width: 0.028 * u, height: 0.25 * u), cornerRadius: 0.01 * u).applying(stir),
                 with: .color(wood))
        ctx.fill(Path(roundedRect: tin, cornerRadius: 0.012 * u), with: .color(steel))
        ctx.fill(Path(CGRect(x: tin.minX, y: tin.maxY - 0.035 * u, width: tin.width, height: 0.012 * u)), with: .color(wood))
        ctx.fill(oval(tin.midX, tin.minY, 0.123 * u, 0.03 * u), with: .color(pale))
        ctx.fill(oval(tin.midX, tin.minY, 0.106 * u, 0.021 * u), with: .color(deep))
        ctx.fill(Studio.run(x: tin.minX + 0.02 * u, y: tin.minY + 0.012 * u, width: 0.032 * u, notch: 0.035 * u,
                            lengths: [0.09 * u, 0.15 * u, 0.07 * u]), with: .color(paint))
        // The stick again where it goes into the paint, in front of the far lip.
        ctx.fill(Path(CGRect(x: -0.014 * u, y: -0.05 * u, width: 0.028 * u, height: 0.055 * u)).applying(stir), with: .color(wood))
    }
}

/// A broad decorator's brush held head down, its load of pale paint starting to run, on a magenta tile.
private struct PaintStudioIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let s: CGFloat = min(size.width, size.height)
            let tile = Path(roundedRect: CGRect(x: 0, y: 0, width: s, height: s), cornerRadius: 0.24 * s, style: .continuous)
            ctx.fill(tile, with: .linearGradient(Gradient(colors: [Color(rgb: 0xB9569F), Color(rgb: 0x6A1F57)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: s, y: s)))
            // Handle: narrow grip, wide shoulders.
            var handle = Path()
            handle.move(to: CGPoint(x: 0.43 * s, y: 0.12 * s))
            handle.addQuadCurve(to: CGPoint(x: 0.57 * s, y: 0.12 * s), control: CGPoint(x: 0.5 * s, y: 0.05 * s))
            handle.addCurve(to: CGPoint(x: 0.74 * s, y: 0.43 * s), control1: CGPoint(x: 0.55 * s, y: 0.4 * s), control2: CGPoint(x: 0.7 * s, y: 0.32 * s))
            handle.addLine(to: CGPoint(x: 0.26 * s, y: 0.43 * s))
            handle.addCurve(to: CGPoint(x: 0.43 * s, y: 0.12 * s), control1: CGPoint(x: 0.3 * s, y: 0.32 * s), control2: CGPoint(x: 0.45 * s, y: 0.4 * s))
            ctx.fill(handle, with: .color(Color(rgb: 0xFBF7FA)))
            ctx.fill(Path(ellipseIn: CGRect(x: 0.475 * s, y: 0.125 * s, width: 0.05 * s, height: 0.05 * s)), with: .color(Color(rgb: 0x8A3674)))
            ctx.fill(Path(CGRect(x: 0.23 * s, y: 0.42 * s, width: 0.54 * s, height: 0.09 * s)), with: .color(Color(rgb: 0x4A3543)))
            ctx.fill(Path(CGRect(x: 0.25 * s, y: 0.51 * s, width: 0.5 * s, height: 0.11 * s)), with: .color(Color(rgb: 0xD5C8D0)))
            ctx.fill(Studio.run(x: 0.25 * s, y: 0.6 * s, width: 0.125 * s, notch: 0.09 * s, lengths: [0.19 * s, 0.31 * s, 0.23 * s]),
                     with: .color(Color(rgb: 0xF3C3E3)))
        }
    }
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
                    .minimumScaleFactor(0.3)
                    .padding(.horizontal, 14)
                    .frame(maxWidth: .infinity, minHeight: 176)
                    .overlay(alignment: .bottom) { ColorMark(color: trial.ink, size: 34).padding(.bottom, 10) }
                    .background(Studio.sheet)
                    .id(trialID)
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
                    .accessibilityIdentifier("inkClash.word")
                    .padding(8)
                    .background { EaselFrame() }
            }
            Spacer(minLength: 8)
            if let trial {
                buttons(trial.options)
                    .inkClashShake(session.wrongCount)
            }
        }
        .padding(16)
        .background { EaselLegs().fill(Studio.wood).accessibilityHidden(true) }
        .task { deal() }
    }

    /// Two splayed legs and their hinge, from the top of the board to the floor behind the buttons.
    private struct EaselLegs: Shape {
        func path(in rect: CGRect) -> Path {
            let mid: CGFloat = rect.midX, spread: CGFloat = 0.27 * rect.width
            var p = Path()
            for side in [CGFloat(-1), 1] {
                // Both legs run clockwise like the hinge, so the overlaps stay filled.
                let top: CGFloat = mid + side * 10, foot: CGFloat = mid + side * spread
                p.addLines([CGPoint(x: top - 6, y: rect.minY + 6), CGPoint(x: top + 6, y: rect.minY + 6),
                            CGPoint(x: foot + 6, y: rect.maxY), CGPoint(x: foot - 6, y: rect.maxY)])
                p.closeSubpath()
            }
            p.addRect(CGRect(x: mid - 19, y: rect.minY + 14, width: 38, height: 9))
            return p
        }
    }

    /// Holds the sheet with the word: a plain grey stretcher, a clamp above and a paint-splashed ledge below.
    /// The paint stays under the ledge, so the sheet itself is bare.
    private struct EaselFrame: View {
        var body: some View {
            RoundedRectangle(cornerRadius: 6).fill(Studio.frame)
                .shadow(color: .black.opacity(0.14), radius: 8, y: 5)
                .overlay(alignment: .top) {
                    RoundedRectangle(cornerRadius: 3).fill(Studio.wood).frame(width: 44, height: 14).offset(y: -8)
                }
                .overlay(alignment: .bottom) {
                    Canvas { ctx, size in
                        ctx.fill(Path(roundedRect: CGRect(x: 0, y: 0, width: size.width, height: 12), cornerRadius: 4), with: .color(Studio.wood))
                        ctx.fill(Studio.run(x: 26, y: 0, width: 9, notch: 8, lengths: [17, 30, 21]), with: .color(Studio.paint))
                        ctx.fill(Studio.run(x: size.width - 62, y: 0, width: 9, notch: 7, lengths: [20, 15]), with: .color(Studio.paint))
                    }
                    .frame(height: 32)
                    .offset(y: 32)
                }
                .accessibilityHidden(true)
        }
    }

    /// INK is a solid pill with a drop, WORD an outlined square-cut label with letters: symbol, shape and fill all differ.
    /// Both neutral grey: a coloured cue would be one more ink to ignore.
    private func cueLabel(_ cue: InkClashLogic.Cue) -> some View {
        let ink = cue == .ink
        let plate = RoundedRectangle(cornerRadius: ink ? 22 : 8)
        return HStack(spacing: 10) {
            Image(systemName: ink ? "drop.fill" : "textformat").font(.system(size: 28, weight: .bold)).accessibilityHidden(true)
            Text(ink ? "INK" : "WORD").font(Theme.title(24)).lineLimit(1).minimumScaleFactor(0.5)
        }
        .foregroundStyle(ink ? Color.white : Color.primary)
        .padding(.horizontal, 20)
        .frame(minHeight: 48)
        .background(ink ? Studio.slate : Theme.card, in: plate)
        .overlay(plate.strokeBorder(ink ? Color.white.opacity(0.25) : Color.primary.opacity(0.8), lineWidth: ink ? 1 : 3))
        .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
        .accessibilityElement(children: .combine)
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
                            // The dab sits above the name, so a long colour name gets the button's full width.
                            VStack(spacing: 2) {
                                // White under the paint, not stroked over it: a stroke would cast the label's shadow on the colour.
                                Capsule()
                                    .fill(Theme.palette[c])
                                    .padding(2)
                                    .background(.white, in: Capsule())
                                    .frame(width: 42, height: 20)
                                    .overlay { ColorMark(color: c, size: 19) }
                                Text(Theme.paletteNames[c])
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.4)
                                    .frame(height: 26)
                            }
                            .padding(.horizontal, 8)
                        }
                        .buttonStyle(ChoiceButtonStyle(tint: Studio.slate))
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
