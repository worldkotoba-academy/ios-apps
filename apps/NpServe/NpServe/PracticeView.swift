import SwiftUI

enum PracticeMode: String, CaseIterable, Identifiable {
    case speak   // ネパール語を見て日本語で言う
    case listen  // 日本語を聞いて意味を思い出す
    var id: String { rawValue }
    var title: String { self == .speak ? "言ってみる" : "聞いてみる" }
    var np: String { self == .speak ? "जापानीमा भन्नुहोस्" : "सुनेर अर्थ बुझ्नुहोस्" }
    var icon: String { self == .speak ? "mic.fill" : "ear.fill" }
}

struct PracticeSetup: Identifiable {
    let id = UUID()
    let title: String
    let phrases: [Phrase]
}

/// 練習タブ：範囲とやり方を選ぶ
struct PracticeHome: View {
    @EnvironmentObject var store: PhraseStore
    @EnvironmentObject var record: StudyRecord
    @State private var mode: PracticeMode = .speak
    @State private var count = 10
    @State private var setup: PracticeSetup? = nil

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("やり方", selection: $mode) {
                        ForEach(PracticeMode.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Label(mode.np, systemImage: mode.icon).font(.footnote).foregroundStyle(.secondary)
                    Picker("1回の問題数 · प्रश्न संख्या", selection: $count) {
                        ForEach([10, 20, 30], id: \.self) { Text("\($0)").tag($0) }
                    }
                } header: { Text("やり方 · तरिका").textCase(nil) }

                Section {
                    let notYet = store.all.filter { !record.learned.contains($0.n) }
                    scopeButton("まだ覚えていないフレーズ", "नसिकेका वाक्य", "sparkles", notYet)
                    scopeButton("マイフレーズ", "मेरो सूची", "star.fill", store.all.filter { record.saved.contains($0.n) })
                    scopeButton("全部から", "सबैबाट", "shuffle", store.all)
                } header: { Text("範囲 · दायरा").textCase(nil) }

                ForEach(store.groups) { g in
                    Section {
                        ForEach(g.cats) { c in
                            Button { start(c.jp, c.items) } label: {
                                HStack {
                                    CategoryRow(cat: c, color: Color(hex: g.color))
                                }
                            }
                            .foregroundStyle(.primary)
                        }
                    } header: { Text(g.name).textCase(nil) }
                }
            }
            .navigationTitle("練習 · अभ्यास")
            .fullScreenCover(item: $setup) { s in
                PracticeSession(title: s.title, phrases: s.phrases, mode: mode, limit: count)
            }
            .onAppear {
                #if DEBUG
                if ShotRouter.shared.request.first == "practice", let n = ShotRouter.shared.number(), let c = store.category(n) {
                    ShotRouter.shared.request = []
                    setup = PracticeSetup(title: c.jp, phrases: c.items)
                }
                #endif
            }
        }
    }

    private func scopeButton(_ jp: String, _ np: String, _ icon: String, _ list: [Phrase]) -> some View {
        Button { start(jp, list) } label: {
            HStack {
                Image(systemName: icon).foregroundStyle(Color.brand).frame(width: 28)
                DualLabel(jp: jp, np: np)
                Spacer()
                Text("\(list.count)").foregroundStyle(.secondary).monospacedDigit()
            }
        }
        .foregroundStyle(.primary)
        .disabled(list.isEmpty)
    }

    private func start(_ title: String, _ list: [Phrase]) {
        guard !list.isEmpty else { return }
        setup = PracticeSetup(title: title, phrases: list)
    }
}

/// 練習の本体（カードを1枚ずつ）
struct PracticeSession: View {
    let title: String
    let mode: PracticeMode
    @State private var queue: [Phrase]
    @State private var index = 0
    @State private var revealed = false
    @State private var ok: [Int] = []
    @State private var again: [Int] = []
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var record: StudyRecord
    @EnvironmentObject var speaker: Speaker
    @AppStorage(Prefs.storeName) private var storeName = ""
    @AppStorage(Prefs.storeYomi) private var storeYomi = ""
    @AppStorage(Prefs.rate) private var rate = 0.48
    @AppStorage(Prefs.showRoma) private var showRoma = true

    init(title: String, phrases: [Phrase], mode: PracticeMode, limit: Int = 10) {
        self.title = title
        self.mode = mode
        // まだ覚えていないものを先に、その中はばらばらに
        let learned = Set(UserDefaults.standard.array(forKey: "learned") as? [Int] ?? [])
        let a = phrases.filter { !learned.contains($0.n) }.shuffled(), b = phrases.filter { learned.contains($0.n) }.shuffled()
        _queue = State(initialValue: Array((a + b).prefix(limit)))
    }

