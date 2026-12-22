import SwiftUI
import SwiftData
import Charts

/// The period the stats screen compares against.
enum StatsRange: String, CaseIterable, Identifiable {
    case week = "7D", month = "30D", all = "All"
    var id: String { rawValue }
    var days: Int? {
        switch self {
        case .week: 7
        case .month: 30
        case .all: nil
        }
    }
    var title: String {
        switch self {
        case .week: String(localized: "7D", comment: "Time range: 7 days, very short")
        case .month: String(localized: "30D", comment: "Time range: 30 days, very short")
        case .all: String(localized: "All", comment: "Time range: all time, very short")
        }
    }
    /// The change in rating across the range, as one phrase per range so it can be translated whole.
    func change(_ n: Int) -> String {
        switch self {
        case .week: String(localized: "\(n) over 7 days")
        case .month: String(localized: "\(n) over 30 days")
        case .all: String(localized: "\(n) since day one")
        }
    }
}

/// Everything the stats screen shows, worked out once per change to the stored rounds or the
/// range instead of on every redraw. Comparisons are only ever against the player's own history.
struct StatsSnapshot {
    struct GameRow: Identifiable {
        let game: GameInfo
        let plays: [Play]
        let index: Double?
        let level: Int?
        /// Index of each of the last 10 rounds, oldest first.
        let spark: [Double]
        var id: String { game.id }
    }

    struct AreaRow: Identifiable {
        let area: Area
        let index: Double?
        /// The area's index on its last 14 days with a play.
        let spark: [Double]
        var id: String { area.id }
    }

    struct Insight: Identifiable {
        let symbol: String
        let color: Color
        let text: String
        var id: String { text }
    }

    var overall: Double = 0
    /// Change in the overall index across the range; nil without two days of data.
    var delta: Double?
    var streak = 0
    var rounds = 0
    var levelsClimbed = 0
    var gamesTried = 0
    var history: [(day: Date, index: Double)] = []
    /// The same line for each area, on the days it had a rating.
    var areaHistory: [Area: [(day: Date, index: Double)]] = [:]
    var areas: [AreaRow] = []
    var games: [GameRow] = []
    /// Rounds per day for the last 112 days, oldest first.
    var activity: [Int] = []
    /// The rounds behind each activity day, keyed by its place in `activity`, newest first.
    var dayPlays: [Int: [Play]] = [:]
    var today = Date.now
    var activeDays = 0
    var longestStreak = 0
    var insights: [Insight] = []
    var title: TitleProgress?
    var badges: [Badge] = []

    /// Played games, most recently played first.
    var played: [GameRow] {
        games.filter { !$0.plays.isEmpty }
            .sorted { ($0.plays.last?.date ?? .distantPast) > ($1.plays.last?.date ?? .distantPast) }
    }

    init() {}

    init(plays: [Play], range: StatsRange = .all, now: Date = .now, calendar: Calendar = .current) {
        let cutoff: Date? = range.days.map { calendar.startOfDay(for: now.addingTimeInterval(-Double($0) * 86_400)) }
        let byGame = Dictionary(grouping: plays, by: \.gameID)
        games = Catalog.all.map { game in
            let mine = (byGame[game.id] ?? []).sorted { $0.date < $1.date }
            return GameRow(game: game, plays: mine,
                           index: Stats.gameIndex(mine, refScore: game.refScore),
                           level: mine.isEmpty ? nil : Stats.level(for: mine),
                           spark: mine.suffix(10).map { Stats.index(score: $0.score, refScore: game.refScore) })
        }
        let timeline = Stats.timeline(in: plays, calendar: calendar)
        areas = Area.allCases.map { area in
            let played = games.filter { $0.game.area == area }.compactMap(\.index)
            return AreaRow(area: area, index: played.isEmpty ? nil : played.reduce(0, +) / Double(played.count),
                           spark: timeline.suffix(14).compactMap { $0.areas[area] })
        }
        let areaValues = areas.compactMap(\.index)
        overall = areaValues.isEmpty ? 0 : areaValues.reduce(0, +) / Double(areaValues.count)
        streak = Stats.streak(in: plays, today: now, calendar: calendar)
        rounds = plays.count
        gamesTried = byGame.count
        levelsClimbed = games.compactMap(\.level).reduce(0) { $0 + $1 - 1 }

        let inRange = timeline.filter { p in cutoff.map { p.day >= $0 } ?? true }
        history = inRange.map { ($0.day, $0.index) }
        for area in Area.allCases {
            areaHistory[area] = inRange.compactMap { p in p.areas[area].map { (p.day, $0) } }
        }
        // Baseline: where the index stood just before the range, else at its first day.
        let before = timeline.last { p in cutoff.map { p.day < $0 } ?? false }
        if let base = before ?? inRange.first, let last = timeline.last, base.day != last.day {
            delta = last.index - base.index
        }

        today = calendar.startOfDay(for: now)
        var counts = [Int](repeating: 0, count: 112)
        for p in plays {
            let off = calendar.dateComponents([.day], from: calendar.startOfDay(for: p.date), to: today).day ?? -1
            if off >= 0, off < counts.count {
                counts[counts.count - 1 - off] += 1
                dayPlays[counts.count - 1 - off, default: []].append(p)
            }
        }
        dayPlays = dayPlays.mapValues { $0.sorted { $0.date > $1.date } }
        activity = counts
        activeDays = counts.filter { $0 > 0 }.count
        longestStreak = Stats.longestStreak(in: plays, calendar: calendar)
        title = PlayerTitle.progress(for: plays)
        badges = Badges.all(for: plays, calendar: calendar)
        insights = Self.makeInsights(games: games, areas: areas, overall: overall, cutoff: cutoff, range: range, now: now)
    }

