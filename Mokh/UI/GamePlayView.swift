import SwiftUI
import SwiftData

/// Hosts one game: how-to pages, practice round (first time), countdown, the round, results.
struct GamePlayView: View {
    let game: GameInfo

    enum Stage: Equatable { case howTo, countdown, playing, results }
    @State private var showHowTo = false

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Query private var records: [PlayRecord]
    @AppStorage private var seenHowTo: Bool

    @State private var stage: Stage = .countdown
    @State private var session = GameSession()
    @State private var practice = false
    @State private var earlier: [Play] = []

    init(game: GameInfo) {
        self.game = game
        let id = game.id
        _records = Query(filter: #Predicate<PlayRecord> { $0.gameID == id }, sort: \PlayRecord.date)
        _seenHowTo = AppStorage(wrappedValue: false, "howto.\(game.id)")
    }

    var body: some View {
        ZStack {
            Backdrop(tint: game.area.color)
            switch stage {
            case .howTo:
                HowToView(game: game, firstTime: !seenHowTo, close: { dismiss() }) { wantsPractice in
                    seenHowTo = true
                    begin(practice: wantsPractice)
                }
            case .countdown:
                CountdownView(color: game.area.color, label: practice ? "Practice" : game.name) {
                    stage = .playing
                    session.start()
                    // Ask UIKit, not the environment: a cover presented at launch can hold a stale scenePhase.
                    if UIApplication.shared.applicationState == .background { session.pause() }
                }
                .id(session.id)
            case .playing:
                playing
            case .results:
                ResultsView(game: game, session: session, earlier: earlier,
                            again: { begin(practice: false) }, done: { dismiss() })
            }
        }
        .onAppear { if seenHowTo || Launch.openGame != nil { begin(practice: false) } else { stage = .howTo } }
        .onChange(of: session.isOver) { _, over in if over { roundEnded() } }
        .onChange(of: scenePhase) { _, p in if p != .active { session.pause() } }
    }

    private var playing: some View {
        VStack(spacing: 0) {
            GameHUD(game: game, session: session, quit: { session.finish(); dismiss() },
                    help: { session.finish(); stage = .howTo })
            ZStack {
                game.makeView(session)
                    .id(session.id)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .allowsHitTesting(session.isRunning)
                FeedbackFlash(feedback: session.feedback)
                if session.phase == .paused {
                    PauseOverlay(resume: { session.resume() },
                                 restart: { let practice = session.isPractice; session.finish(); begin(practice: practice) },
                                 howTo: { showHowTo = true },
                                 quit: { session.finish(); dismiss() })
                        .accessibilityIdentifier("pause.overlay")
                        // The round stays paused underneath; Play there resumes it.
                        .sheet(isPresented: $showHowTo) {
                            HowToView(game: game, firstTime: false, close: { showHowTo = false }) { _ in
                                showHowTo = false
                                session.resume()
                            }
                            .background(Backdrop(tint: game.area.color))
                        }
                }
            }
        }
    }

    private func begin(practice: Bool) {
        self.practice = practice
        earlier = records.map(\.play)
        session = practice
            ? GameSession(duration: Launch.uiTest ? 2 : 20, isPractice: true)
            : GameSession(duration: Launch.roundSeconds ?? (Launch.uiTest ? 5 : game.duration), startLevel: Launch.startLevel ?? Stats.level(for: earlier))
        stage = .countdown
    }

    private func roundEnded() {
        // Only a round that ran its full clock counts: quitting mid-round saves nothing.
        guard stage == .playing, session.timeRemaining == 0 else { return }
        if session.isPractice {
            begin(practice: false)
            return
        }
        context.insert(PlayRecord(gameID: game.id, score: session.score, correct: session.correctCount,
                                  wrong: session.wrongCount, peakLevel: session.peakLevel,
                                  endLevel: session.level, bestStreak: session.bestStreak))
        try? context.save()
        stage = .results
    }
}

// MARK: - HUD

struct GameHUD: View {
    let game: GameInfo
    let session: GameSession
    let quit: () -> Void
    let help: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Button { session.pause() } label: {
                    Image(systemName: "pause.fill")
                        .frame(width: 44, height: 44)
                        .background(Theme.card, in: Circle())
                        .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                }
                .accessibilityLabel("Pause")
                Spacer()
                VStack(spacing: 0) {
                    Text("\(session.score)")
                        .font(Theme.number(28))
                        .contentTransition(.numericText())
                        .animation(.snappy, value: session.score)
                        .accessibilityIdentifier("hud.score")
                    Text(session.isPractice ? "PRACTICE" : "LEVEL \(session.level)")
                        .font(.caption2.weight(.heavy))
                        .foregroundStyle(game.area.color)
                        .padding(.horizontal, 8).padding(.vertical, 2)
                        .background(game.area.color.opacity(0.14), in: Capsule())
                        .contentTransition(.numericText())
                        .animation(.snappy, value: session.level)
                }
                Spacer()
                Text(timeText)
                    .font(Theme.number(18))
                    .frame(width: 56, height: 40, alignment: .trailing)
                    .accessibilityIdentifier("hud.time")
            }
            .foregroundStyle(.primary)
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.primary.opacity(0.08))
                    Capsule().fill(Theme.gradient(game.area.color))
                        .frame(width: max(8, g.size.width * (1 - session.progress)))
                        .shadow(color: game.area.color.opacity(0.5), radius: 4)
                }
            }
            .frame(height: 8)
            .accessibilityElement()
            .accessibilityLabel("Time left")
            .accessibilityValue("\(Int(((1 - session.progress) * 100).rounded()))%")
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
        .padding(.bottom, 8)
    }

    private var timeText: String {
        let s = Int(session.timeRemaining.rounded(.up))
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}

