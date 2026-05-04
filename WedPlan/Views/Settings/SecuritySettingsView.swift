//
//  SecuritySettingsView.swift
//  WedPlan
//

import SwiftUI
import LocalAuthentication

struct SecuritySettingsView: View {
    @State private var isFaceIDEnabled = false
    @State private var isPasscodeEnabled = false
    @State private var showingPasscodeSetup = false
    @State private var biometricType: LABiometryType = .none
    
    var body: some View {
        List {
            Section {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Image(systemName: biometricIcon)
                                .foregroundColor(AppColors.primary)
                            Text(biometricLabel)
                                .font(.system(size: 16, weight: .medium))
                        }
                        Text("Use \(biometricLabel) to log in to WedPlan securely")
                            .font(.system(size: 12))
                            .foregroundColor(AppColors.textSecondary)
                    }
                    Spacer()
                    Toggle("", isOn: $isFaceIDEnabled)
                        .toggleStyle(SwitchToggleStyle(tint: AppColors.primary))
                        .onChange(of: isFaceIDEnabled) { oldValue, newValue in
                            UserDefaults.standard.set(newValue, forKey: "faceIDEnabled")
                        }
                }
                .padding(.vertical, 4)
            } header: {
                Text("BIOMETRIC AUTHENTICATION")
                    .font(.system(size: 12, weight: .semibold))
            } footer: {
                VStack(alignment: .leading, spacing: 8) {
                    if biometricType == .none {
                        HStack(spacing: 4) {
                            Image(systemName: "exclamationmark.triangle.fill")
                            Text("Face ID/Touch ID is not set up on this device.")
                        }
                        .foregroundColor(.orange)
                        .font(.system(size: 11, weight: .medium))
                    }
                    Text("Enable to log in to WedPlan securely without entering your password each time.")
                        .font(.system(size: 12))
                }
                .padding(.top, 4)
            }
            
            Section {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Passcode")
                            .font(.system(size: 16, weight: .medium))
                        Text("Set a 6-digit passcode as backup")
                            .font(.system(size: 12))
                            .foregroundColor(AppColors.textSecondary)
                    }
                    Spacer()
                    Button(action: { showingPasscodeSetup = true }) {
                        Text(isPasscodeEnabled ? "Change" : "Set Up")
                            .foregroundColor(AppColors.primary)
                    }
                }
                .padding(.vertical, 4)
            } header: {
                Text("PASSCODE")
                    .font(.system(size: 12, weight: .semibold))
            }
            
            Section {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Data Privacy")
                            .font(.system(size: 16, weight: .medium))
                        Text("Learn how we protect your data")
                            .font(.system(size: 12))
                            .foregroundColor(AppColors.textSecondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14))
                        .foregroundColor(AppColors.textLight)
                }
                .padding(.vertical, 4)
            } header: {
                Text("PRIVACY")
                    .font(.system(size: 12, weight: .semibold))
            }
        }
        .navigationTitle("Security")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            checkBiometricAvailability()
            loadSettings()
        }
        .sheet(isPresented: $showingPasscodeSetup) {
            PasscodeSetupView(isPasscodeEnabled: $isPasscodeEnabled)
        }
    }
    
    private var biometricIcon: String {
        switch biometricType {
        case .faceID: return "faceid"
        case .touchID: return "touchid"
        default: return "lock.fill"
        }
    }
    
    private var biometricLabel: String {
        switch biometricType {
        case .faceID: return "Face ID"
        case .touchID: return "Touch ID"
        default: return "Biometric"
        }
    }
    
    private func checkBiometricAvailability() {
        let context = LAContext()
        var error: NSError?
        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            biometricType = context.biometryType
        }
    }
    
    private func loadSettings() {
        // Load saved settings from UserDefaults
        isFaceIDEnabled = UserDefaults.standard.bool(forKey: "faceIDEnabled")
        isPasscodeEnabled = UserDefaults.standard.bool(forKey: "passcodeEnabled")
    }
}

// MARK: - Passcode Setup View
struct PasscodeSetupView: View {
    @Binding var isPasscodeEnabled: Bool
    @State private var passcode = ""
    @State private var confirmPasscode = ""
    @State private var showError = false
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            VStack(spacing: 30) {
                Text("Set a Passcode")
                    .font(.system(size: 24, weight: .bold))
                
                SecureField("Enter 6-digit passcode", text: $passcode)
                    .keyboardType(.numberPad)
                    .textContentType(.oneTimeCode)
                    .font(.system(size: 20, weight: .medium))
                    .multilineTextAlignment(.center)
                    .frame(width: 200)
                    .padding()
                    .background(AppColors.inputFill)
                    .cornerRadius(12)
                
                SecureField("Confirm passcode", text: $confirmPasscode)
                    .keyboardType(.numberPad)
                    .textContentType(.oneTimeCode)
                    .font(.system(size: 20, weight: .medium))
                    .multilineTextAlignment(.center)
                    .frame(width: 200)
                    .padding()
                    .background(AppColors.inputFill)
                    .cornerRadius(12)
                
                if showError {
                    Text("Passcodes do not match")
                        .foregroundColor(AppColors.error)
                        .font(.system(size: 14))
                }
                
                Button(action: savePasscode) {
                    Text("Save Passcode")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 200, height: 50)
                        .background(AppColors.primary)
                        .cornerRadius(12)
                }
                .disabled(passcode.count != 6 || confirmPasscode.count != 6)
            }
            .padding()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
    
    private func savePasscode() {
        if passcode == confirmPasscode && passcode.count == 6 {
            UserDefaults.standard.set(passcode, forKey: "userPasscode")
            UserDefaults.standard.set(true, forKey: "passcodeEnabled")
            isPasscodeEnabled = true
            dismiss()
        } else {
            showError = true
        }
    }
}
