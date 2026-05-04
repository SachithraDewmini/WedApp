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
            VStack(spacing: 32) {
                Spacer().frame(height: 40)
                
                // Header Icon
                ZStack {
                    Circle()
                        .fill(AppColors.primary)
                        .frame(width: 80, height: 80)
                    Image(systemName: "lock.shield.fill")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 40, height: 40)
                        .foregroundColor(.white)
                }
                
                Text("New Password")
                    .font(AppFonts.heading(28))
                    .foregroundColor(AppColors.textPrimary)

                VStack(alignment: .leading, spacing: 24) {
                    // New Password Field
                    VStack(alignment: .leading, spacing: 8) {
                        Text("New Password")
                            .font(AppFonts.caption(12))
                            .foregroundColor(AppColors.textSecondary)
                        
                        HStack {
                            if showNewPassword {
                                TextField("Create a new password", text: $newPassword)
                            } else {
                                SecureField("Create a new password", text: $newPassword)
                            }
                            
                            Button(action: { showNewPassword.toggle() }) {
                                Image(systemName: showNewPassword ? "eye.slash" : "eye")
                                    .foregroundColor(AppColors.textLight)
                            }
                        }
                        .padding(.horizontal, 14)
                        .frame(height: 50)
                        .background(Color.white)
                        .cornerRadius(10)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppColors.inputBorder, lineWidth: 1))
                        
                        // Validation Hints
                        VStack(alignment: .leading, spacing: 6) {
                            ValidationRow(text: "At least 8 characters", isValid: passwordValid)
                            ValidationRow(text: "Include numbers and letters", isValid: hasNumber && hasLetter)
                        }
                    }

                    // Confirm Password Field
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Confirmed Password")
                            .font(AppFonts.caption(12))
                            .foregroundColor(AppColors.textSecondary)
                        
                        HStack {
                            if showConfirmPassword {
                                TextField("Re-enter your password", text: $confirmPassword)
                            } else {
                                SecureField("Re-enter your password", text: $confirmPassword)
                            }
                        }
                        .padding(.horizontal, 14)
                        .frame(height: 50)
                        .background(Color.white)
                        .cornerRadius(10)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppColors.inputBorder, lineWidth: 1))
                    }
                }
                .padding(.horizontal, 24)

                if !errorMessage.isEmpty {
                    Text(errorMessage)
                        .font(AppFonts.body(13))
                        .foregroundColor(AppColors.error)
                        .padding(.horizontal, 24)
                }

                if showSuccess {
                    Text("Password updated successfully!")
                        .font(AppFonts.body(14))
                        .foregroundColor(AppColors.success)
                }

                Button(action: updatePassword) {
                    if isUpdating {
                        ProgressView().tint(.white)
                            .frame(maxWidth: .infinity).frame(height: 52)
                            .background(AppColors.primary).cornerRadius(10)
                    } else {
                        Text("Update Password")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity).frame(height: 52)
                            .background(AppColors.primary).cornerRadius(10)
                    }
                }
                .disabled(!isReady || isUpdating)
                .opacity(isReady && !isUpdating ? 1 : 0.5)
                .padding(.horizontal, 24)
                .padding(.top, 10)
                
                Spacer()
            }
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
        .navigationDestination(isPresented: $navigateToLogin) {
            LoginView()
                .environmentObject(authVM)
        }
    }

    private func updatePassword() {
        guard isReady else { return }
        isUpdating = true
        
        // Simulating update for demo purposes
        // In a real app, this would use the oobCode or a Cloud Function
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            self.isUpdating = false
            self.showSuccess = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                self.navigateToLogin = true
            }
        }
    }
}

struct ValidationRow: View {
    let text: String
    let isValid: Bool
    
    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(isValid ? AppColors.success : AppColors.textLight.opacity(0.3))
                .frame(width: 6, height: 6)
            Text(text)
                .font(.system(size: 12))
                .foregroundColor(isValid ? AppColors.success : AppColors.textSecondary)
        }
    }
}