struct FeedbackFlash: View {
    let feedback: GameSession.Feedback?
    @State private var visible = false

    var body: some View {
        // A soft glow in from the edges, so it never covers the stimulus.
        Rectangle()
            .strokeBorder((feedback?.isCorrect ?? true) ? Theme.good : Theme.bad, lineWidth: 18)
            .blur(radius: 14)
            .opacity(visible ? 1 : 0)
            .ignoresSafeArea(edges: .bottom)
            .allowsHitTesting(false)
            .onChange(of: feedback) { _, _ in
                visible = true
                withAnimation(.easeOut(duration: 0.35)) { visible = false }
            }
            .sensoryFeedback(trigger: feedback) { _, new in
                new.map { $0.isCorrect ? .impact(weight: .light) : .error }
            }
    }
}

struct PauseOverlay: View {
    let resume: () -> Void
    let restart: () -> Void
    let howTo: () -> Void
    let quit: () -> Void

    var body: some View {
        ZStack {
            // Opaque on purpose: a see-through pause screen would let players study the stimuli.
            Theme.background.ignoresSafeArea()
            VStack(spacing: 16) {
                Text("Paused").font(Theme.title())
                Button("Resume", action: resume).buttonStyle(ChoiceButtonStyle())
                    .accessibilityIdentifier("pause.resume")
                Button("Restart", action: restart).buttonStyle(ChoiceButtonStyle(tint: .gray))
                    .accessibilityIdentifier("pause.restart")
                Button("How to play", action: howTo).buttonStyle(ChoiceButtonStyle(tint: .gray))
                    .accessibilityIdentifier("pause.howto")
                Button("Quit round", action: quit).buttonStyle(ChoiceButtonStyle(tint: .gray))
            }
            .padding(32)
        }
    }
}

struct CountdownView: View {
    let color: Color
    let label: String
    let done: () -> Void
    @State private var n = 3
    @State private var pulse = false

