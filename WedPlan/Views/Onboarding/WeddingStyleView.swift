// Views/Onboarding/WeddingStyleView.swift
// ✅ Fix: CreatePasswordView destination now resolves correctly in same module

import SwiftUI

struct WeddingStyleView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @State private var navigateToPassword: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {

            // ── Progress ──
            ProgressDotsView(current: 2, total: 3)
                .padding(.horizontal, 24)
                .padding(.top, 16)
                .padding(.bottom, 20)

            // ── Heading ──
            VStack(alignment: .leading, spacing: 4) {
                Text("Choose your")
                    .font(AppFonts.heading(30))
                    .foregroundColor(AppColors.textPrimary)
                Text("Wedding style")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .italic()
                    .foregroundColor(AppColors.primary)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 20)

            // ── Style Cards ──
            ScrollView {
                VStack(spacing: 14) {
                    ForEach(UserModel.WeddingStyle.allCases, id: \.self) { style in
                        WeddingStyleCard(
                            style: style,
                            isSelected: authVM.selectedStyle == style
                        ) {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                authVM.selectedStyle = style
                            }
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 20)
            }

            // ── Continue Button ──
            Button(action: { navigateToPassword = true }) {
                Text("Continue →")
                    .primaryButtonStyle()
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 36)
            .navigationDestination(isPresented: $navigateToPassword) {
                CreatePasswordView()
            }
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationBarTitle("", displayMode: .inline)
        .navigationBarBackButtonHidden(false)
    }
}

// MARK: - Wedding Style Card
struct WeddingStyleCard: View {
    let style: UserModel.WeddingStyle
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 16) {
                // Icon box
                Text(style.icon)
                    .font(.system(size: 28))
                    .frame(width: 56, height: 56)
                    .background(
                        isSelected
                            ? AppColors.primary.opacity(0.12)
                            : AppColors.inputFill
                    )
                    .cornerRadius(12)

                // Labels
                VStack(alignment: .leading, spacing: 3) {
                    Text(style.rawValue)
                        .font(AppFonts.subheading(16))
                        .foregroundColor(AppColors.textPrimary)
                    Text(style.subtitle)
                        .font(AppFonts.body(13))
                        .foregroundColor(AppColors.textSecondary)
                }

                Spacer()

                // Radio indicator
                ZStack {
                    Circle()
                        .strokeBorder(
                            isSelected ? AppColors.primary : AppColors.inputBorder,
                            lineWidth: 2
                        )
                        .frame(width: 24, height: 24)
                    if isSelected {
                        Circle()
                            .fill(AppColors.primary)
                            .frame(width: 14, height: 14)
                    }
                }
            }
            .padding(16)
            .background(Color.white)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(
                        isSelected ? AppColors.primary : AppColors.inputBorder,
                        lineWidth: isSelected ? 2 : 1
                    )
            )
            .shadow(
                color: isSelected ? AppColors.primary.opacity(0.12) : .clear,
                radius: 8, y: 2
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}
