//
//  View+Extensions.swift
//  WedPlan
//
//  Created by COBSCCOMP242P-057 on 2026-04-04.
//

import SwiftUI

extension View {
    
    // MARK: - Button Styles
    func primaryButtonStyle() -> some View {
        self
            .font(AppFonts.subheading(16))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(AccessibilityManager.shared.highContrastMode ? .black : AppColors.primary)
            .cornerRadius(10)
            .scaleButtonEffect()
            .onTapGesture {
                AccessibilityManager.shared.triggerHaptic(style: .medium)
            }
    }
    
    func primaryButtonStyle(disabled: Bool) -> some View {
        self
            .font(AppFonts.subheading(16))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(disabled ? (AccessibilityManager.shared.highContrastMode ? .gray : AppColors.primary.opacity(0.5)) : (AccessibilityManager.shared.highContrastMode ? .black : AppColors.primary))
            .cornerRadius(10)
            .if(!disabled) { $0.scaleButtonEffect() }
            .onTapGesture {
                if !disabled {
                    AccessibilityManager.shared.triggerHaptic(style: .medium)
                }
            }
    }

    func outlineButtonStyle() -> some View {
        self
            .font(AppFonts.subheading(16))
            .foregroundColor(AccessibilityManager.shared.highContrastMode ? .black : AppColors.primary)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(Color.white)
            .cornerRadius(10)
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(AccessibilityManager.shared.highContrastMode ? .black : AppColors.primary, lineWidth: 2))
            .scaleButtonEffect()
            .onTapGesture {
                AccessibilityManager.shared.triggerHaptic(style: .light)
            }
    }
    
    func outlineButtonStyle(disabled: Bool) -> some View {
        self
            .font(AppFonts.subheading(16))
            .foregroundColor(disabled ? AppColors.textLight : AppColors.primary)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(Color.white)
            .cornerRadius(10)
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(disabled ? AppColors.textLight : AppColors.primary, lineWidth: 1.5))
    }

    func inputFieldStyle() -> some View {
        self
            .font(AppFonts.body(15))
            .padding(.horizontal, 14)
            .frame(height: 48)
            .background(AppColors.inputFill)
            .cornerRadius(8)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppColors.inputBorder, lineWidth: 1))
    }
    
    func inputFieldStyle(error: Bool) -> some View {
        self
            .font(AppFonts.body(15))
            .padding(.horizontal, 14)
            .frame(height: 48)
            .background(AppColors.inputFill)
            .cornerRadius(8)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(error ? AppColors.error : AppColors.inputBorder, lineWidth: error ? 1.5 : 1))
    }
    
    // MARK: - Card Styles
    func cardStyle() -> some View {
        self
            .padding(16)
            .background(Color.white)
            .cornerRadius(16)
            .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
    }
    
    func cardStyle(padding: CGFloat) -> some View {
        self
            .padding(padding)
            .background(Color.white)
            .cornerRadius(16)
            .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
    }
    
    // MARK: - Loading Overlay
    func loadingOverlay(isLoading: Bool) -> some View {
        self
            .overlay {
                if isLoading {
                    ZStack {
                        Color.black.opacity(0.3)
                            .ignoresSafeArea()
                        
                        VStack(spacing: 16) {
                            ProgressView()
                                .scaleEffect(1.5)
                                .tint(.white)
                            Text("Loading...")
                                .font(.system(size: 14))
                                .foregroundColor(.white)
                        }
                        .padding(24)
                        .background(Color.black.opacity(0.75))
                        .cornerRadius(16)
                    }
                }
            }
    }
    
    // MARK: - Empty State
    func emptyState(icon: String, message: String, showAction: Bool = false, actionTitle: String = "", action: (() -> Void)? = nil) -> some View {
        self
            .overlay {
                VStack(spacing: 20) {
                    Image(systemName: icon)
                        .font(.system(size: 60))
                        .foregroundColor(AppColors.inputBorder)
                    
                    Text(message)
                        .font(AppFonts.body(14))
                        .foregroundColor(AppColors.textSecondary)
                        .multilineTextAlignment(.center)
                    
                    if showAction, let action = action {
                        Button(action: action) {
                            Text(actionTitle)
                                .font(AppFonts.subheading(14))
                                .foregroundColor(AppColors.primary)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 10)
                                .background(AppColors.primary.opacity(0.1))
                                .cornerRadius(20)
                        }
                    }
                }
                .padding(40)
            }
    }
    
    // MARK: - Navigation
    func navigationTitleWithSubtitle(title: String, subtitle: String) -> some View {
        self
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 2) {
                        Text(title)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(AppColors.textPrimary)
                        Text(subtitle)
                            .font(.system(size: 12))
                            .foregroundColor(AppColors.textSecondary)
                    }
                }
            }
    }
    
    // MARK: - Read Size (for dynamic layouts)
    func readSize(onChange: @escaping (CGSize) -> Void) -> some View {
        background(
            GeometryReader { geometry in
                Color.clear
                    .preference(key: SizePreferenceKey.self, value: geometry.size)
            }
        )
        .onPreferenceChange(SizePreferenceKey.self) { size in
            if let size = size {
                onChange(size)
            }
        }
    }
    
    // MARK: - Conditional Modifier
    @ViewBuilder
    func `if`<Content: View>(_ condition: Bool, transform: (Self) -> Content) -> some View {
        if condition {
            transform(self)
        } else {
            self
        }
    }
    
    // MARK: - Hide Keyboard
    func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
    
    // MARK: - Corner Radius with specific corners
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
    
    // MARK: - Toast Message
    func toast(message: String, isShowing: Binding<Bool>, duration: TimeInterval = 2) -> some View {
        self
            .overlay(
                ZStack {
                    if isShowing.wrappedValue {
                        VStack {
                            Spacer()
                            Text(message)
                                .font(.system(size: 14))
                                .foregroundColor(.white)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 12)
                                .background(Color.black.opacity(0.8))
                                .cornerRadius(25)
                                .padding(.bottom, 30)
                        }
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .onAppear {
                            DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
                                withAnimation {
                                    isShowing.wrappedValue = false
                                }
                            }
                        }
                    }
                }
            )
    }
    
    // MARK: - Custom Alert
    func customAlert(title: String, message: String, isPresented: Binding<Bool>, primaryButtonTitle: String, primaryButtonRole: ButtonRole? = nil, primaryAction: @escaping () -> Void, secondaryButtonTitle: String? = nil, secondaryAction: (() -> Void)? = nil) -> some View {
        self
            .alert(title, isPresented: isPresented) {
                if let secondaryTitle = secondaryButtonTitle, let secondary = secondaryAction {
                    Button(secondaryTitle, role: .cancel, action: secondary)
                    Button(primaryButtonTitle, role: primaryButtonRole, action: primaryAction)
                } else {
                    Button(primaryButtonTitle, role: primaryButtonRole, action: primaryAction)
                }
            } message: {
                Text(message)
            }
    }
    
    // MARK: - Scale Button Effect
    func scaleButtonEffect() -> some View {
        self.modifier(ScaleButtonStyle())
    }
}

