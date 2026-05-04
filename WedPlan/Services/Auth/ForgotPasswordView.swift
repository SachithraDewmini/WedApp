//
//  ForgotPasswordView.swift
//  WedPlan
//
//  Created by COBSCCOMP242P-057 on 2026-04-04.
//

import SwiftUI

struct ForgotPasswordView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @State private var email = ""
    @State private var isSending = false
    @State private var errorMessage = ""
    @State private var navigateToOTP = false
    @State private var otpCode = ""

    var body: some View {
        VStack(spacing: 28) {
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
            
            Image(systemName: "number.circle.fill")
                .resizable().scaledToFit().frame(width: 70, height: 70)
                .foregroundColor(AppColors.primary)

            Text("Forgot Password")
                .font(AppFonts.heading(26))
                .foregroundColor(AppColors.textPrimary)

            Text("Enter your email address and we'll send you a 4-digit verification code.")
                .font(AppFonts.body(14))
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            VStack(alignment: .leading, spacing: 6) {
                Text("EMAIL ADDRESS")
                    .font(AppFonts.caption(12))
                    .foregroundColor(AppColors.textSecondary)
                TextField("your.email@example.com", text: $email)
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                    .inputFieldStyle()
            }
            .padding(.horizontal, 24)

            if !errorMessage.isEmpty {
                Text(errorMessage)
                    .font(AppFonts.body(13))
                    .foregroundColor(AppColors.error)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }

            Button(action: sendOTPCode) {
                if isSending {
                    ProgressView()
                        .tint(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                } else {
                    Text("Send Verification Code")
                        .primaryButtonStyle()
                }
            }
            .disabled(email.isEmpty || isSending)
            .opacity(email.isEmpty ? 0.6 : 1)
            .padding(.horizontal, 24)

            Spacer()
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
        .navigationDestination(isPresented: $navigateToOTP) {
            OTPVerifyView(email: email)
                .environmentObject(authVM)
        }
    }
    
    private func sendOTPCode() {
        guard !email.isEmpty else { return }
        
        isSending = true
        errorMessage = ""
        
        Task {
            do {
                // Generate and send OTP
                let otp = OTPService.shared.generateOTP()
                try await OTPService.shared.sendOTP(email: email, otp: otp)
                
                await MainActor.run {
                    isSending = false
                    navigateToOTP = true
                }
            } catch {
                await MainActor.run {
                    errorMessage = "Failed to send code: \(error.localizedDescription)"
                    isSending = false
                }
            }
        }
    }
    
    @Environment(\.dismiss) private var dismiss
}
