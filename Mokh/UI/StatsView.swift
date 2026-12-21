import SwiftUI
import SwiftData
import Charts

/// Everything the stats screen shows, worked out once per change to the stored rounds
/// instead of on every redraw.
struct StatsSnapshot {
    struct GameRow: Identifiable {
        let game: GameInfo
        let plays: [Play]
        let index: Double?
        let level: Int?
        var id: String { game.id }
    }

    var overall: Double = 0
    var streak = 0
    var rounds = 0
    var levelsClimbed = 0
    var gamesTried = 0
    var history: [(day: Date, index: Double)] = []
    var areas: [(area: Area, index: Double?)] = []
    var games: [GameRow] = []

    init() {}

    init(plays: [Play]) {
        let byGame = Dictionary(grouping: plays, by: \.gameID)
        games = Catalog.all.map { game in
            let mine = byGame[game.id] ?? []
            return GameRow(game: game, plays: mine,
                           index: Stats.gameIndex(mine, refScore: game.refScore),
                           level: mine.isEmpty ? nil : Stats.level(for: mine))
        }
        areas = Area.allCases.map { area in
            let played = games.filter { $0.game.area == area }.compactMap(\.index)
            return (area, played.isEmpty ? nil : played.reduce(0, +) / Double(played.count))
        }
        let areaValues = areas.compactMap(\.index)
        overall = areaValues.isEmpty ? 0 : areaValues.reduce(0, +) / Double(areaValues.count)
        streak = Stats.streak(in: plays)
        rounds = plays.count
        gamesTried = byGame.count
        levelsClimbed = games.compactMap(\.level).reduce(0) { $0 + $1 - 1 }
        history = Stats.history(in: plays)
    }
}

struct StatsView: View {
    @Query(sort: \PlayRecord.date) private var records: [PlayRecord]
    @State private var snap = StatsSnapshot()

    var body: some View {
        NavigationStack {
            ScrollView {
                if records.isEmpty {
                    ContentUnavailableView("No rounds yet", systemImage: "chart.line.uptrend.xyaxis",
                                           description: Text("Play a game and your index shows up here."))
                        .padding(.top, 80)
                } else {
                    VStack(spacing: 16) {
                        overall
                        history
                        areas
                        games
                    }
                    .padding(16)
                }
            }
            .background(Backdrop())
            .navigationTitle("Stats")
        }
        // Rounds are only ever added, so the count and the newest date identify the data.
        .onChange(of: [Double(records.count), records.last?.date.timeIntervalSinceReferenceDate ?? 0], initial: true) {
            snap = StatsSnapshot(plays: records.map(\.play))
        }
    }

    private var overall: some View {
        VStack(spacing: 12) {
            Text("MOKH INDEX").font(.caption.weight(.bold)).foregroundStyle(.secondary)
            Text("\(Int(snap.overall.rounded()))")
                .font(Theme.number(64))
                .accessibilityIdentifier("stats.overall")
            HStack(spacing: 12) {
                tile("\(snap.streak)", "Day streak")
                tile("\(snap.levelsClimbed)", "Levels climbed")
                tile("\(snap.rounds)", "Rounds")
            }
            Text("\(snap.gamesTried) of \(Catalog.all.count) games tried")
                .font(.footnote).foregroundStyle(.secondary)
                .accessibilityIdentifier("stats.tried")
        }
        .frame(maxWidth: .infinity)
        .card()
    }