    /// Up to three plain observations. Each needs a minimum of data, so a new player sees none
    /// rather than noise.
    private static func makeInsights(games: [GameRow], areas: [AreaRow], overall: Double,
                                     cutoff: Date?, range: StatsRange, now: Date) -> [Insight] {
        var out: [Insight] = []

        // Biggest mover: needs 2 rounds before the comparison point and 2 after it.
        var mover: (row: GameRow, gain: Double)?
        var climbed = 0
        var bests = 0
        for row in games where !row.plays.isEmpty {
            let earlier: [Play]
            if let cutoff { earlier = row.plays.filter { $0.date < cutoff } } else { earlier = Array(row.plays.prefix(max(2, row.plays.count / 3))) }
            if earlier.count >= 2, row.plays.count - earlier.count >= 2,
               let nowIndex = row.index, let then = Stats.gameIndex(earlier, refScore: row.game.refScore) {
                let gain = nowIndex - then
                if gain > (mover?.gain ?? 10) { mover = (row, gain) }
            }
            let startLevel = cutoff == nil ? 1 : (earlier.isEmpty ? 1 : Stats.level(for: earlier))
            climbed += max(0, (row.level ?? 1) - startLevel)
            var top = Int.min
            for (i, p) in row.plays.enumerated() {
                if i > 0, p.score > top, cutoff.map({ p.date >= $0 }) ?? true { bests += 1 }
                top = max(top, p.score)
            }
        }
        if let mover {
            out.append(Insight(symbol: "chart.line.uptrend.xyaxis", color: mover.row.game.ink,
                               text: String(localized: "Hot hand: \(mover.row.game.name) is up \(Int(mover.gain.rounded())).")))
        }
        if climbed > 0 {
            out.append(Insight(symbol: "star.fill", color: .accentColor,
                               text: String(localized: "Levels climbed: \(climbed). New bests: \(bests).")))
        }

        // An area the player has tried but left alone for a week or more.
        var quiet: (area: Area, days: Int)?
        for row in areas where row.index != nil {
            let last = games.filter { $0.game.area == row.area }.compactMap { $0.plays.last?.date }.max() ?? now
            let days = Int(now.timeIntervalSince(last) / 86_400)
            if days >= 7, days > (quiet?.days ?? 0) { quiet = (row.area, days) }
        }
        if let quiet {
            out.append(Insight(symbol: "moon.zzz.fill", color: quiet.area.color,
                               text: String(localized: "\(quiet.area.title) is gathering dust. Days without a round: \(quiet.days).")))
        }

        let ranked = areas.filter { $0.index != nil }.sorted { ($0.index ?? 0) > ($1.index ?? 0) }
        if out.count < 3, ranked.count >= 2, let top = ranked.first, let value = top.index {
            let diff = Int((value - overall).rounded())
            if diff > 0 {
                out.append(Insight(symbol: top.area.symbol, color: top.area.color,
                                   text: String(localized: "\(top.area.title) is your power area, \(diff) above your rating.")))
            }
        }
        return Array(out.prefix(3))
    }
}

/// A small trend line with no axes. Decorative: the number beside it carries the value.
struct Sparkline: View {
    let values: [Double]
    let color: Color

