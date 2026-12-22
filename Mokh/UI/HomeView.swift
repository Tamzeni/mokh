import SwiftUI
import SwiftData

struct HomeView: View {
    @Query(sort: \PlayRecord.date) private var records: [PlayRecord]
    @State private var playing: GameInfo?
    @State private var showAbout = false
    /// The rest of a session in progress, and the round count when its current game started.
    @State private var queue: [GameInfo] = []
    @State private var roundsAtStart = 0

    @Environment(\.horizontalSizeClass) private var sizeClass
    /// The window's width, for the grid's column count in the regular layout.
    @State private var width: CGFloat = 0

    // Regular width layout: a centred column with a grid of cards per area.
    private let maxContent: CGFloat = 1100
    private let sidePadding: CGFloat = 40
    private let gridSpacing: CGFloat = 16
    private let minCardWidth: CGFloat = 190

    var body: some View {
        let plays = records.map(\.play)
        let levels = Dictionary(grouping: plays, by: \.gameID).mapValues { Stats.level(for: $0) }
        let regular: Bool = sizeClass == .regular
        NavigationStack {
            ScrollView {
                if regular {
                    regularContent(plays: plays, levels: levels)
                } else {
                    compactContent(plays: plays, levels: levels)
                }
            }
            // Inside the navigation stack: a safe area set outside it does not reach the scroll view.
            .clearWindowControls()
            .onGeometryChange(for: CGFloat.self) { proxy in proxy.size.width } action: { newWidth in width = newWidth }
            .background(Backdrop())
            .toolbar(.hidden, for: .navigationBar)
        }
        .sheet(isPresented: $showAbout) { NavigationStack { AboutView() } }
        .onAppear {
            guard playing == nil else { return }
            if let id = Launch.openGame { playing = Catalog.game(id: id) }
            let queued: [GameInfo] = Launch.queue.compactMap { Catalog.game(id: $0) }
            if let first = queued.first, queue.isEmpty, records.isEmpty {
                queue = Array(queued.dropFirst())
                roundsAtStart = records.count
                playing = first
            }
        }
        .fullScreenCover(item: $playing, onDismiss: nextInSession) { game in
            GamePlayView(game: game).clearWindowControls()
        }
    }

    /// iPhone and narrow windows: one column, a horizontal carousel per area.
    private func compactContent(plays: [Play], levels: [String: Int]) -> some View {
        // Not lazy: 27 cards are cheap, and lazily created rows went missing from the
        // accessibility tree after scrolling (VoiceOver and UI tests could not reach them).
        VStack(alignment: .leading, spacing: 24) {
            header
            sessionCard(plays: plays, levels: levels, wide: false)
            DifficultyCard(plays: plays)
            ForEach(Area.allCases) { area in
                let games = Catalog.games(in: area)
                VStack(alignment: .leading, spacing: 12) {
                    areaHeader(area, games: games, plays: plays)
                    // One carousel per area. Not lazy, for the same accessibility reason as above.
                    ScrollView(.horizontal) {
                        HStack(spacing: 12) {
                            ForEach(games) { game in
                                card(game, level: levels[game.id]).frame(width: 168)
                            }
                        }
                        .scrollTargetLayout()
                    }
                    .scrollTargetBehavior(.viewAligned)
                    .scrollIndicators(.hidden)
                    .scrollClipDisabled()
                    .contentMargins(.horizontal, 16, for: .scrollContent)
                    .padding(.horizontal, -16)
                }
            }
            aboutButton
        }
        .padding(16)
    }

    /// iPad and other regular width windows: a centred column, each area's games in a grid.
    private func regularContent(plays: [Play], levels: [String: Int]) -> some View {
        let available: CGFloat = min(maxContent, width - 2 * sidePadding)
        let fit: Int = Int((available + gridSpacing) / (minCardWidth + gridSpacing))
        let columns: Int = max(1, fit)
        return VStack(alignment: .leading, spacing: 28) {
            header
            sessionCard(plays: plays, levels: levels, wide: true)
            DifficultyCard(plays: plays)
            ForEach(Area.allCases) { area in
                let games: [GameInfo] = Catalog.games(in: area)
                let rows: [[GameInfo]] = chunked(games, by: columns)
                VStack(alignment: .leading, spacing: 14) {
                    areaHeader(area, games: games, plays: plays)
                    // Rows of HStacks, not a LazyVGrid, for the accessibility reason above.
                    VStack(alignment: .leading, spacing: gridSpacing) {
                        ForEach(0..<rows.count, id: \.self) { r in
                            gridRow(rows[r], columns: columns, levels: levels)
                        }
                    }
                }
            }
            aboutButton
        }
        .frame(maxWidth: maxContent)
        .padding(.horizontal, sidePadding)
        .padding(.vertical, 24)
        .frame(maxWidth: .infinity)
    }