// MARK: - Scale Button Style Modifier
struct ScaleButtonStyle: ViewModifier {
    @State private var isPressed = false
    
    func body(content: Content) -> some View {
        content
            .scaleEffect(isPressed ? 0.96 : 1.0)
            .opacity(isPressed ? 0.9 : 1.0)
            .animation(.easeInOut(duration: 0.15), value: isPressed)
            .onLongPressGesture(minimumDuration: .infinity, maximumDistance: .infinity, pressing: { pressing in
                self.isPressed = pressing
            }, perform: {})
    }
}

// MARK: - Preference Key for Size
struct SizePreferenceKey: PreferenceKey {
    static var defaultValue: CGSize?
    
    static func reduce(value: inout CGSize?, nextValue: () -> CGSize?) {
        value = value ?? nextValue()
    }
}

// MARK: - Rounded Corner Shape
struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners
    
    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(roundedRect: rect, byRoundingCorners: corners, cornerRadii: CGSize(width: radius, height: radius))
        return Path(path.cgPath)
    }
}

// MARK: - View Extension for Custom Alert (Simplified)
extension View {
    func customAlertSimple(title: String, message: String, isPresented: Binding<Bool>, onConfirm: @escaping () -> Void, onCancel: (() -> Void)? = nil) -> some View {
        self
            .alert(title, isPresented: isPresented) {
                Button("Cancel", role: .cancel) {
                    onCancel?()
                }
                Button("OK", role: .none) {
                    onConfirm()
                }
            } message: {
                Text(message)
            }
    }
}
