// Views/Auth/SplashView.swift
// ✅ Fix: Uses NavigationStack at root so all child views are in scope

import SwiftUI

struct SplashView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @State private var showButtons = false

    var body: some View {
        // ✅ NavigationStack wraps everything so BasicInfoView & LoginView are reachable
        NavigationStack {
            ZStack {
                AppColors.splashGradient.ignoresSafeArea()

                VStack(spacing: 24) {
                    Spacer()

                    // Logo
                    ZStack {
                        Circle()
                            .fill(Color.white.opacity(0.15))
                            .frame(width: 130, height: 130)
                        Image(systemName: "heart.circle.fill")
                            .resizable()
                            .frame(width: 90, height: 90)
                            .foregroundColor(.white)
                    }
                    .scaleEffect(showButtons ? 1 : 0.7)
                    .animation(.spring(response: 0.6, dampingFraction: 0.7), value: showButtons)

                    // Title
                    VStack(spacing: 8) {
                        Text("WedPlan")
                            .font(.system(size: 38, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text("Your Intelligent Wedding Companion")
                            .font(AppFonts.subheading(16))
                            .foregroundColor(.white.opacity(0.85))
                            .multilineTextAlignment(.center)
                    }

                    Text("Plan every detail - budget, guests,\nvendors & more in one place")
                        .font(AppFonts.body(14))
                        .foregroundColor(.white.opacity(0.7))
                        .multilineTextAlignment(.center)

                    Spacer()

                    // Buttons
                    if showButtons {
                        VStack(spacing: 14) {
                            // Start Planning → goes to Onboarding Step 1
                            NavigationLink(destination: BasicInfoView()) {
                                Text("Start Planning")
                                    .font(AppFonts.subheading(16))
                                    .foregroundColor(AppColors.primary)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 52)
                                    .background(Color.white)
                                    .cornerRadius(12)
                            }

                            // Sign In → goes to Login
                            NavigationLink(destination: LoginView()) {
                                Text("Sign In")
                                    .font(AppFonts.subheading(16))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 52)
                                    .background(Color.white.opacity(0.15))
                                    .cornerRadius(12)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(Color.white, lineWidth: 1.5)
                                    )
                            }
                        }
                        .padding(.horizontal, 32)
                        .padding(.bottom, 52)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
            }
            .navigationBarHidden(true)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.6).delay(0.8)) {
                showButtons = true
            }
        }
    }
}
