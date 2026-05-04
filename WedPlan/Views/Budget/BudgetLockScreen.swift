//
//  BudgetLockView.swift
//  WedPlan
//
//  Created by COBSCCOMP242P-057 on 2026-04-04.
//


import SwiftUI
import LocalAuthentication

struct BudgetLockScreen: View {
    @Binding var isUnlocked: Bool
    @ObservedObject var budgetVM: BudgetViewModel
    @State private var showingPasscode = false
    @State private var isAuthenticating = false
    
    var body: some View {
        VStack(spacing: 30) {
            Spacer()
            
            // Lock Icon
            ZStack {
                Circle()
                    .fill(AppColors.primary.opacity(0.1))
                    .frame(width: 100, height: 100)
                
                Image(systemName: "lock.fill")
                    .font(.system(size: 45))
                    .foregroundColor(AppColors.primary)
            }
            
            Text("Budget Locked")
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(AppColors.textPrimary)
            
            Text("Authenticate to view sensitive details")
                .font(.system(size: 14))
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)
            
            VStack(spacing: 20) {
                // Face ID Button
                if budgetVM.biometricType != .none {
                    Button(action: authenticateWithBiometrics) {
                        VStack(spacing: 8) {
                            Image(systemName: biometricIcon)
                                .font(.system(size: 35))
                                .foregroundColor(AppColors.primary)
                            
                            Text(biometricLabel)
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(AppColors.primary)
                            
                            Text(biometricSubtitle)
                                .font(.system(size: 12))
                                .foregroundColor(AppColors.textLight)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 20)
                        .background(AppColors.primary.opacity(0.08))
                        .cornerRadius(16)
                    }
                    .disabled(isAuthenticating)
                }
                
                // Passcode Button
                Button(action: { showingPasscode = true }) {
                    Text("Enter Passcode Instead")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(AppColors.primary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
            }
            .padding(.horizontal, 30)
            
            Spacer()
        }
        .background(AppColors.background.ignoresSafeArea())
        .sheet(isPresented: $showingPasscode) {
            PasscodeEntryScreen(isUnlocked: $isUnlocked)
        }
        .overlay {
            if isAuthenticating {
                Color.black.opacity(0.3)
                    .ignoresSafeArea()
                    .overlay {
                        ProgressView()
                            .tint(.white)
                            .scaleEffect(1.5)
                    }
            }
        }
    }
    
    private func authenticateWithBiometrics() {
        isAuthenticating = true
        Task {
            let success = await budgetVM.authenticateWithBiometrics()
            await MainActor.run {
                isAuthenticating = false
                if success {
                    withAnimation {
                        isUnlocked = true
                        budgetVM.isBudgetLocked = false
                    }
                }
            }
        }
    }
    
    private var biometricIcon: String {
        switch budgetVM.biometricType {
        case .faceID:
            return "faceid"
        case .touchID:
            return "touchid"
        default:
            return "lock.fill"
        }
    }
    
    private var biometricLabel: String {
        switch budgetVM.biometricType {
        case .faceID:
            return "Face ID"
        case .touchID:
            return "Touch ID"
        default:
            return "Biometric"
        }
    }
    
    private var biometricSubtitle: String {
        switch budgetVM.biometricType {
        case .faceID:
            return "Look at your iPhone to unlock"
        case .touchID:
            return "Touch the sensor to unlock"
        default:
            return "Authenticate to unlock"
        }
    }
}

// MARK: - Passcode Entry Screen
struct PasscodeEntryScreen: View {
    @Binding var isUnlocked: Bool
    @State private var passcode = ""
    @State private var showError = false
    @Environment(\.dismiss) var dismiss
    
    let correctPasscode = "123456"
    
    var body: some View {
        VStack(spacing: 25) {
            Spacer()
            
            Text("Enter Passcode")
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(AppColors.textPrimary)
            
            // Passcode Dots
            HStack(spacing: 20) {
                ForEach(0..<6, id: \.self) { index in
                    Circle()
                        .fill(index < passcode.count ? AppColors.primary : AppColors.inputBorder)
                        .frame(width: 16, height: 16)
                }
            }
            
            // Hidden TextField
            TextField("", text: $passcode)
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
                .frame(width: 0, height: 0)
                .opacity(0)
                .onChange(of: passcode) { newValue in
                    if newValue.count == 6 {
                        verifyPasscode()
                    }
                    if newValue.count > 6 {
                        passcode = String(newValue.prefix(6))
                    }
                }
            
            if showError {
                Text("Incorrect passcode")
                    .font(.system(size: 13))
                    .foregroundColor(AppColors.error)
            }
            
            Spacer()
            
            // Number Pad
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 16) {
                ForEach(1...9, id: \.self) { number in
                    NumberButton(number: "\(number)", action: { passcode.append("\(number)") })
                }
                NumberButton(number: "", action: {})
                    .hidden()
                NumberButton(number: "0", action: { passcode.append("0") })
                NumberButton(number: "⌫", action: { if !passcode.isEmpty { passcode.removeLast() } })
            }
            .padding(.horizontal, 40)
            .padding(.bottom, 30)
        }
        .background(AppColors.background)
        .onAppear {
            // Auto-focus the text field
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                UIApplication.shared.sendAction(#selector(UIResponder.becomeFirstResponder), to: nil, from: nil, for: nil)
            }
        }
    }
    
    private func verifyPasscode() {
        if passcode == correctPasscode {
            isUnlocked = true
            dismiss()
        } else {
            showError = true
            passcode = ""
            
            // Hide error after 2 seconds
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                showError = false
            }
        }
    }
}

struct NumberButton: View {
    let number: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(number)
                .font(.system(size: 28, weight: .medium))
                .foregroundColor(number == "⌫" ? AppColors.primary : AppColors.textPrimary)
                .frame(width: 70, height: 70)
                .background(number == "⌫" ? AppColors.primary.opacity(0.1) : Color.white)
                .clipShape(Circle())
                .shadow(color: Color.black.opacity(0.05), radius: 5)
        }
        .disabled(number.isEmpty)
    }
}
