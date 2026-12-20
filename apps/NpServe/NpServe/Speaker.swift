import AVFoundation
import SwiftUI

/// 日本語の読み上げ（端末の日本語音声）。読み上げ中のフレーズ番号を公開して、ボタンの表示を切り替える
final class Speaker: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    @Published var speaking: Int? = nil
    private let synth = AVSpeechSynthesizer()

    private static let voice: AVSpeechSynthesisVoice? = {
        let ja = AVSpeechSynthesisVoice.speechVoices().filter { $0.language == "ja-JP" }
        return ja.first { $0.quality == .premium } ?? ja.first { $0.quality == .enhanced } ?? AVSpeechSynthesisVoice(language: "ja-JP")
    }()

    override init() {
        super.init()
        synth.delegate = self
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
    }

    /// rate: 設定の速さ（0.35〜0.55）。slow なら更にゆっくり
    func speak(_ p: Phrase, storeYomi: String, rate: Double, slow: Bool = false) {
        var text = p.say
        let y = storeYomi.trimmingCharacters(in: .whitespaces)
        if !y.isEmpty { text = text.replacingOccurrences(of: "○○", with: y) }
        synth.stopSpeaking(at: .immediate)
        let u = AVSpeechUtterance(string: text)
        u.voice = Self.voice
        u.rate = Float(slow ? max(0.25, rate - 0.15) : rate)
        u.postUtteranceDelay = 0.05
        speaking = p.n
        synth.speak(u)
    }

    func stop() {
        synth.stopSpeaking(at: .immediate)
        speaking = nil
    }

    func speechSynthesizer(_ s: AVSpeechSynthesizer, didFinish u: AVSpeechUtterance) {
        DispatchQueue.main.async { if !s.isSpeaking { self.speaking = nil } }
    }

    func speechSynthesizer(_ s: AVSpeechSynthesizer, didCancel u: AVSpeechUtterance) {
        DispatchQueue.main.async { if !s.isSpeaking { self.speaking = nil } }
    }
}

/// 再生ボタン（一覧・詳細・練習で共通）
struct PlayButton: View {
    let phrase: Phrase
    var slow = false
    var big = false
    @EnvironmentObject var speaker: Speaker
    @AppStorage(Prefs.storeYomi) private var storeYomi = ""
    @AppStorage(Prefs.rate) private var rate = 0.48

    var body: some View {
        Button {
            speaker.speak(phrase, storeYomi: storeYomi, rate: rate, slow: slow)
        } label: {
            let on = speaker.speaking == phrase.n
            Image(systemName: slow ? "tortoise.fill" : (on ? "speaker.wave.3.fill" : "speaker.wave.2.fill"))
                .font(big ? .title2 : .body)
                .frame(width: big ? 54 : 34, height: big ? 54 : 34)
                .background(Circle().fill(Color.brand.opacity(on ? 0.22 : 0.1)))
                .foregroundStyle(Color.brand)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(slow ? "ゆっくり再生" : "再生")
    }
}