    var body: some View {
        VStack(spacing: 24) {
            Text(label).font(Theme.title(22)).foregroundStyle(.secondary)
            ZStack {
                Circle().fill(color.opacity(0.12))
                Circle().strokeBorder(Theme.gradient(color), lineWidth: 10)
                Text("\(n)")
                    .font(Theme.number(120))
                    .foregroundStyle(Theme.gradient(color))
                    .id(n)
                    .transition(.scale(scale: 1.6).combined(with: .opacity))
            }
            .frame(width: 220, height: 220)
            .scaleEffect(pulse ? 1 : 0.92)
        }
        .task {
            for i in stride(from: 3, through: 1, by: -1) {
                withAnimation(.snappy) { n = i }
                pulse = false
                withAnimation(.spring(duration: 0.4, bounce: 0.5)) { pulse = true }
                try? await Task.sleep(for: .milliseconds(600))
                if Task.isCancelled { return }
            }
            done()
        }
    }
}

// MARK: - How to play

struct HowToView: View {
    let game: GameInfo
    let firstTime: Bool
    let close: () -> Void
    let start: (_ practice: Bool) -> Void
    @State private var page = 0

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Button(action: close) { Image(systemName: "xmark").frame(width: 44, height: 44) }
                    .accessibilityLabel("Close")
                Spacer()
            }
            .foregroundStyle(.primary)
            Text(game.name).font(Theme.title(30))
            Text(game.area.title.uppercased())
                .font(.caption.weight(.bold))
                .foregroundStyle(game.area.color)
            TabView(selection: $page) {
                ForEach(Array(game.howTo.enumerated()), id: \.offset) { i, step in
                    VStack(spacing: 20) {
                        Image(systemName: step.symbol)
                            .font(.system(size: 54, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 124, height: 124)
                            .background(Theme.gradient(game.area.color), in: Circle())
                            .shadow(color: game.area.color.opacity(0.4), radius: 14, y: 8)
                        Text(step.title).font(Theme.title(22))
                        Text(step.text)
                            .font(Theme.body())
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(24)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .card()
                    .padding(.horizontal, 8)
                    .padding(.bottom, 44)
                    .tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))
            if page < game.howTo.count - 1 {
                Button("Next") { withAnimation { page += 1 } }
                    .buttonStyle(ChoiceButtonStyle(tint: game.area.color))
                    .accessibilityIdentifier("howto.next")
            } else {
                Button(firstTime ? "Try a practice round" : "Practice") { start(true) }
                    .buttonStyle(ChoiceButtonStyle(tint: game.area.color))
                    .accessibilityIdentifier("howto.practice")
            }
            Button(firstTime ? "Skip to the game" : "Play") { start(false) }
                .font(Theme.body().weight(.bold))
                .frame(minHeight: 44)
                .accessibilityIdentifier("howto.play")
        }
        .padding(16)
    }
}

// MARK: - Results

struct ResultsView: View {
    let game: GameInfo
    let session: GameSession
    /// Rounds of this game before the one just played.
    let earlier: [Play]
    let again: () -> Void
    let done: () -> Void
    @State private var revealed = false
    /// Off for a beat so a tap meant for the round's last answer cannot press Done or Play again.
    @State private var armed = false

