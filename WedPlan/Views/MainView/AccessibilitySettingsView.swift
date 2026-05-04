import SwiftUI
import UIKit
import Combine

struct AccessibilitySettingsView: View {
    @StateObject private var accessibilityManager = AccessibilityManager.shared
    
    // System status states to force updates
    @State private var isVoiceOverRunning = UIAccessibility.isVoiceOverRunning
    @State private var isReduceMotionEnabled = UIAccessibility.isReduceMotionEnabled
    @State private var isReduceTransparencyEnabled = UIAccessibility.isReduceTransparencyEnabled
    
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    var body: some View {
        List {
            Section {
                // VoiceOver
                Button(action: openSystemSettings) {
                    HStack {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("VoiceOver")
                                Text("Managed by iPhone")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        } icon: {
                            Image(systemName: "speaker.wave.3.fill")
                                .foregroundColor(.blue)
                        }
                        Spacer()
                        Text(isVoiceOverRunning ? "On" : "Off")
                            .foregroundColor(isVoiceOverRunning ? .green : .secondary)
                            .fontWeight(isVoiceOverRunning ? .bold : .regular)
                        Image(systemName: "arrow.up.forward.app")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                }
                .buttonStyle(PlainButtonStyle())
                
                // Reduce Motion
                Button(action: openSystemSettings) {
                    HStack {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Reduce Motion")
                                Text("Managed by iPhone")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        } icon: {
                            Image(systemName: "slowmo")
                                .foregroundColor(.purple)
                        }
                        Spacer()
                        Text(isReduceMotionEnabled ? "On" : "Off")
                            .foregroundColor(isReduceMotionEnabled ? .green : .secondary)
                            .fontWeight(isReduceMotionEnabled ? .bold : .regular)
                        Image(systemName: "arrow.up.forward.app")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                }
                .buttonStyle(PlainButtonStyle())
                
                // Reduce Transparency
                Button(action: openSystemSettings) {
                    HStack {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Reduce Transparency")
                                Text("Managed by iPhone")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        } icon: {
                            Image(systemName: "square.dotted")
                                .foregroundColor(.orange)
                        }
                        Spacer()
                        Text(isReduceTransparencyEnabled ? "On" : "Off")
                            .foregroundColor(isReduceTransparencyEnabled ? .green : .secondary)
                            .fontWeight(isReduceTransparencyEnabled ? .bold : .regular)
                        Image(systemName: "arrow.up.forward.app")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                }
                .buttonStyle(PlainButtonStyle())
            } header: {
                Text("SYSTEM SETTINGS (READ-ONLY)")
                    .foregroundColor(accessibilityManager.highContrastMode ? .black : .secondary)
            } footer: {
                Text("To change these settings, tap any item above to open your iPhone's System Settings.")
            }
            
            Section {
                // Haptic Feedback Toggle
                Toggle(isOn: $accessibilityManager.hapticFeedbackEnabled) {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Haptic Feedback")
                                .fontWeight(accessibilityManager.highContrastMode ? .bold : .regular)
                            Text("Vibrate on interactions")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    } icon: {
                        Image(systemName: "hand.tap.fill")
                            .foregroundColor(.pink)
                    }
                }
                .onChange(of: accessibilityManager.hapticFeedbackEnabled) { oldValue, newValue in
                    if newValue {
                        accessibilityManager.triggerHaptic(style: .heavy)
                    }
                }
                
                // High Contrast App Mode
                Toggle(isOn: $accessibilityManager.highContrastMode) {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Increase Contrast")
                                .fontWeight(accessibilityManager.highContrastMode ? .bold : .regular)
                            Text("Make text & icons sharper")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    } icon: {
                        Image(systemName: "circle.lefthalf.filled")
                            .foregroundColor(.indigo)
                    }
                }
                .onChange(of: accessibilityManager.highContrastMode) { oldValue, newValue in
                    accessibilityManager.triggerHaptic(style: .rigid)
                }
                
                // Bold Text Mode
                Toggle(isOn: $accessibilityManager.boldTextMode) {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Bold Text")
                                .fontWeight(accessibilityManager.boldTextMode ? .bold : .regular)
                            Text("Make all app text bolder")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    } icon: {
                        Image(systemName: "text.bold")
                            .foregroundColor(.green)
                    }
                }
                .onChange(of: accessibilityManager.boldTextMode) { oldValue, newValue in
                    accessibilityManager.triggerHaptic(style: .light)
                }
                
                // Speak on Tap Mode
                Toggle(isOn: $accessibilityManager.speakOnTapMode) {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("VoiceOver Mode (Tap to Speak)")
                                .fontWeight(accessibilityManager.boldTextMode ? .bold : .regular)
                            Text("Read text out loud when tapped")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    } icon: {
                        Image(systemName: "mouth.fill")
                            .foregroundColor(.red)
                    }
                }
                .onChange(of: accessibilityManager.speakOnTapMode) { oldValue, newValue in
                    if newValue {
                        accessibilityManager.speak("Voice over mode enabled. Tap any text to hear it.")
                    }
                }
            } header: {
                Text("APP FEATURES")
                    .foregroundColor(accessibilityManager.highContrastMode ? .black : .secondary)
            }
            
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Dynamic Text Preview")
                        .font(AppFonts.heading(20))
                        .speakable("Dynamic Text Preview")
                    
                    Text("This text will resize based on your system font settings. You can change this in System Settings > Display & Text Size.")
                        .font(AppFonts.body(15))
                        .foregroundColor(accessibilityManager.highContrastMode ? .black : .secondary)
                        .speakable("This text will resize based on your system font settings.")
                    
                    Text("Aa")
                        .font(.system(size: 40))
                        .fontWeight(accessibilityManager.boldTextMode ? .black : .medium)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding()
                        .background(accessibilityManager.highContrastMode ? Color.black : Color.gray.opacity(0.1))
                        .foregroundColor(accessibilityManager.highContrastMode ? .white : .primary)
                        .cornerRadius(10)
                        .speakable("Capital A, small a")
                }
                .padding(.vertical, 8)
            } header: {
                Text("TEXT SIZE")
                    .foregroundColor(accessibilityManager.highContrastMode ? .black : .secondary)
            }
            
            Section {
                Button(action: openSystemSettings) {
                    HStack {
                        Image(systemName: "gearshape.fill")
                        Text("Open iOS Accessibility Settings")
                        Spacer()
                        Image(systemName: "arrow.up.forward.app")
                            .font(.caption)
                    }
                    .foregroundColor(accessibilityManager.highContrastMode ? .black : AppColors.primary)
                    .fontWeight(accessibilityManager.highContrastMode ? .bold : .regular)
                }
            }
        }
        .navigationTitle("Accessibility")
        .navigationBarTitleDisplayMode(.inline)
        .onReceive(timer) { _ in
            // Periodically check system status as environment values might not update instantly in all cases
            isVoiceOverRunning = UIAccessibility.isVoiceOverRunning
            isReduceMotionEnabled = UIAccessibility.isReduceMotionEnabled
            isReduceTransparencyEnabled = UIAccessibility.isReduceTransparencyEnabled
        }
    }
    
    private func openSystemSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}
