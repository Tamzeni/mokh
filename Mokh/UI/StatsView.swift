import SwiftUI
import SwiftData
import Charts

struct StatsView: View {
    @Query(sort: \PlayRecord.date) private var records: [PlayRecord]

    var body: some View {
        let plays = records.map(\.play)
        NavigationStack {
            ScrollView {
                if plays.isEmpty {
                    ContentUnavailableView("No rounds yet", systemImage: "chart.line.uptrend.xyaxis",
                                           description: Text("Play a game and your index shows up here."))
                        .padding(.top, 80)
                } else {
                    VStack(spacing: 16) {
                        overall(plays)
                        history(plays)
                        areas(plays)
                        games(plays)
                    }
                    .padding(16)
                }
            }
            .background(Backdrop())
            .navigationTitle("Stats")
        }
    }

    private func overall(_ plays: [Play]) -> some View {
        VStack(spacing: 12) {
            Text("MOKH INDEX").font(.caption.weight(.bold)).foregroundStyle(.secondary)
            Text("\(Int((Stats.overallIndex(in: plays) ?? 0).rounded()))")
                .font(Theme.number(64))
                .accessibilityIdentifier("stats.overall")
            HStack(spacing: 12) {
                tile("\(Stats.streak(in: plays))", "Day streak")
                tile("\(plays.count)", "Rounds")
                tile("\(Set(plays.map(\.gameID)).count)/\(Catalog.all.count)", "Games tried")
            }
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

    private func history(_ plays: [Play]) -> some View {
        let points = Stats.history(in: plays)
        return VStack(alignment: .leading, spacing: 12) {
            Text("Index over time").font(Theme.title(18))
            Chart(points, id: \.day) { p in
                LineMark(x: .value("Day", p.day, unit: .day), y: .value("Index", p.index))
                    .interpolationMethod(.monotone)
                PointMark(x: .value("Day", p.day, unit: .day), y: .value("Index", p.index))
            }
            .chartYScale(domain: 0...Stats.maxIndex)
            .frame(height: 180)
        }
        .card()
    }

    private func areas(_ plays: [Play]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("By area").font(Theme.title(18))
            ForEach(Area.allCases) { area in
                let v = Stats.areaIndex(area, in: plays)
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Label(area.title, systemImage: area.symbol).font(Theme.body(15))
                        Spacer()
                        Text(v.map { "\(Int($0.rounded()))" } ?? "-").font(Theme.number(16))
                    }
                    ProgressView(value: (v ?? 0) / Stats.maxIndex).tint(area.color)
                }
            }
        }
        .card()
    }

    private func games(_ plays: [Play]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("By game").font(Theme.title(18)).padding(.bottom, 8)
            ForEach(Catalog.all) { game in
                let mine = plays.filter { $0.gameID == game.id }
                NavigationLink {
                    GameStatsView(game: game, plays: mine)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: game.symbol)
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                            .background(game.area.color.gradient, in: RoundedRectangle(cornerRadius: 10))
                        VStack(alignment: .leading) {
                            Text(game.name).font(Theme.body(15).weight(.bold))
                            Text(mine.isEmpty ? "Not played" : "\(mine.count) rounds, best \(mine.map(\.score).max() ?? 0)")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(Stats.gameIndex(mine, refScore: game.refScore).map { "\(Int($0.rounded()))" } ?? "-")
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
                    HStack(spacing: 12) {
                        tile("\(Int((Stats.gameIndex(sorted, refScore: game.refScore) ?? 0).rounded()))", "Index")
                        tile("\(sorted.map(\.score).max() ?? 0)", "Best")
                        tile("\(sorted.map(\.score).reduce(0, +) / sorted.count)", "Average")
                    }
                    HStack(spacing: 12) {
                        tile("\(sorted.count)", "Rounds")
                        tile("\(Int((sorted.map(\.accuracy).reduce(0, +) / Double(sorted.count) * 100).rounded()))%", "Accuracy")
                        tile("\(sorted.map(\.peakLevel).max() ?? 1)", "Peak level")
                    }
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
