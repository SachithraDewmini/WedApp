//
//  EventCategoryChip.swift
//  WedPlan
//

import SwiftUI

struct EventCategoryChip: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12))
                Text(title)
                    .font(.system(size: 13, weight: .medium))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(isSelected ? color : AppColors.inputFill)
            .foregroundColor(isSelected ? .white : AppColors.textPrimary)
            .cornerRadius(20)
        }
    }
}