    private func tile(_ value: String, _ title: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(Theme.number(20)).accessibilityIdentifier("stats.\(title)")
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var history: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Index over time").font(Theme.title(18))
            Chart {
                ForEach(snap.history, id: \.day) { p in
                    LineMark(x: .value("Day", p.day, unit: .day), y: .value("Index", p.index))
                        .interpolationMethod(.monotone)
                }
                // One marker, on the latest day: a point per day costs more than it shows.
                if let last = snap.history.last {
                    PointMark(x: .value("Day", last.day, unit: .day), y: .value("Index", last.index))
                }
            }
            .chartYScale(domain: 0...Stats.maxIndex)
            .frame(height: 180)
        }
        .card()
    }

    private var areas: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("By area").font(Theme.title(18))
            ForEach(snap.areas, id: \.area) { row in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Label(row.area.title, systemImage: row.area.symbol).font(Theme.body(15))
                        Spacer()
                        Text(row.index.map { "\(Int($0.rounded()))" } ?? "-").font(Theme.number(16))
                    }
                    ProgressView(value: (row.index ?? 0) / Stats.maxIndex).tint(row.area.color)
                }
            }
        }
        .card()
    }

    private var games: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("By game").font(Theme.title(18)).padding(.bottom, 8)
            ForEach(snap.games) { row in
                NavigationLink {
                    GameStatsView(game: row.game, plays: row.plays)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: row.game.symbol)
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                            .background(row.game.area.color.gradient, in: RoundedRectangle(cornerRadius: 10))
                        VStack(alignment: .leading) {
                            Text(row.game.name).font(Theme.body(15).weight(.bold))
                            Text(row.level.map { "Level \($0) of \(GameSession.maxLevel), \(row.plays.count) rounds" } ?? "Not played")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(row.index.map { "\(Int($0.rounded()))" } ?? "-")
                            .font(Theme.number(16))
                        Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
                    }
                    .padding(.vertical, 6)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .card()
    }
}

struct GameStatsView: View {
    let game: GameInfo
    let plays: [Play]

    var body: some View {
        let sorted = plays.sorted { $0.date < $1.date }
        ScrollView {
            if sorted.isEmpty {
                ContentUnavailableView("Not played yet", systemImage: game.symbol)
                    .padding(.top, 80)
            } else {
                VStack(spacing: 16) {
                    // Level leads: the game adapts to keep accuracy roughly steady, so level, not
                    // accuracy, is what shows progress.
                    let levels = sorted.indices.map { Stats.level(for: Array(sorted[...$0])) }
                    HStack(spacing: 12) {
                        tile("\(levels.last ?? 1)", "Level")
                        tile("\(Int((Stats.gameIndex(sorted, refScore: game.refScore) ?? 0).rounded()))", "Index")
                        tile("\(sorted.map(\.score).max() ?? 0)", "Best")
                    }
                    HStack(spacing: 12) {
                        tile("\(sorted.count)", "Rounds")
                        tile("\(sorted.map(\.peakLevel).max() ?? 1)", "Peak level")
                        tile("\(sorted.map(\.score).reduce(0, +) / sorted.count)", "Average")
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Level over time").font(Theme.title(18))
                        Chart(Array(levels.enumerated()), id: \.offset) { i, level in
                            LineMark(x: .value("Round", i + 1), y: .value("Level", level))
                                .interpolationMethod(.stepEnd)
                                .foregroundStyle(game.area.color)
                        }
                        .chartYScale(domain: 1...GameSession.maxLevel)
                        .frame(height: 140)
                        Text("Mokh adjusts difficulty to keep each round challenging, so accuracy stays about the same. Your level is the measure of progress.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    .card()
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Score per round").font(Theme.title(18))
                        Chart(Array(sorted.enumerated()), id: \.offset) { i, p in
                            BarMark(x: .value("Round", i + 1), y: .value("Score", p.score))
                                .foregroundStyle(game.area.color.gradient)
                        }
                        .frame(height: 180)
                    }
                    .card()
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Top scores").font(Theme.title(18))
                        ForEach(Array(sorted.sorted { $0.score > $1.score }.prefix(5).enumerated()), id: \.offset) { i, p in
                            HStack {
                                Text("\(i + 1).").foregroundStyle(.secondary)
                                Text("\(p.score)").font(Theme.number(17))
                                Spacer()
                                Text(p.date, style: .date).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .card()
                }
                .padding(16)
            }
        }
        .background(Theme.background)
        .navigationTitle(game.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func tile(_ value: String, _ title: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(Theme.number(22))
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .card()
    }
}