    var body: some View {
        NavigationStack {
            Group {
                if index < queue.count { card(queue[index]) } else { finished }
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemGroupedBackground))
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("終了") { speaker.stop(); dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Text("\(min(index + 1, queue.count)) / \(queue.count)").monospacedDigit().foregroundStyle(.secondary)
                }
            }
        }
        .onAppear {
            #if DEBUG
            if ProcessInfo.processInfo.environment["SHOT"]?.hasSuffix(":reveal") == true { revealed = true; return }
            #endif
            if mode == .listen, let p = queue.first { speaker.speak(p, storeYomi: storeYomi, rate: rate) }
        }
    }

    @ViewBuilder
    private func card(_ p: Phrase) -> some View {
        VStack(spacing: 18) {
            ProgressView(value: Double(index), total: Double(queue.count)).tint(.brand)
            Label(mode.title + " · " + mode.np, systemImage: mode.icon)
                .font(.subheadline.bold()).foregroundStyle(Color.brand)

            VStack(spacing: 14) {
                if mode == .speak {
                    Text("この意味を日本語で言ってみましょう").font(.caption).foregroundStyle(.secondary)
                    Text(withStore(p.np, storeName)).font(.title2.weight(.semibold)).multilineTextAlignment(.center)
                } else {
                    Text("聞いて、意味を思い出しましょう").font(.caption).foregroundStyle(.secondary)
                    PlayButton(phrase: p, big: true)
                    if revealed { Text(withStore(p.np, storeName)).font(.title3.weight(.semibold)).multilineTextAlignment(.center) }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 150)
            .padding()
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))

            if revealed {
                VStack(spacing: 8) {
                    Text(withStore(p.jp, storeName)).font(.title.bold()).multilineTextAlignment(.center)
                    Text(withStore(p.furi, storeName)).font(.body).foregroundStyle(.secondary)
                    if showRoma { Text(withStore(p.roma, storeName)).font(.callout).foregroundStyle(.secondary) }
                    HStack(spacing: 14) {
                        PlayButton(phrase: p, big: true)
                        PlayButton(phrase: p, slow: true, big: true)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.brand.opacity(0.07), in: RoundedRectangle(cornerRadius: 18))
            }

            Spacer()

            if revealed {
                HStack(spacing: 12) {
                    Button { next(p, ok: false) } label: {
                        DualLabelCentered(jp: "もう一度", np: "फेरि एकपटक").frame(maxWidth: .infinity).padding(.vertical, 8)
                    }
                    .buttonStyle(.bordered).tint(.orange)
                    Button { next(p, ok: true) } label: {
                        DualLabelCentered(jp: "言えた！", np: "भन्न सकेँ").frame(maxWidth: .infinity).padding(.vertical, 8)
                    }
                    .buttonStyle(.borderedProminent).tint(.green)
                }
            } else {
                Button {
                    revealed = true
                    if mode == .speak { speaker.speak(p, storeYomi: storeYomi, rate: rate) }
                } label: {
                    DualLabelCentered(jp: "答えを見る", np: "उत्तर हेर्नुहोस्").frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }

    private var finished: some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: "checkmark.seal.fill").font(.system(size: 64)).foregroundStyle(.green)
            Text("おつかれさまでした！").font(.title2.bold())
            Text("राम्रो गर्नुभयो!").foregroundStyle(.secondary)
            HStack(spacing: 30) {
                VStack { Text("\(ok.count)").font(.largeTitle.bold()).foregroundStyle(.green); Text("言えた · सकेँ").font(.caption) }
                VStack { Text("\(again.count)").font(.largeTitle.bold()).foregroundStyle(.orange); Text("もう一度 · फेरि").font(.caption) }
            }
            Spacer()
            if !again.isEmpty {
                Button {
                    queue = queue.filter { again.contains($0.n) }.shuffled()
                    index = 0; ok = []; again = []; revealed = false
                } label: {
                    DualLabelCentered(jp: "「もう一度」だけ練習", np: "बाँकी मात्र फेरि अभ्यास").frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent)
            }
            Button("閉じる · बन्द गर्नुहोस्") { dismiss() }.padding(.bottom)
        }
    }

    private func next(_ p: Phrase, ok good: Bool) {
        speaker.stop()
        if good { ok.append(p.n); record.setLearned(p.n, true) } else { again.append(p.n) }
        revealed = false
        index += 1
        if mode == .listen, index < queue.count {
            speaker.speak(queue[index], storeYomi: storeYomi, rate: rate)
        }
    }
}

struct DualLabelCentered: View {
    let jp: String
    let np: String
    var body: some View {
        VStack(spacing: 1) {
            Text(jp).font(.headline)
            Text(np).font(.caption2)
        }
    }
}
