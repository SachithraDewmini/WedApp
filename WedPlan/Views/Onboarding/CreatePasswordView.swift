//
//  CreatePasswordView.swift
//  WedPlan
//
//  Created by COBSCCOMP242P-057 on 2026-04-04.
//

import SwiftUI
import LocalAuthentication

struct CreatePasswordView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var agreedToTerms = false

    private var passwordsMatch: Bool { password == confirmPassword && !password.isEmpty }
    private var isValid: Bool { password.count >= 8 && passwordsMatch && agreedToTerms }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                ProgressDotsView(current: 3, total: 3)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Create a").font(AppFonts.heading(28)).foregroundColor(AppColors.textPrimary)
                    Text("Strong password").font(.system(size: 28, weight: .bold, design: .rounded)).italic().foregroundColor(AppColors.primary)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Password").font(AppFonts.caption(12)).foregroundColor(AppColors.textSecondary)
                    SecureField("Create a password", text: $password).inputFieldStyle()
                    VStack(alignment: .leading, spacing: 2) {
                        Label("At least 8 characters", systemImage: password.count >= 8 ? "checkmark.circle.fill" : "circle")
                            .font(AppFonts.body(12))
                            .foregroundColor(password.count >= 8 ? AppColors.success : AppColors.textLight)
                        Label("Include numbers and letters",
                              systemImage: password.rangeOfCharacter(from: .decimalDigits) != nil ? "checkmark.circle.fill" : "circle")
                            .font(AppFonts.body(12))
                            .foregroundColor(password.rangeOfCharacter(from: .decimalDigits) != nil ? AppColors.success : AppColors.textLight)
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Confirmed Password").font(AppFonts.caption(12)).foregroundColor(AppColors.textSecondary)
                    SecureField("Re-enter your password", text: $confirmPassword).inputFieldStyle()
                }

                HStack(alignment: .top, spacing: 10) {
                    Button(action: { agreedToTerms.toggle() }) {
                        Image(systemName: agreedToTerms ? "checkmark.square.fill" : "square")
                            .foregroundColor(agreedToTerms ? AppColors.primary : AppColors.error)
                            .font(.system(size: 20))
                    }
                    Text("Agree to Terms & Privacy Policy")
                        .font(AppFonts.body(13)).foregroundColor(AppColors.textSecondary)
                }

                // ── Face ID Toggle ──
                if authVM.biometricAvailable {
                    HStack(spacing: 12) {
                        Image(systemName: authVM.biometricIcon)
                            .font(.system(size: 20))
                            .foregroundColor(AppColors.primary)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Enable \(authVM.biometricType == .faceID ? "Face ID" : "Touch ID")")
                                .font(AppFonts.subheading(14))
                            Text("For faster login next time")
                                .font(AppFonts.caption(12))
                                .foregroundColor(AppColors.textSecondary)
                        }
                        
                        Spacer()
                        
                        Toggle("", isOn: $authVM.enableFaceIDOnRegistration)
                            .toggleStyle(SwitchToggleStyle(tint: AppColors.primary))
                            .labelsHidden()
                    }
                    .padding()
                    .background(AppColors.inputFill)
                    .cornerRadius(12)
                }

                if !authVM.errorMessage.isEmpty {
                    Text(authVM.errorMessage).font(AppFonts.body(13)).foregroundColor(AppColors.error)
                }

                Button(action: {
                    Task { await authVM.createAccount(password: password) }
                }) {
                    if authVM.isLoading {
                        ProgressView().tint(.white).frame(maxWidth: .infinity).frame(height: 50)
                    } else {
                        Text("Create My Account").primaryButtonStyle()
                    }
                }
                .disabled(!isValid)
                .opacity(isValid ? 1 : 0.6)
            }
            .padding(.horizontal, 24).padding(.vertical, 24)
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationBarTitle("", displayMode: .inline)
    }
}