    var body: some View {
        Canvas { ctx, size in
            guard values.count > 1, let lo = values.min(), let hi = values.max() else { return }
            var path = Path()
            for (i, v) in values.enumerated() {
                let t = hi > lo ? (v - lo) / (hi - lo) : 0.5
                let point = CGPoint(x: size.width * CGFloat(i) / CGFloat(values.count - 1),
                                    y: 2 + (size.height - 4) * CGFloat(1 - t))
                if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
            ctx.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
        }
        .accessibilityHidden(true)
    }
}

struct StatsView: View {
    @Query(sort: \PlayRecord.date) private var records: [PlayRecord]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var snap = StatsSnapshot()
    @State private var range = StatsRange.month
    /// Width of the scroll view, so the layout reflows on rotation, resize and Split View.
    @State private var width: CGFloat = 0
    /// The area the page is focused on; nil shows everything.
    @State private var focus: Area?
    /// The day under the finger on the trend chart.
    @State private var scrubbed: Date?
    /// The activity day whose rounds are open, as a place in `snap.activity`.
    @State private var openDay: Int?
    /// Ties a game tile to its detail screen, which grows out of it.
    @Namespace private var zoom

    /// iPad-sized window: centred content, a games grid instead of the carousel.
    private var regular: Bool { sizeClass == .regular }
    /// Room for two columns about as wide as a phone card each (800 - 2 x 32 padding = 2 x 360 + gap).
    private var wide: Bool { regular && width >= 800 }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    header
                    if records.isEmpty {
                        ContentUnavailableView("Nothing on the board yet", systemImage: "chart.line.uptrend.xyaxis",
                                               description: Text("Finish a round to put your rating on the board."))
                            .padding(.top, 60)
                    } else if wide {
                        dashboard
                    } else {
                        hero.entrance(0)
                        if !snap.insights.isEmpty { insights.entrance(1) }
                        trend.entrance(2)
                        areas.entrance(3)
                        activity.entrance(4)
                        badges.entrance(5)
                        games.entrance(6)
                    }
                }
                .padding(.horizontal, regular ? 32 : 16)
                .padding(.vertical, 16)
                .readableWidth(wide ? 1100 : 700, when: regular)
            }
            .clearWindowControls()
            .onGeometryChange(for: CGFloat.self) { proxy in proxy.size.width } action: { newWidth in width = newWidth }
            .background(Backdrop())
            .toolbar(.hidden, for: .navigationBar)
        }
        .sensoryFeedback(.selection, trigger: focus)
        .sensoryFeedback(.selection, trigger: openDay)
        // Rounds are only ever added, so the count and the newest date identify the data.
        .onChange(of: key, initial: true) {
            let next = StatsSnapshot(plays: records.map(\.play), range: range)
            if reduceMotion { snap = next } else { withAnimation(.smooth(duration: 0.35)) { snap = next } }
        }
    }

    private var key: [Double] {
        [Double(records.count), records.last?.date.timeIntervalSinceReferenceDate ?? 0,
         Double(StatsRange.allCases.firstIndex(of: range) ?? 0)]
    }

    private var header: some View {
        HStack {
            Text("Stats").font(Theme.text(.largeTitle, .heavy)).accessibilityAddTraits(.isHeader)
            Spacer()
            Picker("Time range", selection: $range) {
                ForEach(StatsRange.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .frame(width: 176)
        }
    }

    /// Wide windows: the rating and highlights on the left, trend, areas and activity on the
    /// right, then badges and games across the full width.
    private var dashboard: some View {
        VStack(spacing: 16) {
            HStack(alignment: .top, spacing: 16) {
                VStack(spacing: 16) {
                    hero.entrance(0)
                    if !snap.insights.isEmpty { insights.entrance(1) }
                }
                .frame(maxWidth: .infinity)
                VStack(spacing: 16) {
                    trend.entrance(1)
                    areas.entrance(2)
                    activity.entrance(3)
                }
                .frame(maxWidth: .infinity)
            }
            badges.entrance(4)
            games.entrance(5)
        }
    }

    // MARK: Hero

    private var hero: some View {
        VStack(spacing: 14) {
            ZStack {
                dial
                VStack(spacing: 2) {
                    Text(focus?.title ?? String(localized: "Mokh rating")).textCase(.uppercase)
                        .font(Theme.text(.caption2, .bold)).tracking(1.2).foregroundStyle(focus?.ink ?? .secondary)
                        .lineLimit(1).minimumScaleFactor(0.6).frame(maxWidth: 140)
                    Text(focus == nil ? "\(Int(snap.overall.rounded()))" : focusIndex.map { "\(Int($0.rounded()))" } ?? "-")
                        .font(Theme.number(60))
                        .contentTransition(.numericText())
                        .accessibilityIdentifier("stats.overall")
                    if focus == nil { deltaBadge }
                }
            }
            .frame(width: 224, height: 224)
            .padding(.top, 4)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), spacing: 6) {
                ForEach(snap.areas) { row in areaChip(row) }
            }
            HStack(spacing: 12) {
                tile("\(snap.streak)", "Day streak", id: "Day streak")
                tile("\(snap.levelsClimbed)", "Levels climbed", id: "Levels climbed")
                tile("\(snap.rounds)", "Rounds", id: "Rounds")
            }
            Text("\(snap.gamesTried) of \(Catalog.all.count) games tried")
                .font(Theme.text(.footnote)).foregroundStyle(.secondary)
                .accessibilityIdentifier("stats.tried")
            if let title = snap.title { titleRow(title) }
        }
        .frame(maxWidth: .infinity)
        .card()
    }

    private var focusIndex: Double? { snap.areas.first { $0.area == focus }?.index }

    /// Focuses the page on an area, or back on everything when it is tapped again.
    private func toggle(_ area: Area) {
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.3)) { focus = focus == area ? nil : area }
        scrubbed = nil
    }

    /// The dial's legend doubles as its buttons, so nobody has to hit an arc.
    private func areaChip(_ row: StatsSnapshot.AreaRow) -> some View {
        let on: Bool = focus == row.area
        return Button { toggle(row.area) } label: {
            HStack(spacing: 4) {
                Image(systemName: row.area.symbol).font(.system(size: 10, weight: .bold)).foregroundStyle(row.area.ink)
                Text(row.area.title).font(Theme.text(.caption, on ? .bold : .medium)).lineLimit(1).minimumScaleFactor(0.7)
            }
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(row.area.color.opacity(on ? 0.22 : 0.07), in: Capsule())
            .overlay(Capsule().strokeBorder(row.area.ink.opacity(on ? 0.9 : 0), lineWidth: 1.5))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(areaValue(row))
        .accessibilityAddTraits(on ? .isSelected : [])
        .accessibilityIdentifier("stats.area.\(row.area.id)")
    }

    private func areaValue(_ row: StatsSnapshot.AreaRow) -> String {
        guard let index = row.index else { return String(localized: "\(row.area.title), not played") }
        return String(localized: "\(row.area.title), rating \(Int(index.rounded()))")
    }

    /// The player's title and how far the next one is.
    private func titleRow(_ title: TitleProgress) -> some View {
        VStack(spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(title.current.title).font(Theme.text(.headline, .bold))
                Spacer()
                Text(title.next.map { "Levels to \($0.title): \(title.remaining)" } ?? "Top title")
                    .font(Theme.text(.caption)).foregroundStyle(.secondary)
            }
            ProgressView(value: min(max(title.fraction, 0), 1)).tint(.accentColor)
        }
        .padding(.top, 6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title.next.map { "Title \(title.current.title). Levels to \($0.title): \(title.remaining)" } ?? "Title \(title.current.title)")
    }

    private var badges: some View {
        let earned = snap.badges.filter(\.earned).count
        let columns: Int = wide ? 4 : regular ? 3 : 2
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Badges").font(Theme.title(18))
                Spacer()
                Text("\(earned) of \(snap.badges.count)").font(Theme.text(.footnote)).foregroundStyle(.secondary)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10, alignment: .top), count: columns), spacing: 10) {
                ForEach(snap.badges) { badge in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Image(systemName: badge.earned ? "checkmark.seal.fill" : "seal")
                                .foregroundStyle(badge.earned ? Color.accentColor : .secondary)
                            Text(badge.title).font(Theme.text(.subheadline, .bold)).lineLimit(1).minimumScaleFactor(0.8)
                        }
                        Text(badge.detail).font(Theme.text(.caption)).foregroundStyle(.secondary)
                            .lineLimit(2, reservesSpace: true)
                        if !badge.earned, badge.goal > 1 {
                            ProgressView(value: min(max(badge.fraction, 0), 1)).tint(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(Color.primary.opacity(badge.earned ? 0.08 : 0.03), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .opacity(badge.earned ? 1 : 0.75)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(badge.earned ? "\(badge.title), earned. \(badge.detail)" : "\(badge.title), not earned yet. \(badge.detail)")
                }
            }
        }
        .card()
    }

    /// Six arcs, one per area, each filled to that area's share of the maximum index.
    private var dial: some View {
        let span = 50.0 / 360
        let stroke = StrokeStyle(lineWidth: 14, lineCap: .round)
        return ZStack {
            ForEach(Array(snap.areas.enumerated()), id: \.element.id) { i, row in
                let turn = Angle.degrees(Double(i) * 60 - 85)
                let dim: Double = focus == nil || focus == row.area ? 1 : 0.25
                Circle().trim(from: 0, to: span)
                    .stroke(row.area.color.opacity(0.18 * dim), style: stroke)
                    .rotationEffect(turn)
                Circle().trim(from: 0, to: span * min((row.index ?? 0) / Stats.maxIndex, 1))
                    .stroke(row.area.color.opacity(dim), style: stroke)
                    .rotationEffect(turn)
            }
        }
        .padding(7)
        .contentShape(Circle())
        .onTapGesture(coordinateSpace: .local) { at in
            // Arc i is centred on 60 * i - 60 degrees; a tap in the middle clears the focus.
            let dx: CGFloat = at.x - 112, dy: CGFloat = at.y - 112
            guard hypot(dx, dy) > 70 else {
                withAnimation(reduceMotion ? nil : .snappy(duration: 0.3)) { focus = nil }
                return
            }
            let degrees: Double = Double(atan2(dy, dx)) * 180 / .pi + 90
            let i: Int = Int((degrees + 360).truncatingRemainder(dividingBy: 360) / 60)
            if i < snap.areas.count { toggle(snap.areas[i].area) }
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(snap.areas.map(areaValue).joined(separator: ". "))
    }

    @ViewBuilder private var deltaBadge: some View {
        if let delta = snap.delta, abs(delta) >= 1 {
            let up = delta > 0
            Label(range.change(Int(abs(delta).rounded())), systemImage: up ? "arrow.up" : "arrow.down")
                .font(Theme.text(.caption, .semibold))
                .foregroundStyle(up ? Theme.good : Theme.bad)
                .padding(.horizontal, 10).padding(.vertical, 4)
                .background((up ? Theme.good : Theme.bad).opacity(0.15), in: Capsule())
                .accessibilityLabel(up ? "Up \(range.change(Int(abs(delta).rounded())))" : "Down \(range.change(Int(abs(delta).rounded())))")
        }
    }

    private func tile(_ value: String, _ title: LocalizedStringKey, id: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(Theme.number(20)).accessibilityIdentifier("stats.\(id)")
            Text(title).font(Theme.text(.caption)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: Cards

    private var insights: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Highlights").font(Theme.title(18)).padding(.bottom, 6)
            ForEach(snap.insights) { item in
                HStack(spacing: 12) {
                    Image(systemName: item.symbol)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(item.color.gradient, in: RoundedRectangle(cornerRadius: 10))
                        .accessibilityHidden(true)
                    Text(item.text).font(Theme.text(.subheadline)).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 8)
            }
        }
        .card()
    }

    private var trend: some View {
        let line: [(day: Date, index: Double)] = focus.map { snap.areaHistory[$0] ?? [] } ?? snap.history
        let color: Color = focus?.ink ?? .primary
        let values = line.map(\.index)
        // Axis fitted to the data: on a fixed 0...1000 scale real movement looks flat.
        let lo = max(0, (((values.min() ?? 0) - 20) / 50).rounded(.down) * 50)
        let hi = max(lo + 50, min(Stats.maxIndex, (((values.max() ?? 0) + 20) / 50).rounded(.up) * 50))
        // The played day nearest the finger.
        let picked = scrubbed.flatMap { at in
            line.min { abs($0.day.timeIntervalSince(at)) < abs($1.day.timeIntervalSince(at)) }
        }
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Rating trend").font(Theme.title(18))
                Spacer()
                if let picked {
                    Text("\(picked.day.formatted(.dateTime.day().month().locale(.mokh))): \(Int(picked.index.rounded()))")
                        .font(Theme.text(.footnote, .bold)).foregroundStyle(color)
                } else if values.count > 1, let first = values.first, let last = values.last {
                    Text("\(Int(first.rounded())) to \(Int(last.rounded()))")
                        .font(Theme.text(.footnote)).foregroundStyle(.secondary)
                }
            }
            if line.count < 2 {
                Text("Play on at least two days in this range to unlock your trend.")
                    .font(Theme.text(.subheadline)).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 80)
            } else {
                Chart {
                    ForEach(line, id: \.day) { p in
                        AreaMark(x: .value("Day", p.day, unit: .day), yStart: .value("Base", lo), yEnd: .value("Rating", p.index))
                            .interpolationMethod(.monotone)
                            .foregroundStyle(LinearGradient(colors: [color.opacity(0.16), .clear], startPoint: .top, endPoint: .bottom))
                        LineMark(x: .value("Day", p.day, unit: .day), y: .value("Rating", p.index))
                            .interpolationMethod(.monotone)
                            .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                            .foregroundStyle(color)
                    }
                    if let picked {
                        RuleMark(x: .value("Day", picked.day, unit: .day))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                            .foregroundStyle(color.opacity(0.6))
                    }
                    if let dot = picked ?? line.last {
                        PointMark(x: .value("Day", dot.day, unit: .day), y: .value("Rating", dot.index))
                            .symbolSize(picked == nil ? 40 : 110)
                            .foregroundStyle(color)
                    }
                }
                .chartYScale(domain: lo...hi)
                .chartXSelection(value: $scrubbed)
                .chartXAxis { AxisMarks { _ in AxisGridLine(); AxisValueLabel().font(Theme.text(.caption2)) } }
                .chartYAxis { AxisMarks { _ in AxisGridLine(); AxisValueLabel().font(Theme.text(.caption2)) } }
                .frame(height: regular ? 240 : 170)
                .sensoryFeedback(.selection, trigger: picked?.day)
                .accessibilityIdentifier("stats.trend")
            }
        }
        .card()
    }

    private var areas: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Areas").font(Theme.title(18)).padding(.bottom, 4)
            ForEach(snap.areas) { row in
                Button { toggle(row.area) } label: { HStack(spacing: 12) {
                    Image(systemName: row.area.symbol)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 30, height: 30)
                        .background(row.area.color.gradient, in: RoundedRectangle(cornerRadius: 9))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(row.area.title).font(Theme.text(.subheadline, .semibold))
                        Text(note(row)).font(Theme.text(.caption)).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 4)
                    Sparkline(values: row.spark, color: row.area.ink).frame(width: 60, height: 22)
                    Text(row.index.map { "\(Int($0.rounded()))" } ?? "-")
                        .font(Theme.number(20))
                        .frame(minWidth: 44, alignment: .trailing)
                }
                .padding(.vertical, 7)
                .opacity(focus == nil || focus == row.area ? 1 : 0.45)
                .contentShape(Rectangle()) }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(focus == row.area ? [.isButton, .isSelected] : .isButton)
            }
        }
        .card()
    }

    private func note(_ row: StatsSnapshot.AreaRow) -> String {
        guard let index = row.index else { return String(localized: "Not played yet") }
        let diff = Int((index - snap.overall).rounded())
        if diff == 0 { return String(localized: "Right on your rating") }
        return diff > 0 ? String(localized: "\(diff) above your rating") : String(localized: "\(-diff) below your rating")
    }

    private var activity: some View {
        let tones: [Double] = [0.07, 0.28, 0.55, 0.9]
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Activity").font(Theme.title(18))
                Spacer()
                Text("Days played: \(snap.activeDays) · Best streak: \(snap.longestStreak)")
                    .font(Theme.text(.footnote)).foregroundStyle(.secondary)
            }
            // 16 weeks, oldest on the left, today at the bottom right.
            HStack(spacing: 4) {
                ForEach(0..<16, id: \.self) { week in
                    VStack(spacing: 4) {
                        ForEach(0..<7, id: \.self) { day in
                            let i = week * 7 + day
                            let n = i < snap.activity.count ? snap.activity[i] : 0
                            let tone = n == 0 ? 0 : n < 3 ? 1 : n < 6 ? 2 : 3
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(Color.primary.opacity(tones[tone]))
                                .aspectRatio(1, contentMode: .fit)
                                .overlay {
                                    if i == 111 || i == openDay {
                                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                                            .strokeBorder(i == openDay ? Color.primary : Color.accentColor, lineWidth: i == openDay ? 2.5 : 1.5)
                                    }
                                }
                        }
                    }
                }
            }
            // One gesture for the whole grid: the squares are too small to be buttons of their own.
            .overlay {
                GeometryReader { g in
                    Color.clear.contentShape(Rectangle())
                        .onTapGesture(coordinateSpace: .local) { at in
                            let week: Int = min(15, max(0, Int(at.x / g.size.width * 16)))
                            let day: Int = min(6, max(0, Int(at.y / g.size.height * 7)))
                            let i: Int = week * 7 + day
                            open(openDay == i ? nil : i)
                        }
                }
            }
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Played on \(snap.activeDays) of the last 112 days")
            .accessibilityValue(openDay.map(dayTitle) ?? "")
            .accessibilityAdjustableAction { direction in
                let i: Int = openDay ?? 112
                open(direction == .increment ? min(i + 1, 111) : max(i - 1, 0))
            }
            .accessibilityIdentifier("stats.activity")
            if let day = openDay {
                dayDetail(day)
            } else {
                Text("Tap a day to see its rounds.").font(Theme.text(.caption)).foregroundStyle(.secondary)
            }
        }
        .card()
    }

    private func open(_ day: Int?) {
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.25)) { openDay = day }
    }

    private func dayTitle(_ i: Int) -> String {
        let date: Date = Calendar.current.date(byAdding: .day, value: i - 111, to: snap.today) ?? snap.today
        return date.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(.mokh))
    }

    /// The rounds of one day, with arrows to walk to its neighbours.
    private func dayDetail(_ day: Int) -> some View {
        let rounds: [Play] = snap.dayPlays[day] ?? []
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Button { open(day - 1) } label: { Image(systemName: "chevron.backward").frame(width: 44, height: 44) }
                    .disabled(day <= 0).accessibilityLabel("Day before")
                Text(dayTitle(day)).font(Theme.text(.subheadline, .bold)).frame(maxWidth: .infinity)
                    .accessibilityIdentifier("stats.day")
                Button { open(day + 1) } label: { Image(systemName: "chevron.forward").frame(width: 44, height: 44) }
                    .disabled(day >= 111).accessibilityLabel("Day after")
            }
            if rounds.isEmpty {
                Text("No rounds this day.").font(Theme.text(.subheadline)).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
            }
            ForEach(Array(rounds.prefix(8).enumerated()), id: \.offset) { _, p in
                if let game = Catalog.game(id: p.gameID) {
                    HStack(spacing: 10) {
                        game.icon(26)
                        Text(game.name).font(Theme.text(.subheadline, .semibold)).lineLimit(1)
                        Spacer(minLength: 4)
                        Text("\(p.score)").font(Theme.number(16))
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            if rounds.count > 8 {
                Text("More rounds: \(rounds.count - 8)").font(Theme.text(.caption)).foregroundStyle(.secondary)
            }
        }
    }

    private var games: some View {
        let shown = snap.games.filter { focus == nil || $0.game.area == focus }
        let played = snap.played.filter { focus == nil || $0.game.area == focus }
        let untried = shown.count - played.count
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Games").font(Theme.title(18))
                Spacer()
                Text(focus?.title ?? String(localized: "Recently played")).font(Theme.text(.footnote)).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 4)
            if regular {
                // A grid: a carousel on a wide window ends mid-screen instead of at the edge.
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 156), spacing: 12)], spacing: 12) {
                    ForEach(played) { row in gameLink(row) }
                }
            } else {
                ScrollView(.horizontal) {
                    HStack(spacing: 12) {
                        ForEach(played) { row in gameLink(row) }
                    }
                }
                .scrollIndicators(.hidden)
                .scrollClipDisabled()
                .contentMargins(.horizontal, 16, for: .scrollContent)
                .padding(.horizontal, -16)
            }
            if untried > 0 {
                Text("Games left to try: \(untried)")
                    .font(Theme.text(.subheadline)).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .overlay(Theme.shape.strokeBorder(Color.primary.opacity(0.2), style: StrokeStyle(lineWidth: 1, dash: [5, 4])))
            }
        }
    }

    private func gameLink(_ row: StatsSnapshot.GameRow) -> some View {
        NavigationLink {
            // The system turns the zoom into a plain fade under Reduce Motion.
            GameStatsView(game: row.game, plays: row.plays)
                .navigationTransition(.zoom(sourceID: row.game.id, in: zoom))
        } label: {
            gameTile(row).matchedTransitionSource(id: row.game.id, in: zoom)
        }
        .buttonStyle(.plain)
    }

    private func gameTile(_ row: StatsSnapshot.GameRow) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                row.game.icon(24)
                Text(row.game.name).font(Theme.text(.subheadline, .bold)).lineLimit(1).minimumScaleFactor(0.8)
            }
            Sparkline(values: row.spark, color: row.game.ink).frame(height: 28)
            HStack {
                Text(row.index.map { "\(Int($0.rounded()))" } ?? "-").font(Theme.number(20))
                Spacer(minLength: 4)
                Text("Level \(row.level ?? 1)")
                    .font(Theme.text(.caption2, .bold))
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Color.primary.opacity(0.08), in: Capsule())
            }
        }
        .padding(12)
        // Fixed width in the carousel; fills its column in the grid.
        .frame(width: regular ? nil : 156)
        .frame(maxWidth: regular ? .infinity : nil)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(row.game.name), rating \(Int((row.index ?? 0).rounded())), level \(row.level ?? 1)")
        .accessibilityAddTraits(.isButton)
    }
}

