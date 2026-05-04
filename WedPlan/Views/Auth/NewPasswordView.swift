//
//  NewPasswordView.swift
//  WedPlan
//
//  Created by COBSCCOMP242P-057 on 2026-04-04.
//

import SwiftUI
import FirebaseAuth

struct NewPasswordView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var newPassword: String = ""
    @State private var confirmPassword: String = ""
    @State private var showNewPassword: Bool = false
    @State private var showConfirmPassword: Bool = false
    @State private var isUpdating: Bool = false
    @State private var errorMessage: String = ""
    @State private var showSuccess: Bool = false
    @State private var navigateToLogin: Bool = false

    private var passwordValid: Bool { newPassword.count >= 8 }
    private var hasNumber: Bool { newPassword.rangeOfCharacter(from: .decimalDigits) != nil }
    private var hasLetter: Bool { newPassword.rangeOfCharacter(from: .letters) != nil }
    private var passwordsMatch: Bool { newPassword == confirmPassword && !confirmPassword.isEmpty }
    private var isReady: Bool { passwordValid && passwordsMatch && hasNumber && hasLetter }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                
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
                .padding(.top, 16)

                // Header
                HStack(spacing: 12) {
                    Image(systemName: "lock.shield.fill")
                        .foregroundColor(AppColors.primary)
                        .font(.system(size: 26))
                    Text("WedPlan")
                        .font(AppFonts.heading(20))
                        .foregroundColor(AppColors.textPrimary)
                }
                .padding(.horizontal, 24)

                VStack(alignment: .leading, spacing: 6) {
                    Text("New Password")
                        .font(AppFonts.heading(26))
                        .foregroundColor(AppColors.textPrimary)
                    Text("Set a strong password for your account")
                        .font(AppFonts.body(14))
                        .foregroundColor(AppColors.textSecondary)
                }
                .padding(.horizontal, 24)

                // New Password Field
                VStack(alignment: .leading, spacing: 8) {
                    Text("New Password")
                        .font(AppFonts.caption(12))
                        .foregroundColor(AppColors.textSecondary)

                    HStack {
                        Group {
                            if showNewPassword {
                                TextField("Create a new password", text: $newPassword)
                            } else {
                                SecureField("Create a new password", text: $newPassword)
                            }
                        }
                        .font(AppFonts.body(15))
                        .textContentType(.newPassword)
                        .autocapitalization(.none)

                        Button(action: { showNewPassword.toggle() }) {
                            Image(systemName: showNewPassword ? "eye.slash" : "eye")
                                .foregroundColor(AppColors.textLight)
                        }
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 50)
                    .background(AppColors.inputFill)
                    .cornerRadius(10)
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppColors.inputBorder, lineWidth: 1))

                    // Validation Hints
                    VStack(alignment: .leading, spacing: 4) {
                        ValidationRow(text: "At least 8 characters", isValid: passwordValid)
                        ValidationRow(text: "Include numbers and letters", isValid: hasNumber && hasLetter)
                    }
                    .padding(.top, 4)
                }
                .padding(.horizontal, 24)

                // Confirm Password Field
                VStack(alignment: .leading, spacing: 8) {
                    Text("Confirm Password")
                        .font(AppFonts.caption(12))
                        .foregroundColor(AppColors.textSecondary)

                    HStack {
                        Group {
                            if showConfirmPassword {
                                TextField("Re-enter your password", text: $confirmPassword)
                            } else {
                                SecureField("Re-enter your password", text: $confirmPassword)
                            }
                        }
                        .font(AppFonts.body(15))
                        .textContentType(.newPassword)
                        .autocapitalization(.none)

                        Button(action: { showConfirmPassword.toggle() }) {
                            Image(systemName: showConfirmPassword ? "eye.slash" : "eye")
                                .foregroundColor(AppColors.textLight)
                        }
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 50)
                    .background(AppColors.inputFill)
                    .cornerRadius(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(
                                confirmPassword.isEmpty ? AppColors.inputBorder :
                                    (passwordsMatch ? AppColors.success : AppColors.error),
                                lineWidth: 1
                            )
                    )

                    if !confirmPassword.isEmpty && !passwordsMatch {
                        Text("Passwords do not match")
                            .font(AppFonts.body(12))
                            .foregroundColor(AppColors.error)
                    }
                }
                .padding(.horizontal, 24)

                // Error
                if !errorMessage.isEmpty {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.circle.fill")
                            .foregroundColor(AppColors.error)
                        Text(errorMessage)
                            .font(AppFonts.body(13))
                            .foregroundColor(AppColors.error)
                    }
                    .padding(.horizontal, 24)
                }

                // Success Banner
                if showSuccess {
                    HStack(spacing: 10) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(AppColors.success)
                        Text("Password updated successfully!")
                            .font(AppFonts.body(14))
                            .foregroundColor(AppColors.success)
                    }
                    .padding(14)
                    .background(AppColors.success.opacity(0.08))
                    .cornerRadius(10)
                    .padding(.horizontal, 24)
                }

                // Update Button
                Button(action: updatePassword) {
                    if isUpdating {
                        ProgressView()
                            .tint(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                    } else {
                        Text("Update Password")
                            .primaryButtonStyle()
                    }
                }
                .disabled(!isReady || isUpdating)
                .opacity(isReady && !isUpdating ? 1 : 0.5)
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
        .navigationDestination(isPresented: $navigateToLogin) {
            LoginView()
                .environmentObject(authVM)
        }
    }

    // MARK: - Update Password via Firebase
    private func updatePassword() {
        guard isReady else { return }
        
        isUpdating = true
        errorMessage = ""
        
        // Update password for current signed-in user
        if let user = Auth.auth().currentUser {
            user.updatePassword(to: newPassword) { error in
                DispatchQueue.main.async {
                    self.isUpdating = false
                    if let error = error {
                        self.errorMessage = error.localizedDescription
                    } else {
                        self.showSuccess = true
                        // Navigate to login after 1.5 seconds
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                            self.navigateToLogin = true
                        }
                    }
                }
            }
        } else {
            // User not signed in - this is the password reset flow
            self.isUpdating = false
            self.errorMessage = "Please use the link in your email to reset your password."
        }
    }
}

// MARK: - Validation Row Component
struct ValidationRow: View {
    let text: String
    let isValid: Bool
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: isValid ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 14))
                .foregroundColor(isValid ? AppColors.success : AppColors.textLight)
            Text(text)
                .font(AppFonts.body(12))
                .foregroundColor(isValid ? AppColors.success : AppColors.textLight)
        }
    }
}