    private func gridRow(_ row: [GameInfo], columns: Int, levels: [String: Int]) -> some View {
        let empty: Int = max(0, columns - row.count)
        return HStack(alignment: .top, spacing: gridSpacing) {
            ForEach(row) { game in
                card(game, level: levels[game.id]).frame(maxWidth: .infinity)
            }
            // Empty slots keep a short last row on the same column widths.
            ForEach(0..<empty, id: \.self) { _ in
                Color.clear.frame(height: 0).frame(maxWidth: .infinity)
            }
        }
    }

    private func chunked(_ games: [GameInfo], by size: Int) -> [[GameInfo]] {
        var rows: [[GameInfo]] = []
        var start: Int = 0
        while start < games.count {
            let end: Int = min(start + size, games.count)
            rows.append(Array(games[start..<end]))
            start = end
        }
        return rows
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(.mokh))).textCase(.uppercase)
                .font(Theme.text(.caption, .semibold)).tracking(1.2).foregroundStyle(.secondary)
            Text("Mokh").font(Theme.text(.largeTitle, .heavy)).accessibilityAddTraits(.isHeader)
        }
    }

    private func sessionCard(plays: [Play], levels: [String: Int], wide: Bool) -> some View {
        SessionCard(plays: plays, levels: levels, wide: wide) { picks in
            queue = Array(picks.dropFirst())
            roundsAtStart = records.count
            playing = picks.first
        }
    }

    private func areaHeader(_ area: Area, games: [GameInfo], plays: [Play]) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Label(area.title, systemImage: area.symbol)
                .font(Theme.title(20))
                .foregroundStyle(area.ink)
            Spacer()
            Text(Stats.areaIndex(area, in: plays).map { "\(Int($0.rounded())) · Games: \(games.count)" } ?? "Games: \(games.count)")
                .font(Theme.text(.footnote)).foregroundStyle(.secondary)
        }
    }

    private var aboutButton: some View {
        Button { showAbout = true } label: {
            Label("About Mokh \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")", systemImage: "info.circle")
                .font(Theme.text(.footnote))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .accessibilityIdentifier("home.version")
    }

    /// A session moves on only when the game that just closed recorded a round; quitting ends it.
    private func nextInSession() {
        guard !queue.isEmpty, records.count > roundsAtStart else { queue = []; return }
        roundsAtStart = records.count
        let next = queue.removeFirst()
        DispatchQueue.main.async { playing = next }
    }

    private func card(_ game: GameInfo, level: Int?) -> some View {
        Button { queue = []; playing = game } label: {
            GameCard(game: game, level: level)
        }
        .buttonStyle(.plain)
        // One element with the card's own frame and a stable label.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([game.name, level.map { String(localized: "Level \($0)") } ?? String(localized: "New"), game.tagline].joined(separator: ", "))
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("game.\(game.id)")
    }
}

/// The daily run at the top of the Play tab: three games from the least-played areas.
struct SessionCard: View {
    let plays: [Play]
    let levels: [String: Int]
    /// Regular width: the picks and the Start button share one row.
    var wide: Bool = false
    let start: ([GameInfo]) -> Void