    /// Saved level before and after this round.
    private var levelChange: some View {
        let before = Stats.level(for: earlier)
        let after = Stats.level(for: earlier + [Play(gameID: game.id, date: .now, score: session.score,
                                                      peakLevel: session.peakLevel, endLevel: session.level)])
        return HStack(spacing: 8) {
            Text("Level \(before)")
            if after != before {
                Image(systemName: after > before ? "arrow.up.right" : "arrow.down.right")
                Text("\(after)")
            }
        }
        .font(Theme.body(17).weight(.bold))
        .foregroundStyle(after > before ? Theme.good : after < before ? Theme.bad : .secondary)
        .padding(.horizontal, 14).padding(.vertical, 8)
        .background(Theme.card, in: Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(after == before ? "Level \(before)" : "Level \(before) to \(after)")
        .accessibilityIdentifier("results.level")
    }

    var body: some View {
        let index = Stats.index(score: session.score, refScore: game.refScore)
        let best = earlier.map(\.score).max()
        let isBest = session.score > 0 && session.score > (best ?? 0)
        ScrollView {
            VStack(spacing: 16) {
                Text(game.name).font(Theme.title(22)).foregroundStyle(.secondary)
                if isBest {
                    Label(earlier.isEmpty ? "First score" : "New best", systemImage: "trophy.fill")
                        .font(Theme.body().weight(.bold))
                        .foregroundStyle(game.area.color)
                }
                ZStack {
                    Circle().stroke(game.area.color.opacity(0.15), lineWidth: 14)
                    Circle().trim(from: 0, to: revealed ? index / 1000 : 0)
                        .stroke(Theme.gradient(game.area.color), style: StrokeStyle(lineWidth: 14, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .shadow(color: game.area.color.opacity(0.4), radius: 6)
                    VStack(spacing: 0) {
                        Text("\(revealed ? session.score : 0)")
                            .font(Theme.number(54))
                            .minimumScaleFactor(0.5)
                            .lineLimit(1)
                            .contentTransition(.numericText())
                            .accessibilityIdentifier("results.score")
                        Text("Index \(Int(index.rounded()))")
                            .font(Theme.body(16).weight(.bold))
                            .foregroundStyle(game.area.color)
                    }
                    .padding(.horizontal, 26)
                }
                .frame(width: 210, height: 210)
                .padding(.vertical, 6)
                levelChange
                HStack(spacing: 12) {
                    stat("Accuracy", "\(Int((session.accuracy * 100).rounded()))%")
                    stat("Peak level", "\(session.peakLevel)")
                    stat("Best streak", "\(session.bestStreak)")
                }
                HStack(spacing: 12) {
                    stat("Correct", "\(session.correctCount)")
                    stat("Mistakes", "\(session.wrongCount)")
                    stat("Your best", "\(max(best ?? 0, session.score))")
                }
                if let p = Stats.percentile(of: session.score, among: earlier) {
                    Text("Better than or equal to \(p)% of your earlier rounds")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Button("Play again", action: again)
                    .buttonStyle(ChoiceButtonStyle(tint: game.area.color))
                    .accessibilityIdentifier("results.again")
                    .allowsHitTesting(armed)
                Button("Done", action: done)
                    .buttonStyle(ChoiceButtonStyle(tint: .gray))
                    .accessibilityIdentifier("results.done")
                    .allowsHitTesting(armed)
            }
            .padding(20)
        }
        .overlay { if isBest { Confetti().allowsHitTesting(false) } }
        .onAppear { withAnimation(.easeOut(duration: 0.9)) { revealed = true } }
        .task { try? await Task.sleep(for: .seconds(0.7)); armed = true }
        .sensoryFeedback(.success, trigger: revealed)
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(Theme.number(22))
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .card()
    }
}

/// A short burst of falling paper for a new best. Draws nothing once it has run its course.
struct Confetti: View {
    @State private var start = Date.now
    @State private var finished = false

    var body: some View {
        if !finished {
            TimelineView(.animation) { timeline in
                Canvas { ctx, size in
                    let t = timeline.date.timeIntervalSince(start)
                    var rng = SeededRNG(seed: 7)
                    for i in 0..<70 {
                        let x0 = Double.random(in: 0...1, using: &rng)
                        let speed = Double.random(in: 0.5...1.1, using: &rng)
                        let sway = Double.random(in: -40...40, using: &rng)
                        let spin = Double.random(in: 2...7, using: &rng)
                        let delay = Double.random(in: 0...0.5, using: &rng)
                        let life = t - delay
                        guard life > 0 else { continue }
                        let p = CGPoint(x: x0 * size.width + sin(life * 3) * sway,
                                        y: -20 + life * speed * size.height * 0.55)
                        var piece = ctx
                        piece.translateBy(x: p.x, y: p.y)
                        piece.rotate(by: .radians(life * spin))
                        piece.opacity = max(0, 1 - life / 2.6)
                        piece.fill(Path(roundedRect: CGRect(x: -5, y: -3, width: 10, height: 6), cornerRadius: 1.5),
                                   with: .color(Theme.palette[i % Theme.palette.count]))
                    }
                }
            }
            .ignoresSafeArea()
            .task {
                try? await Task.sleep(for: .seconds(3.2))
                finished = true
            }
        }
    }
}
