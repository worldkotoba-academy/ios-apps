import SwiftUI

/// 詳細画面への遷移（同じ並びの中を左右にめくれる）
struct DetailRoute: Hashable {
    let ids: [Int]
    let start: Int
}

struct HomeView: View {
    @EnvironmentObject var store: PhraseStore
    @EnvironmentObject var record: StudyRecord
    @State private var query = ""
    @State private var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
            List {
                if query.trimmingCharacters(in: .whitespaces).isEmpty {
                    Section { ProgressCard() }
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                    ForEach(store.groups) { g in
                        Section {
                            ForEach(g.cats) { c in
                                NavigationLink(value: c) { CategoryRow(cat: c, color: Color(hex: g.color)) }
                            }
                        } header: {
                            HStack(spacing: 8) {
                                RoundedRectangle(cornerRadius: 2).fill(Color(hex: g.color)).frame(width: 5, height: 28)
                                VStack(alignment: .leading, spacing: 0) {
                                    Text(g.name).font(.subheadline.bold()).foregroundStyle(Color(hex: g.color))
                                    Text(g.np).font(.caption2).foregroundStyle(.secondary)
                                }
                            }
                            .textCase(nil)
                        }
                    }
                } else {
                    let hits = store.search(query)
                    Section {
                        ForEach(hits) { p in
                            NavigationLink(value: DetailRoute(ids: hits.map(\.n), start: p.n)) { PhraseRow(phrase: p) }
                        }
                    } header: {
                        Text("\(hits.count) 件 · \(hits.count) वटा").textCase(nil)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("せっきゃくの味方")
            .searchable(text: $query, prompt: "日本語・ローマ字・नेपाली・番号")
            .navigationDestination(for: PhraseCategory.self) { CategoryView(cat: $0) }
            .navigationDestination(for: DetailRoute.self) { PhraseDetailView(route: $0) }
            .onAppear(perform: openShot)
        }
    }

    private func openShot() {
        #if DEBUG
        let r = ShotRouter.shared.request
        guard let kind = r.first, let n = ShotRouter.shared.number() else { return }
        ShotRouter.shared.request = []
        switch kind {
        case "cat":
            if let c = store.category(n) { path.append(c) }
        case "detail", "show":
            if let p = store.phrase(n), let c = store.category(p.cat) {
                path.append(c)
                path.append(DetailRoute(ids: c.items.map(\.n), start: n))
                if kind == "show" { ShotRouter.shared.request = ["show"] }
            }
        default: break
        }
        #endif
    }
}

/// 上部の進み具合（覚えたフレーズ数）
struct ProgressCard: View {
    @EnvironmentObject var store: PhraseStore
    @EnvironmentObject var record: StudyRecord

    var body: some View {
        let done = record.learned.count, total = store.all.count
        HStack(spacing: 16) {
            ZStack {
                Circle().stroke(.white.opacity(0.25), lineWidth: 8)
                Circle().trim(from: 0, to: CGFloat(done) / CGFloat(max(total, 1)))
                    .stroke(.white, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("\(Int((Double(done) / Double(max(total, 1)) * 100).rounded()))%")
                    .font(.headline.bold()).foregroundStyle(.white)
            }
            .frame(width: 70, height: 70)
            VStack(alignment: .leading, spacing: 4) {
                Text("覚えたフレーズ").font(.subheadline).foregroundStyle(.white.opacity(0.9))
                Text("\(done) / \(total)").font(.title.bold()).foregroundStyle(.white)
                Text("सिकेका वाक्य · 31場面").font(.caption).foregroundStyle(.white.opacity(0.85))
            }
            Spacer()
        }
        .padding(18)
        .background(LinearGradient(colors: [.brand, .navy], startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 18))
        .padding(.vertical, 6)
    }
}

struct CategoryRow: View {
    let cat: PhraseCategory
    let color: Color
    @EnvironmentObject var record: StudyRecord

    var body: some View {
        let done = cat.items.filter { record.learned.contains($0.n) }.count
        HStack(spacing: 12) {
            Text("\(cat.no)")
                .font(.callout.bold().monospacedDigit())
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(color, in: RoundedRectangle(cornerRadius: 9))
            VStack(alignment: .leading, spacing: 2) {
                Text(cat.jp).font(.body)
                Text(cat.np).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 3) {
                Text("\(done)/\(cat.items.count)").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                ProgressView(value: Double(done), total: Double(cat.items.count))
                    .tint(color).frame(width: 44)
            }
        }
        .padding(.vertical, 2)
    }
}

/// 一覧の1行
struct PhraseRow: View {
    let phrase: Phrase
    @EnvironmentObject var record: StudyRecord
    @AppStorage(Prefs.storeName) private var storeName = ""

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(phrase.n.no3).font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
                    if record.learned.contains(phrase.n) {
                        Image(systemName: "checkmark.circle.fill").font(.caption2).foregroundStyle(.green)
                    }
                    if record.saved.contains(phrase.n) {
                        Image(systemName: "star.fill").font(.caption2).foregroundStyle(.orange)
                    }
                }
                Text(withStore(phrase.jp, storeName)).font(.body.weight(.semibold))
                Text(phrase.np).font(.footnote).foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            PlayButton(phrase: phrase)
        }
        .padding(.vertical, 3)
    }
}

/// 場面ごとの一覧
struct CategoryView: View {
    let cat: PhraseCategory
    @EnvironmentObject var store: PhraseStore
    @State private var practice = false

    var body: some View {
        List {
            Section {
                ForEach(cat.items) { p in
                    NavigationLink(value: DetailRoute(ids: cat.items.map(\.n), start: p.n)) { PhraseRow(phrase: p) }
                }
            } header: {
                Text(cat.np).textCase(nil)
            }
        }
        .navigationTitle(cat.jp)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { practice = true } label: { Label("練習", systemImage: "mic.fill") }
            }
        }
        .fullScreenCover(isPresented: $practice) {
            PracticeSession(title: cat.jp, phrases: cat.items, mode: .speak)
        }
    }
}
