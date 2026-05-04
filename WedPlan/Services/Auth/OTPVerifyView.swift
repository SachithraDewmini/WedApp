//
//  OTPVerifyView.swift
//  WedPlan
//
//  Created by COBSCCOMP242P-057 on 2026-04-04.
//

import SwiftUI

struct OTPVerifyView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.dismiss) var dismiss
    
    var email: String
    
    @State private var otpFields: [String] = ["", "", "", ""]
    @FocusState private var focusedIndex: Int?
    @State private var timeRemaining: Int = 300 // 5 minutes
    @State private var canResend: Bool = false
    @State private var navigateToNewPassword: Bool = false
    @State private var verificationError: String = ""
    @State private var isVerifying: Bool = false
    @State private var timer: Timer?
    
    private var isComplete: Bool {
        otpFields.allSatisfy { $0.count == 1 }
    }
    
    private var enteredCode: String {
        otpFields.joined()
    }
    
    var body: some View {
        VStack(spacing: 32) {
            Spacer()
            
            // Back button
            HStack {
                Button(action: { dismiss() }) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(AppColors.primary)
                }
                Spacer()
            }
            .padding(.horizontal, 24)
            
            // Icon
            ZStack {
                Circle()
                    .fill(AppColors.primary.opacity(0.1))
                    .frame(width: 110, height: 110)
                Image(systemName: "123.rectangle.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 52, height: 52)
                    .foregroundColor(AppColors.primary)
            }
            
            // Title
            VStack(spacing: 8) {
                Text("Verify Code")
                    .font(AppFonts.heading(28))
                    .foregroundColor(AppColors.textPrimary)
                Text("We sent a 4-digit code to")
                    .font(AppFonts.body(15))
                    .foregroundColor(AppColors.textSecondary)
                Text(email)
                    .font(AppFonts.subheading(15))
                    .foregroundColor(AppColors.primary)
            }
            
            // OTP Boxes
            HStack(spacing: 16) {
                ForEach(0..<4, id: \.self) { index in
                    OTPBox(
                        text: $otpFields[index],
                        isFocused: focusedIndex == index
                    )
                    .focused($focusedIndex, equals: index)
                    .onChange(of: otpFields[index]) { newValue in
                        handleOTPChange(at: index, newValue: newValue)
                    }
                }
            }
            
            // Timer / Resend
            VStack(spacing: 8) {
                if canResend {
                    Button(action: resendCode) {
                        Text("Resend Code")
                            .font(AppFonts.subheading(15))
                            .foregroundColor(AppColors.primary)
                    }
                } else {
                    HStack(spacing: 4) {
                        Text("Code expires in")
                            .font(AppFonts.body(14))
                            .foregroundColor(AppColors.textSecondary)
                        Text(formatTime(timeRemaining))
                            .font(AppFonts.subheading(14))
                            .foregroundColor(AppColors.error)
                    }
                }
            }
            
            // Error message
            if !verificationError.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.circle.fill")
                        .foregroundColor(AppColors.error)
                    Text(verificationError)
                        .font(AppFonts.body(13))
                        .foregroundColor(AppColors.error)
                }
                .padding(.horizontal, 24)
                .multilineTextAlignment(.center)
            }
            
            // Verify Button
            Button(action: verifyCode) {
                if isVerifying {
                    ProgressView()
                        .tint(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                } else {
                    Text("Verify Code")
                        .primaryButtonStyle()
                }
            }
            .disabled(!isComplete || isVerifying)
            .opacity(isComplete && !isVerifying ? 1 : 0.5)
            .padding(.horizontal, 28)
            
            Spacer()
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
        .onAppear {
            focusedIndex = 0
            startTimer()
        }
        .onDisappear {
            timer?.invalidate()
        }
        .navigationDestination(isPresented: $navigateToNewPassword) {
            NewPasswordView()
                .environmentObject(authVM)
        }
    }
    
    // MARK: - Helper Functions
    private func handleOTPChange(at index: Int, newValue: String) {
        if newValue.count > 1 {
            otpFields[index] = String(newValue.suffix(1))
        }
        if newValue.count == 1 && index < 3 {
            focusedIndex = index + 1
        }
        if newValue.isEmpty && index > 0 {
            focusedIndex = index - 1
        }
        if verificationError != "" {
            verificationError = ""
        }
    }
    
    private func formatTime(_ seconds: Int) -> String {
        let minutes = seconds / 60
        let remainingSeconds = seconds % 60
        return String(format: "%02d:%02d", minutes, remainingSeconds)
    }
    
    // MARK: - Verify Code with Firestore
    private func verifyCode() {
        guard isComplete else { return }
        
        isVerifying = true
        verificationError = ""
        
        Task {
            do {
                let isValid = try await OTPService.shared.verifyOTP(email: email, code: enteredCode)
                
                await MainActor.run {
                    isVerifying = false
                    if isValid {
                        navigateToNewPassword = true
                    } else {
                        verificationError = "Invalid or expired verification code. Please try again."
                    }
                }
            } catch {
                await MainActor.run {
                    isVerifying = false
                    verificationError = "Verification failed: \(error.localizedDescription)"
                }
            }
        }
    }
    
    // MARK: - Timer
    private func startTimer() {
        timer?.invalidate()
        timeRemaining = 300
        canResend = false
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { t in
            DispatchQueue.main.async {
                if self.timeRemaining > 0 {
                    self.timeRemaining -= 1
                } else {
                    self.canResend = true
                    t.invalidate()
                }
            }
        }
    }
    
    // MARK: - Resend Code
    private func resendCode() {
        Task {
            do {
                let otp = OTPService.shared.generateOTP()
                try await OTPService.shared.sendOTP(email: email, otp: otp)
                
                await MainActor.run {
                    startTimer()
                    verificationError = ""
                    // Clear OTP fields
                    otpFields = ["", "", "", ""]
                    focusedIndex = 0
                }
            } catch {
                await MainActor.run {
                    verificationError = "Failed to resend code. Please try again."
                }
            }
        }
    }
}

// MARK: - OTP Box Component
struct OTPBox: View {
    @Binding var text: String
    var isFocused: Bool
    
    var body: some View {
        TextField("", text: $text)
            .keyboardType(.numberPad)
            .multilineTextAlignment(.center)
            .font(.system(size: 26, weight: .bold, design: .rounded))
            .foregroundColor(AppColors.textPrimary)
            .frame(width: 62, height: 68)
            .background(AppColors.inputFill)
            .cornerRadius(14)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(
                        isFocused ? AppColors.primary : AppColors.inputBorder,
                        lineWidth: isFocused ? 2.5 : 1
                    )
            )
            .shadow(
                color: isFocused ? AppColors.primary.opacity(0.15) : .clear,
                radius: 6
            )
    }
}
