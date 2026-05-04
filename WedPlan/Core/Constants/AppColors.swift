//
//  AppColors.swift
//  WedPlan
//
//  Created by COBSCCOMP242P-057 on 2026-04-04.
//

import SwiftUI

struct AppColors {
    // Primary (Migrated to Pink/Maroon theme)
    static let primary       = Color(hex: "#C2185B")   // Deep pink/maroon
    static let primaryLight  = Color(hex: "#FF4081")   // Vibrant pink
    static let primaryDark   = Color(hex: "#880E4F")   // Very dark pink/berry

    // Background
    static let background    = Color(hex: "#FAFAFA")
    static let cardBackground = Color.white

    // Text
    static let textPrimary   = Color(hex: "#1A1A1A")
    static let textSecondary = Color(hex: "#6B6B6B")
    static let textLight     = Color(hex: "#999999")

    // Utility
    static let inputBorder   = Color(hex: "#E0E0E0")
    static let inputFill     = Color(hex: "#F8F8F8")
    static let success       = Color(hex: "#2E7D32")
    static let error         = Color(hex: "#C62828")

    // Gradients
    static let splashGradient = LinearGradient(
        colors: [Color(hex: "#FF4081"), Color(hex: "#880E4F")], // Pink mix as requested
        startPoint: .top,
        endPoint: .bottom
    )
}

// Hex color support
extension Color {
    init(hex: String) {
        let scanner = Scanner(string: hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted))
        var rgbValue: UInt64 = 0
        scanner.scanHexInt64(&rgbValue)
        let r = Double((rgbValue & 0xFF0000) >> 16) / 255
        let g = Double((rgbValue & 0x00FF00) >> 8) / 255
        let b = Double(rgbValue & 0x0000FF) / 255
        self.init(red: r, green: g, blue: b)
    }
}
