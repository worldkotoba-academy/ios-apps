import SwiftUI

/// 1フレーズの詳細。同じ場面（または検索結果）の中を左右にめくる
struct PhraseDetailView: View {
    let route: DetailRoute
    @EnvironmentObject var store: PhraseStore
    @EnvironmentObject var speaker: Speaker
    @State private var current: Int
    @State private var showing: Phrase? = nil

    init(route: DetailRoute) {
        self.route = route
        _current = State(initialValue: route.start)
    }

    var body: some View {
        TabView(selection: $current) {
            ForEach(route.ids, id: \.self) { n in
                if let p = store.phrase(n) {
                    ScrollView { PhraseCard(phrase: p) { showing = p } .padding() }
                        .tag(n)
                }
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .background(Color(.systemGroupedBackground))
        .navigationTitle(positionText)
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: current) { speaker.stop() }
        .fullScreenCover(item: $showing) { ShowToGuestView(phrase: $0) }
        .onAppear {
            #if DEBUG
            if ShotRouter.shared.request.first == "show" {
                ShotRouter.shared.request = []
                showing = store.phrase(route.start)
            }
            #endif
        }
    }

    private var positionText: String {
        let i = (route.ids.firstIndex(of: current) ?? 0) + 1
        return "No.\(current.no3)  (\(i)/\(route.ids.count))"
    }
}

struct PhraseCard: View {
    let phrase: Phrase
    let onShow: () -> Void
    @EnvironmentObject var store: PhraseStore
    @EnvironmentObject var record: StudyRecord
    @AppStorage(Prefs.storeName) private var storeName = ""
    @AppStorage(Prefs.showFuri) private var showFuri = true
    @AppStorage(Prefs.showRoma) private var showRoma = true
    @AppStorage(Prefs.showDeva) private var showDeva = true

    var body: some View {
        let color = store.color(of: phrase.cat)
        VStack(alignment: .leading, spacing: 16) {
            if let c = store.category(phrase.cat) {
                Label(c.jp, systemImage: "fork.knife")
                    .font(.caption.bold()).foregroundStyle(color)
            }

            VStack(alignment: .leading, spacing: 10) {
                Text(withStore(phrase.jp, storeName))
                    .font(.system(size: 30, weight: .bold))
                    .fixedSize(horizontal: false, vertical: true)
                if showFuri { Text(withStore(phrase.furi, storeName)).font(.title3).foregroundStyle(.secondary) }
            }

            HStack(spacing: 14) {
                PlayButton(phrase: phrase, big: true)
                PlayButton(phrase: phrase, slow: true, big: true)
                Spacer()
                Button { record.toggleSaved(phrase.n) } label: {
                    Image(systemName: record.saved.contains(phrase.n) ? "star.fill" : "star")
                        .font(.title2).foregroundStyle(.orange)
                        .frame(width: 54, height: 54)
                        .background(Circle().fill(Color.orange.opacity(0.12)))
                }
                .accessibilityLabel("マイフレーズ")
            }

            if showRoma || showDeva {
                VStack(alignment: .leading, spacing: 10) {
                    if showRoma { Field(title: "ローマ字", np: "रोमन", text: withStore(phrase.roma, storeName), font: .title3) }
                    if showDeva { Field(title: "発音", np: "उच्चारण", text: withStore(phrase.deva, storeName), font: .title3) }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
            }

            Field(title: "意味", np: "अर्थ", text: withStore(phrase.np, storeName), font: .title3.weight(.semibold))
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(color.opacity(0.09), in: RoundedRectangle(cornerRadius: 14))

            let learned = record.learned.contains(phrase.n)
            Button { record.setLearned(phrase.n, !learned) } label: {
                Label(learned ? "覚えた · सिकेँ" : "覚えたらタップ · सिकेपछि थिच्नुहोस्",
                      systemImage: learned ? "checkmark.circle.fill" : "circle")
                    .frame(maxWidth: .infinity).padding(.vertical, 12)
            }
            .buttonStyle(.bordered)
            .tint(learned ? .green : .gray)

            Button(action: onShow) {
                Label("お客様に見せる · ग्राहकलाई देखाउने", systemImage: "rectangle.expand.vertical")
                    .frame(maxWidth: .infinity).padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
        }
    }
}

private struct Field: View {
    let title: String
    let np: String
    let text: String
    let font: Font
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(title) · \(np)").font(.caption).foregroundStyle(.secondary)
            Text(text).font(font).textSelection(.enabled)
        }
    }
}

/// お客様に画面を見せるための大きな表示（日本語のみ）。タップで読み上げ
struct ShowToGuestView: View {
    let phrase: Phrase
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var speaker: Speaker
    @AppStorage(Prefs.storeName) private var storeName = ""
    @AppStorage(Prefs.storeYomi) private var storeYomi = ""
    @AppStorage(Prefs.rate) private var rate = 0.48

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.white.ignoresSafeArea()
            VStack(spacing: 24) {
                Spacer()
                Text(withStore(phrase.jp, storeName))
                    .font(.system(size: 64, weight: .bold))
                    .minimumScaleFactor(0.3)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.black)
                Text(withStore(phrase.furi, storeName))
                    .font(.title2)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.gray)
                Spacer()
                Label("タップで読み上げ", systemImage: "speaker.wave.2.fill")
                    .font(.footnote).foregroundStyle(.gray)
            }
            .padding(28)
            .frame(maxWidth: .infinity, maxHeight: .infinity)      // 画面の中央に（iPad で右に寄っていた）
            .contentShape(Rectangle())
            .onTapGesture { speaker.speak(phrase, storeYomi: storeYomi, rate: rate) }

            Button { speaker.stop(); dismiss() } label: {
                Image(systemName: "xmark.circle.fill").font(.system(size: 34)).foregroundStyle(.gray.opacity(0.6))
            }
            .padding()
            .accessibilityLabel("閉じる")
        }
    }
}