    var body: some View {
        let picks = Stats.sessionPicks(in: plays)
        let index = Stats.overallIndex(in: plays)
        let streak = Stats.streak(in: plays)
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("DAILY RUN").font(Theme.text(.caption2, .heavy)).tracking(1.2).opacity(0.85)
                    Text("\(picks.count) rounds, back to back").font(Theme.title(22))
                        .fixedSize(horizontal: false, vertical: true)
                    Text(plays.isEmpty ? "A quick mix to set your first rating." : "Drawn from the areas you played least this week.")
                        .font(Theme.text(.subheadline)).opacity(0.9)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 12)
                VStack(alignment: .trailing, spacing: 0) {
                    Text(index.map { "\(Int($0.rounded()))" } ?? "-").font(Theme.number(30))
                    Text("RATING").font(Theme.text(.caption2, .heavy)).tracking(0.8).opacity(0.85)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(index.map { "Mokh rating \(Int($0.rounded()))" } ?? "No rating yet")
            }
            if wide {
                // The button stretches to the height of the pick tiles beside it.
                HStack(alignment: .top, spacing: 12) {
                    pickTiles(picks)
                    startButton(picks).frame(width: 220)
                }
                .fixedSize(horizontal: false, vertical: true)
            } else {
                pickTiles(picks)
                startButton(picks)
            }
            HStack {
                Text(streak > 0 ? "Day streak: \(streak)" : "One round today starts a streak").font(Theme.text(.footnote, .semibold))
                Spacer()
                week
            }
        }
        .foregroundStyle(.white)
        .padding(wide ? 24 : 20)
        .background {
            ZStack {
                Theme.gradient(.accentColor)
                Bubbles(spots: [(0.92, 0.0, 90, 0.10), (0.75, 1.1, 60, 0.08)])
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: Color.accentColor.opacity(0.35), radius: 14, y: 8)
    }

    private func pickTiles(_ picks: [GameInfo]) -> some View {
        HStack(spacing: 8) {
            ForEach(picks) { game in
                VStack(alignment: .leading, spacing: 6) {
                    game.icon(26)
                    WholeWords(game.name, fonts: [Theme.text(.footnote, .bold), Theme.text(.caption2, .bold), Theme.body(9).weight(.bold)], lines: 2)
                    Text(levels[game.id].map { "Level \($0)" } ?? "New").font(Theme.text(.caption2)).opacity(0.85)
                }
                .padding(10)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(.black.opacity(0.2), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .accessibilityElement(children: .combine)
            }
        }
        .fixedSize(horizontal: false, vertical: true)  // tiles share the tallest one's height
    }

    private func startButton(_ picks: [GameInfo]) -> some View {
        // nil keeps the compact button at its own height; .infinity fills the wide row.
        let maxHeight: CGFloat? = wide ? .infinity : nil
        return Button { start(picks) } label: {
            Text("Start run")
                .font(Theme.title(17))
                .foregroundStyle(Color.accentColor.deep)
                .frame(maxWidth: .infinity, minHeight: 50, maxHeight: maxHeight)
                .background(.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("home.session.start")
    }

    /// This week's days: filled when played, ringed for today.
    private var week: some View {
        let cal = Calendar.current
        let today = cal.startOfDay(for: .now)
        let first = cal.dateInterval(of: .weekOfYear, for: today)?.start ?? today
        let played = Set(plays.map { cal.startOfDay(for: $0.date) })
        let days = (0..<7).map { cal.date(byAdding: .day, value: $0, to: first) ?? today }
        return HStack(spacing: 6) {
            ForEach(days, id: \.self) { day in
                let on = played.contains(day)
                Text(cal.veryShortWeekdaySymbols[cal.component(.weekday, from: day) - 1])
                    .font(Theme.text(.caption2, .bold))
                    .foregroundStyle(on ? Color.accentColor.deep : .white)
                    .frame(width: 26, height: 26)
                    .background(on ? Color.white : Color.black.opacity(0.22), in: Circle())
                    .overlay(Circle().strokeBorder(.white.opacity(day == today ? 0.9 : 0), lineWidth: 1.5))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Played on \(days.filter { played.contains($0) }.count) of 7 days this week")
    }
}

struct GameCard: View {
    let game: GameInfo
    var level: Int? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .bottomLeading) {
                if let art = game.art {
                    art.backdrop()
                } else {
                    Theme.gradient(game.tint)
                }
                game.icon(60).padding(12)
                Text(level.map { "LEVEL \($0)" } ?? "NEW")
                    .font(Theme.text(.caption, .heavy))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(.black.opacity(0.55), in: Capsule())
                    .padding(8)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .accessibilityLabel(level.map { "Level \($0)" } ?? "New")
            }
            .frame(height: 84)
            .clipped()
            VStack(alignment: .leading, spacing: 4) {
                WholeWords(game.name, fonts: [17, 15, 13, 11].map { Theme.body($0).weight(.bold) })
                    .foregroundStyle(.primary)
                Text(game.tagline)
                    .font(Theme.text(.caption))
                    .foregroundStyle(.secondary)
                    .lineLimit(2, reservesSpace: true)
                    .multilineTextAlignment(.leading)
                // Progress toward the top level.
                ProgressView(value: Double(level ?? 0), total: Double(GameSession.maxLevel))
                    .tint(game.ink)
                    .padding(.top, 4)
                    .accessibilityHidden(true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Theme.card)
        .clipShape(Theme.shape)
        .overlay(Theme.shape.strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
        .shadow(color: .black.opacity(0.08), radius: 10, y: 4)
    }
}

/// Soft decorative circles drawn inside the view's own bounds. A Canvas, not offset shapes:
/// shapes pushed outside a card stretch its accessibility frame over its neighbours.
struct Bubbles: View {
    /// (x, y) as fractions of the size, radius in points, white opacity.
    let spots: [(x: CGFloat, y: CGFloat, radius: CGFloat, opacity: Double)]

    var body: some View {
        Canvas { ctx, size in
            for s in spots {
                let c = CGPoint(x: s.x * size.width, y: s.y * size.height)
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - s.radius, y: c.y - s.radius, width: 2 * s.radius, height: 2 * s.radius)),
                         with: .color(.white.opacity(s.opacity)))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// A title in the largest of `fonts` that keeps its longest word whole: some languages have one-word names
/// wider than a card, and Text would split them mid-word.
private struct WholeWords: View {
    let text: String, fonts: [Font], lines: Int?
    init(_ text: String, fonts: [Font], lines: Int? = nil) { self.text = text; self.fonts = fonts; self.lines = lines }

    var body: some View {
        let longest = text.components(separatedBy: " ").max { $0.count < $1.count } ?? text
        ViewThatFits(in: .horizontal) {
            ForEach(fonts.indices, id: \.self) { i in
                ZStack(alignment: .topLeading) {
                    Text(longest).lineLimit(1).hidden().accessibilityHidden(true)
                    title.frame(idealWidth: 0, maxWidth: .infinity, alignment: .leading)
                }
                .font(fonts[i])
            }
        }
    }

    @ViewBuilder private var title: some View {
        if let lines { Text(text).lineLimit(lines, reservesSpace: true).multilineTextAlignment(.leading) } else { Text(text) }
    }
}
