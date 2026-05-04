//
//  ForgotPasswordView.swift
//  WedPlan
//
//  Created by COBSCCOMP242P-057 on 2026-04-04.
//

import SwiftUI

struct ForgotPasswordView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.dismiss) var dismiss
    @State private var email = ""
    @State private var isSending = false
    @State private var errorMessage = ""
    @State private var navigateToOTP = false
    @State private var testOTP = ""
    @State private var showTestAlert = false

    var body: some View {
        VStack(spacing: 32) {
            Spacer().frame(height: 40)
            
            // Header
            Text("Forgot Password")
                .font(AppFonts.heading(28))
                .foregroundColor(AppColors.textPrimary)

            // Icon (Matching Image)
            ZStack {
                Circle()
                    .fill(AppColors.primary.opacity(0.1))
                    .frame(width: 100, height: 100)
                Image(systemName: "lock.rectangle.on.rectangle.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 50, height: 50)
                    .foregroundColor(AppColors.primary)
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

            VStack(alignment: .leading, spacing: 8) {
                Text("EMAIL ADDRESS")
                    .font(AppFonts.caption(12))
                    .foregroundColor(AppColors.textSecondary)
                
                TextField("your.email@example.com", text: $email)
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                    .padding(.horizontal, 14)
                    .frame(height: 50)
                    .background(Color.white)
                    .cornerRadius(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(AppColors.inputBorder, lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
            }
            .padding(.horizontal, 24)

            if !errorMessage.isEmpty {
                VStack(spacing: 8) {
                    Text(errorMessage)
                        .font(AppFonts.body(13))
                        .foregroundColor(AppColors.error)
                        .multilineTextAlignment(.center)
                    
                    if errorMessage.contains("permissions") {
                        Text("Please update your Firestore Rules in the Firebase Console to allow OTP sending.")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(AppColors.primary)
                            .multilineTextAlignment(.center)
                    }
                }
                .padding(.horizontal, 24)
            }

            VStack(spacing: 16) {
                Button(action: sendResetOTP) {
                    if isSending {
                        ProgressView()
                            .tint(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(AppColors.primary)
                            .cornerRadius(10)
                    } else {
                        Text("Send Reset Link")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(AppColors.primary)
                            .cornerRadius(10)
                    }
                }
                .disabled(email.isEmpty || isSending)
                .opacity(email.isEmpty ? 0.6 : 1)
                
                Button(action: { dismiss() }) {
                    Text("Back to Sign In")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(AppColors.primary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(AppColors.primary, lineWidth: 1)
                        )
                }
            }
            .padding(.horizontal, 24)

            Spacer()
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
        .navigationDestination(isPresented: $navigateToOTP) {
            OTPVerifyView(email: email)
                .environmentObject(authVM)
        }
        .alert("Verification Code Sent", isPresented: $showTestAlert) {
            Button("OK") { navigateToOTP = true }
        } message: {
            Text("A reset link has been sent to your email. For your in-app verification, please use code: \(testOTP)")
        }
    }
    
    private func sendResetOTP() {
        guard !email.isEmpty else { return }
        
        isSending = true
        errorMessage = ""
        
        Task {
            do {
                // 1. Send REAL Firebase Reset Email
                try await authVM.sendPasswordReset(email: email)
                
                // 2. Generate local OTP for the UI flow
                let otp = OTPService.shared.generateOTP()
                self.testOTP = otp
                try await OTPService.shared.sendOTP(email: email, otp: otp)
                
                await MainActor.run {
                    isSending = false
                    showTestAlert = true
                }
            } catch {
                await MainActor.run {
                    errorMessage = "Error: \(error.localizedDescription)"
                    isSending = false
                }
            }
        }
    }
}
