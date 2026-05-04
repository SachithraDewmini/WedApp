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

                    // Logo / Splash Image
                    Group {
                        if let _ = UIImage(named: "Splash_image") {
                            ZStack {
                                // Creative Blur/Glow behind the heart
                                Heart()
                                    .fill(Color.white.opacity(0.2))
                                    .frame(width: 190, height: 190)
                                    .blur(radius: 15)
                                
                                Image("Splash_image")
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 160, height: 160)
                                    .clipShape(Heart())
                                    .overlay(
                                        // Glossy Highlights
                                        ZStack {
                                            Ellipse()
                                                .fill(Color.white.opacity(0.4))
                                                .frame(width: 60, height: 30)
                                                .blur(radius: 5)
                                                .offset(x: -35, y: -45)
                                            
                                            Ellipse()
                                                .fill(Color.white.opacity(0.2))
                                                .frame(width: 40, height: 20)
                                                .blur(radius: 4)
                                                .offset(x: 40, y: -35)
                                        }
                                    )
                                    .overlay(
                                        Heart()
                                            .stroke(Color.white.opacity(0.4), lineWidth: 2)
                                    )
                                    .shadow(color: Color.black.opacity(0.3), radius: 15, x: 0, y: 10)
                            }
                        } else {
                            ZStack {
                                Circle()
                                    .fill(Color.white.opacity(0.15))
                                    .frame(width: 130, height: 130)
                                Image(systemName: "heart.circle.fill")
                                    .resizable()
                                    .frame(width: 90, height: 90)
                                    .foregroundColor(.white)
                            }
                        }
                    }
                    .scaleEffect(showButtons ? 1 : 0.7)
                    .animation(.spring(response: 0.6, dampingFraction: 0.7), value: showButtons)

                    // Title & Tagline
                    VStack(spacing: 8) {
                        Text("WedPlan")
                            .font(.system(size: 42, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        
                        Text("Your intelligent wedding companion")
                            .font(.italic(.system(size: 20))())
                            .foregroundColor(.white.opacity(0.95))
                            .multilineTextAlignment(.center)
                    }

                    // Separator
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.white)
                        .frame(width: 80, height: 4)
                        .padding(.vertical, 8)

                    Text("Plan every detail - budget, guests, vendors & more in one place")
                        .font(AppFonts.body(15))
                        .foregroundColor(.white.opacity(0.9))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)

                    Spacer()

                    // Buttons
                    if showButtons {
                        VStack(spacing: 14) {
                            // Start Planning → goes to Onboarding Step 1
                            NavigationLink(destination: BasicInfoView()) {
                                Text("Start Planning")
                                    .font(AppFonts.subheading(16))
                                    .foregroundColor(Color(hex: "#FF4081")) // Matches the top gradient color
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 52)
                                    .background(Color.white)
                                    .cornerRadius(12)
                                    .shadow(color: Color.black.opacity(0.15), radius: 10, x: 0, y: 5)
                            }

                            // Sign In → goes to Login
                            NavigationLink(destination: LoginView()) {
                                Text("Sign In")
                                    .font(AppFonts.subheading(16))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 52)
                                    .background(Color.clear)
                                    .cornerRadius(12)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(Color.white, lineWidth: 2)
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
            withAnimation(.easeOut(duration: 0.4).delay(0.5)) {
                showButtons = true
            }
        }
    }
}

// MARK: - Classic Heart Shape
struct Heart: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        
        // Bottom tip
        path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        
        // Left side curve
        path.addCurve(to: CGPoint(x: 0, y: rect.height * 0.3),
                      control1: CGPoint(x: rect.width * 0.35, y: rect.height * 0.9),
                      control2: CGPoint(x: 0, y: rect.height * 0.6))
        
        // Left top loop
        path.addArc(center: CGPoint(x: rect.width * 0.25, y: rect.height * 0.3),
                    radius: rect.width * 0.25,
                    startAngle: .degrees(180),
                    endAngle: .degrees(0),
                    clockwise: false)
        
        // Right top loop
        path.addArc(center: CGPoint(x: rect.width * 0.75, y: rect.height * 0.3),
                    radius: rect.width * 0.25,
                    startAngle: .degrees(180),
                    endAngle: .degrees(0),
                    clockwise: false)
        
        // Right side curve back to tip
        path.addCurve(to: CGPoint(x: rect.midX, y: rect.maxY),
                      control1: CGPoint(x: rect.width, y: rect.height * 0.6),
                      control2: CGPoint(x: rect.width * 0.65, y: rect.height * 0.9))
        
        return path
    }
}
