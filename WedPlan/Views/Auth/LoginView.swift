//
//  LoginView.swift
//  WedPlan
//
//  Created by COBSCCOMP242P-057 on 2026-04-04.
//

import SwiftUI
import LocalAuthentication

struct LoginView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @State private var email = ""
    @State private var password = ""
    @State private var showPassword = false
    @State private var autoLoginAttempted = false
    @AppStorage("faceIDEnabled") private var faceIDEnabled = false
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                
                // ── Header ──
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Welcome back")
                            .font(.system(size: 34, weight: .bold, design: .serif))
                            .foregroundColor(AppColors.textPrimary)
                        Text("Sign in to see your impact")
                            .font(.system(size: 16))
                            .foregroundColor(AppColors.textSecondary.opacity(0.7))
                    }
                    
                    Spacer()
                    
                    // Hearts Emoji (Styled)
                    Text("💕")
                        .font(.system(size: 40))
                        .offset(y: 5)
                }
                .padding(.top, 60)
                
                // ── Face ID / Touch ID Button ──
                if authVM.biometricAvailable || faceIDEnabled {
                    Button(action: {
                        if !faceIDEnabled {
                            authVM.errorMessage = "Please enable \(authVM.biometricLabel.lowercased()) in Settings > Security"
                        } else if !authVM.hasSavedCredentials {
                            authVM.errorMessage = "Sign in manually once to enable \(authVM.biometricLabel.lowercased())"
                        } else {
                            Task { await authVM.signInWithBiometrics() }
                        }
                    }) {
                        HStack(spacing: 12) {
                            Image(systemName: authVM.biometricIcon)
                                .font(.system(size: 20))
                            Text("Sign in with \(authVM.biometricLabel)")
                                .font(.system(size: 16, weight: .semibold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(AppColors.primary)
                        .cornerRadius(12)
                        .shadow(color: AppColors.primary.opacity(0.2), radius: 10, x: 0, y: 5)
                    }
                    
                    // OR Divider
                    HStack(spacing: 12) {
                        Rectangle().frame(height: 1).foregroundColor(Color.gray.opacity(0.1))
                        Text("OR").font(.system(size: 11, weight: .medium)).foregroundColor(.gray.opacity(0.6))
                        Rectangle().frame(height: 1).foregroundColor(Color.gray.opacity(0.1))
                    }
                    .padding(.vertical, 8)
                }
                
                // ── Email Field ──
                VStack(alignment: .leading, spacing: 10) {
                    Text("EMAIL ADDRESS")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(AppColors.textPrimary)
                    
                    TextField("your.email@example.com", text: $email)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                        .padding(.horizontal, 16)
                        .frame(height: 54)
                        .background(Color.white)
                        .cornerRadius(12)
                        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
                }
                
                // ── Password Field ──
                VStack(alignment: .leading, spacing: 10) {
                    Text("PASSWORD")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(AppColors.textPrimary)
                    
                    HStack {
                        if showPassword {
                            TextField("Enter your password", text: $password)
                        } else {
                            SecureField("Enter your password", text: $password)
                        }
                        
                        Button(action: { showPassword.toggle() }) {
                            Image(systemName: showPassword ? "eye.slash" : "eye")
                                .foregroundColor(.gray)
                        }
                    }
                    .padding(.horizontal, 16)
                    .frame(height: 54)
                    .background(Color.white)
                    .cornerRadius(12)
                    .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
                    
                    HStack {
                        Spacer()
                        NavigationLink(destination: ForgotPasswordView().environmentObject(authVM)) {
                            Text("Forgot Password?")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(AppColors.primary)
                        }
                    }
                    .padding(.top, 4)
                }
                
                // ── Error Message ──
                if !authVM.errorMessage.isEmpty {
                    Text(authVM.errorMessage)
                        .font(.system(size: 13))
                        .foregroundColor(.red)
                        .padding(.horizontal, 4)
                }
                
                // ── Action Buttons ──
                VStack(spacing: 16) {
                    Button(action: {
                        Task { await authVM.signIn(email: email, password: password) }
                    }) {
                        if authVM.isLoading {
                            ProgressView().tint(.white)
                        } else {
                            Text("Sign In")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 56)
                                .background(AppColors.primary)
                                .cornerRadius(12)
                                .shadow(color: AppColors.primary.opacity(0.3), radius: 10, x: 0, y: 5)
                        }
                    }
                    .disabled(email.isEmpty || password.isEmpty)
                    .opacity(email.isEmpty || password.isEmpty ? 0.6 : 1)
                    
                    NavigationLink(destination: BasicInfoView().environmentObject(authVM)) {
                        Text("Created Account")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(AppColors.primary)
                            .cornerRadius(12)
                            .shadow(color: AppColors.primary.opacity(0.3), radius: 10, x: 0, y: 5)
                    }
                }
                .padding(.top, 12)
                
                // ── Footer ──
                Text("By continuing you agree to our Terms & Privacy Policy")
                    .font(.system(size: 12))
                    .foregroundColor(.gray.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 40)
            }
            .padding(.horizontal, 24)
        }
        .background(Color(.systemBackground).ignoresSafeArea())
        .navigationBarBackButtonHidden(false)
        .onAppear {
            authVM.checkBiometricAvailability()
            authVM.checkSavedCredentials()
            
            print("🔍 LoginView appeared - Biometric Available: \(authVM.biometricAvailable)")
            print("🔍 Has Saved Credentials: \(authVM.hasSavedCredentials)")
            print("🔍 Biometric Type: \(authVM.biometricType)")
            
            let isFaceIDEnabled = UserDefaults.standard.bool(forKey: "faceIDEnabled")
            print("🔍 Face ID Enabled in Settings: \(isFaceIDEnabled)")
            
            // Auto attempt Face ID login only once when view appears
            if !autoLoginAttempted && authVM.biometricAvailable && authVM.hasSavedCredentials && isFaceIDEnabled {
                autoLoginAttempted = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    Task {
                        await authVM.signInWithBiometrics()
                    }
                }
            }
        }
    }
}
