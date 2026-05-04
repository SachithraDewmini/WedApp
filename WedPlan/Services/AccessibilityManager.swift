import SwiftUI
import UIKit
import Combine
import AVFoundation

class AccessibilityManager: ObservableObject {
    static let shared = AccessibilityManager()
    private let synthesizer = AVSpeechSynthesizer()
    
    @Published var hapticFeedbackEnabled: Bool {
        didSet {
            UserDefaults.standard.set(hapticFeedbackEnabled, forKey: "hapticFeedbackEnabled")
        }
    }
    
    @Published var highContrastMode: Bool {
        didSet {
            UserDefaults.standard.set(highContrastMode, forKey: "highContrastMode")
        }
    }
    
    @Published var boldTextMode: Bool {
        didSet {
            UserDefaults.standard.set(boldTextMode, forKey: "boldTextMode")
        }
    }
    
    @Published var speakOnTapMode: Bool {
        didSet {
            UserDefaults.standard.set(speakOnTapMode, forKey: "speakOnTapMode")
        }
    }
    
    private init() {
        self.hapticFeedbackEnabled = UserDefaults.standard.object(forKey: "hapticFeedbackEnabled") as? Bool ?? true
        self.highContrastMode = UserDefaults.standard.bool(forKey: "highContrastMode")
        self.boldTextMode = UserDefaults.standard.bool(forKey: "boldTextMode")
        self.speakOnTapMode = UserDefaults.standard.bool(forKey: "speakOnTapMode")
    }
    
    func speak(_ text: String) {
        guard speakOnTapMode else { return }
        
        // Stop any current speech
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = 0.5
        utterance.pitchMultiplier = 1.0
        utterance.volume = 1.0
        
        synthesizer.speak(utterance)
    }
    
    func triggerHaptic(style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) {
        guard hapticFeedbackEnabled else { return }
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }
    
    func triggerSuccessHaptic() {
        guard hapticFeedbackEnabled else { return }
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }
    
    func triggerErrorHaptic() {
        guard hapticFeedbackEnabled else { return }
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.error)
    }
}

extension View {
    func withHapticFeedback<T: Equatable>(trigger: T, style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) -> some View {
        self.onChange(of: trigger) { oldValue, newValue in
            AccessibilityManager.shared.triggerHaptic(style: style)
        }
    }
    
    func highContrastBackground(_ color: Color, highContrastColor: Color = .black) -> some View {
        self.background(AccessibilityManager.shared.highContrastMode ? highContrastColor : color)
    }
    
    func highContrastForeground(_ color: Color, highContrastColor: Color = .white) -> some View {
        self.foregroundColor(AccessibilityManager.shared.highContrastMode ? highContrastColor : color)
    }
    
    func appBold() -> some View {
        self.fontWeight(AccessibilityManager.shared.boldTextMode ? .bold : nil)
    }
    
    func speakable(_ text: String) -> some View {
        self.onTapGesture {
            AccessibilityManager.shared.speak(text)
        }
    }
}
