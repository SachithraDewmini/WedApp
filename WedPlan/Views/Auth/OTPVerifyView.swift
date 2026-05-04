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
            Spacer().frame(height: 40)
            
            // Header
            Text("Verify Email")
                .font(AppFonts.heading(28))
                .foregroundColor(AppColors.textPrimary)
            
            // Icon (Matching Image)
            ZStack {
                Circle()
                    .fill(AppColors.primary.opacity(0.1))
                    .frame(width: 100, height: 100)
                Image(systemName: "lock.shield.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 50, height: 50)
                    .foregroundColor(AppColors.primary)
                    .overlay(
                        Image(systemName: "arrow.2.circlepath")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(AppColors.primary)
                            .offset(y: -5)
                    )
            }
            
            // Red Underlines
            VStack(spacing: 4) {
                Capsule()
                    .fill(AppColors.primary)
                    .frame(width: 120, height: 4)
                Capsule()
                    .fill(AppColors.primary)
                    .frame(width: 80, height: 4)
            }
            
            // OTP Boxes
            HStack(spacing: 16) {
                ForEach(0..<4, id: \.self) { index in
                    OTPBox(
                        text: $otpFields[index],
                        isFocused: focusedIndex == index
                    )
                    .focused($focusedIndex, equals: index)
                    .onChange(of: otpFields[index]) { oldValue, newValue in
                        handleOTPChange(at: index, newValue: newValue)
                    }
                }
            }
            
            // Verify Button
            Button(action: verifyCode) {
                if isVerifying {
                    ProgressView()
                        .tint(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(AppColors.primary)
                        .cornerRadius(10)
                } else {
                    Text("Verify Code")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(AppColors.primary)
                        .cornerRadius(10)
                }
            }
            .disabled(!isComplete || isVerifying)
            .opacity(isComplete && !isVerifying ? 1 : 0.5)
            .padding(.horizontal, 24)
            
            // Resend link
            Button(action: resendCode) {
                Text("Didn't receive? Resend code")
                    .font(AppFonts.body(14))
                    .foregroundColor(AppColors.textSecondary)
            }
            .disabled(!canResend)
            .opacity(canResend ? 1 : 0.6)
            
            if !verificationError.isEmpty {
                Text(verificationError)
                    .font(AppFonts.body(13))
                    .foregroundColor(AppColors.error)
                    .padding(.horizontal, 24)
                    .multilineTextAlignment(.center)
            }
            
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
    
    private func verifyCode() {
        guard isComplete else { return }
        isVerifying = true
        
        Task {
            do {
                let isValid = try await OTPService.shared.verifyOTP(email: email, code: enteredCode)
                await MainActor.run {
                    isVerifying = false
                    if isValid {
                        navigateToNewPassword = true
                    } else {
                        verificationError = "Invalid or expired code. Please try again."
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
    
    private func resendCode() {
        Task {
            do {
                let otp = OTPService.shared.generateOTP()
                try await OTPService.shared.sendOTP(email: email, otp: otp)
                await MainActor.run {
                    startTimer()
                    verificationError = ""
                    otpFields = ["", "", "", ""]
                    focusedIndex = 0
                }
            } catch {
                await MainActor.run {
                    verificationError = "Failed to resend. Please try again."
                }
            }
        }
    }
}

struct OTPBox: View {
    @Binding var text: String
    var isFocused: Bool
    
    var body: some View {
        TextField("", text: $text)
            .keyboardType(.numberPad)
            .multilineTextAlignment(.center)
            .font(.system(size: 24, weight: .bold))
            .foregroundColor(AppColors.textPrimary)
            .frame(width: 55, height: 60)
            .background(Color.white)
            .cornerRadius(10)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(isFocused ? AppColors.primary : AppColors.primary.opacity(0.3), lineWidth: 1.5)
            )
    }
}
