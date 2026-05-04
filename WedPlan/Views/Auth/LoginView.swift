//
//  LoginView.swift
//  WedPlan
//
//  Created by COBSCCOMP242P-057 on 2026-04-04.
//

// Views/Auth/LoginView.swift
// ✅ Full Face ID / Touch ID integration

import SwiftUI

struct LoginView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @State private var email = ""
    @State private var password = ""
    @State private var showPassword = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {

                // ── Header ──
                VStack(alignment: .leading, spacing: 6) {
                    (Text("Welcome back ").font(AppFonts.heading(30))
                     + Text("💕").font(.system(size: 30)))
                        .foregroundColor(AppColors.textPrimary)
                    Text("Sign in to see your impact")
                        .font(AppFonts.body(15))
                        .foregroundColor(AppColors.textSecondary)
                }
                .padding(.top, 48)

                // ── Face ID / Touch ID Button ──
                // Shows only if device supports biometrics
                if authVM.biometricAvailable {
                    Button(action: {
                        Task { await authVM.signInWithBiometrics() }
                    }) {
                        HStack(spacing: 10) {
                            Image(systemName: authVM.biometricIcon)
                                .font(.system(size: 20))
                            Text(authVM.biometricLabel)
                                .font(AppFonts.subheading(16))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(AppColors.primary)
                        .cornerRadius(12)
                    }

                    // OR Divider
                    HStack(spacing: 12) {
                        Rectangle().frame(height: 1).foregroundColor(AppColors.inputBorder)
                        Text("OR").font(AppFonts.caption(12)).foregroundColor(AppColors.textLight)
                        Rectangle().frame(height: 1).foregroundColor(AppColors.inputBorder)
                    }
                }

                // ── Email Field ──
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

                // ── Password Field ──
                VStack(alignment: .leading, spacing: 6) {
                    Text("PASSWORD")
                        .font(AppFonts.caption(12))
                        .foregroundColor(AppColors.textSecondary)

                    HStack {
                        Group {
                            if showPassword {
                                TextField("Enter your password", text: $password)
                            } else {
                                SecureField("Enter your password", text: $password)
                            }
                        }
                        .font(AppFonts.body(15))

                        Button(action: { showPassword.toggle() }) {
                            Image(systemName: showPassword ? "eye.slash" : "eye")
                                .foregroundColor(AppColors.textLight)
                        }
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 48)
                    .background(AppColors.inputFill)
                    .cornerRadius(8)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppColors.inputBorder, lineWidth: 1))

                    HStack {
                        Spacer()
                        NavigationLink(destination: ForgotPasswordView().environmentObject(authVM)) {
                            Text("Forgot Password?")
                                .font(AppFonts.caption(13))
                                .foregroundColor(AppColors.primary)
                        }
                    }
                }

                // ── Error Message ──
                if !authVM.errorMessage.isEmpty {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.circle.fill")
                            .foregroundColor(AppColors.error)
                        Text(authVM.errorMessage)
                            .font(AppFonts.body(13))
                            .foregroundColor(AppColors.error)
                    }
                }

                // ── Sign In Button ──
                Button(action: {
                    Task { await authVM.signIn(email: email, password: password) }
                }) {
                    if authVM.isLoading {
                        ProgressView().tint(.white)
                            .frame(maxWidth: .infinity).frame(height: 50)
                    } else {
                        Text("Sign In").primaryButtonStyle()
                    }
                }
                .disabled(email.isEmpty || password.isEmpty)
                .opacity(email.isEmpty || password.isEmpty ? 0.6 : 1)

                // ── Create Account ──
                NavigationLink(destination: BasicInfoView().environmentObject(authVM)) {
                    Text("Create Account").outlineButtonStyle()
                }

                // ── Terms ──
                Text("By continuing you agree to our Terms & Privacy Policy")
                    .font(AppFonts.body(12))
                    .foregroundColor(AppColors.textLight)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 40)
            }
            .padding(.horizontal, 24)
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationBarBackButtonHidden(false)
    }
}