struct GameStatsView: View {
    let game: GameInfo
    let plays: [Play]
    @Environment(\.horizontalSizeClass) private var sizeClass
    /// The round under the finger on the score chart, counted from 1.
    @State private var picked: Int?

    var body: some View {
        let regular: Bool = sizeClass == .regular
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
                        tile("\(Int((Stats.gameIndex(sorted, refScore: game.refScore) ?? 0).rounded()))", "Rating")
                        tile("\(sorted.map(\.score).max() ?? 0)", "Best")
                    }
                    HStack(spacing: 12) {
                        tile("\(sorted.count)", "Rounds")
                        tile("\(sorted.map(\.peakLevel).max() ?? 1)", "Peak level")
                        tile(Rank.rank(forLevel: levels.last ?? 1).title, "Rank")
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Level over time").font(Theme.title(18))
                        Chart(Array(levels.enumerated()), id: \.offset) { i, level in
                            LineMark(x: .value("Round", i + 1), y: .value("Level", level))
                                .interpolationMethod(.stepEnd)
                                .foregroundStyle(game.ink)
                        }
                        .chartYScale(domain: 1...GameSession.maxLevel)
                        .frame(height: regular ? 200 : 140)
                        Text("Mokh tunes every round to push you, so accuracy holds steady. Your level is the real scoreboard.")
                            .font(Theme.text(.caption)).foregroundStyle(.secondary)
                    }
                    .card()
                    VStack(alignment: .leading, spacing: 12) {
                        let round: Int? = picked.map { min(max($0, 1), sorted.count) }
                        HStack(alignment: .firstTextBaseline) {
                            Text("Score per round").font(Theme.title(18))
                            Spacer()
                            if let round {
                                Text("\(sorted[round - 1].date.formatted(.dateTime.day().month().locale(.mokh))): \(sorted[round - 1].score)")
                                    .font(Theme.text(.footnote, .bold)).foregroundStyle(game.ink)
                            }
                        }
                        Chart(Array(sorted.enumerated()), id: \.offset) { i, p in
                            BarMark(x: .value("Round", i + 1), y: .value("Score", p.score))
                                .foregroundStyle(game.ink.gradient)
                                .opacity(round == nil || round == i + 1 ? 1 : 0.35)
                        }
                        .chartXSelection(value: $picked)
                        .sensoryFeedback(.selection, trigger: round)
                        .frame(height: regular ? 240 : 180)
                    }
                    .card()
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Top scores").font(Theme.title(18))
                        ForEach(Array(sorted.sorted { $0.score > $1.score }.prefix(5).enumerated()), id: \.offset) { i, p in
                            HStack {
                                Text("\(i + 1).").foregroundStyle(.secondary)
                                Text("\(p.score)").font(Theme.number(17))
                                Spacer()
                                Text(p.date, style: .date).font(Theme.text(.caption)).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .card()
                }
                .padding(16)
                .readableWidth(700, when: regular)
            }
        }
        .background(Theme.background)
        .navigationTitle(game.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
    }

    private func tile(_ value: String, _ title: LocalizedStringKey) -> some View {
        VStack(spacing: 2) {
            Text(value).font(Theme.number(22)).lineLimit(1).minimumScaleFactor(0.6)
            Text(title).font(Theme.text(.caption)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .card()
    }
}

extension View {
    /// Regular width: caps the content at `maxWidth` and centres it. Compact width: unchanged.
    @ViewBuilder func readableWidth(_ maxWidth: CGFloat, when regular: Bool) -> some View {
        if regular {
            self.frame(maxWidth: maxWidth).frame(maxWidth: .infinity)
        } else {
            self
        }
    }
}

/// A card's first appearance: it rises a little and fades in, each one just after the card before it. It plays once per
/// visit to the app, and not at all under Reduce Motion or in Low Power Mode. The content is there from the start for VoiceOver.
private struct Entrance: ViewModifier {
    let order: Int
    @State private var shown = Theme.reduceMotion || ProcessInfo.processInfo.isLowPowerModeEnabled

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0.001)
            .offset(y: shown ? 0 : 18)
            .onAppear {
                guard !shown else { return }
                withAnimation(.smooth(duration: 0.4).delay(0.05 * Double(order))) { shown = true }
            }
    }
}

private extension View {
    func entrance(_ order: Int) -> some View { modifier(Entrance(order: order)) }
}
