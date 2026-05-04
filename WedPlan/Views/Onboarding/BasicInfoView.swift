// Views/Onboarding/BasicInfoView.swift
// ✅ Fix: WeddingStyleView is in same module — NavigationLink destination works correctly

import SwiftUI

struct BasicInfoView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @State private var navigateToStyle: Bool = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                // ── Progress ──
                ProgressDotsView(current: 1, total: 3)
                    .padding(.top, 8)

                // ── Heading ──
                VStack(alignment: .leading, spacing: 4) {
                    Text("Tell us about")
                        .font(AppFonts.heading(30))
                        .foregroundColor(AppColors.textPrimary)
                    Text("Your Wedding Snapshot")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .italic()
                        .foregroundColor(AppColors.primary)
                }

                // ── Name Row ──
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Bride's Name")
                            .font(AppFonts.caption(12))
                            .foregroundColor(AppColors.textSecondary)
                        TextField("Emma", text: $authVM.basicInfo.brideName)
                            .inputFieldStyle()
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Groom's Name")
                            .font(AppFonts.caption(12))
                            .foregroundColor(AppColors.textSecondary)
                        TextField("Oliver", text: $authVM.basicInfo.groomName)
                            .inputFieldStyle()
                    }
                }

                // ── Email ──
                LabeledField(
                    label: "Email",
                    placeholder: "your.email@gmail.com",
                    text: $authVM.basicInfo.email
                )
                .keyboardType(.emailAddress)
                .autocapitalization(.none)

                // ── Phone ──
                LabeledField(
                    label: "Phone Number",
                    placeholder: "+94 7712345678",
                    text: $authVM.basicInfo.phone
                )
                .keyboardType(.phonePad)

                // ── Wedding Date ──
                VStack(alignment: .leading, spacing: 6) {
                    Text("Wedding Date")
                        .font(AppFonts.caption(12))
                        .foregroundColor(AppColors.textSecondary)
                    DatePicker(
                        "",
                        selection: $authVM.basicInfo.weddingDate,
                        in: Date()...,
                        displayedComponents: .date
                    )
                    .datePickerStyle(.compact)
                    .padding(.horizontal, 14)
                    .frame(height: 48)
                    .background(AppColors.inputFill)
                    .cornerRadius(8)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(AppColors.inputBorder, lineWidth: 1)
                    )
                }

                // ── Budget ──
                LabeledField(
                    label: "Total Budget",
                    placeholder: "LKR 800,000",
                    text: $authVM.basicInfo.totalBudget
                )
                .keyboardType(.numberPad)

                // ── Venue ──
                LabeledField(
                    label: "Venue / Location",
                    placeholder: "The Grand Pavilion, Colombo",
                    text: $authVM.basicInfo.venueLocation
                )

                // ── Continue Button ──
                Button(action: { navigateToStyle = true }) {
                    Text("Continue →")
                        .primaryButtonStyle()
                }
                .disabled(!isFormValid)
                .opacity(isFormValid ? 1 : 0.5)
                .padding(.top, 8)
                .padding(.bottom, 32)
                .navigationDestination(isPresented: $navigateToStyle) {
                    WeddingStyleView()
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationBarTitle("", displayMode: .inline)
        .navigationBarBackButtonHidden(false)
    }

    private var isFormValid: Bool {
        !authVM.basicInfo.brideName.isEmpty &&
        !authVM.basicInfo.groomName.isEmpty &&
        !authVM.basicInfo.email.isEmpty &&
        !authVM.basicInfo.phone.isEmpty
    }
}

// ─────────────────────────────────────
// MARK: - Reusable Components
// (Defined here so they're available across the module)
// ─────────────────────────────────────

struct LabeledField: View {
    let label: String
    let placeholder: String
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(AppFonts.caption(12))
                .foregroundColor(AppColors.textSecondary)
            TextField(placeholder, text: $text)
                .inputFieldStyle()
        }
    }
}

struct ProgressDotsView: View {
    let current: Int
    let total: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(1...total, id: \.self) { i in
                RoundedRectangle(cornerRadius: 4)
                    .frame(width: i == current ? 32 : 8, height: 6)
                    .foregroundColor(i <= current ? AppColors.primary : AppColors.inputBorder)
                    .animation(.easeInOut(duration: 0.3), value: current)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Setup progress")
        .accessibilityValue("Step \(current) of \(total)")
    }
}
