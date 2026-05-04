//
//  ExpenseDetailScreen.swift
//  WedPlan
//

import SwiftUI

struct ExpenseDetailScreen: View {
    let expense: ExpenseModel
    @ObservedObject var budgetVM: BudgetViewModel
    @ObservedObject var weddingVM: WeddingViewModel
    @Environment(\.dismiss) var dismiss
    @State private var showingDeleteAlert = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Category Header
                    VStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .fill(Color(hex: expense.category.color).opacity(0.15))
                                .frame(width: 80, height: 80)
                            
                            Image(systemName: expense.category.icon)
                                .font(.system(size: 35))
                                .foregroundColor(Color(hex: expense.category.color))
                        }
                        
                        Text(expense.category.rawValue)
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(AppColors.textPrimary)
                    }
                    .padding(.top, 20)
                    
                    // Amount Card
                    DetailCard(title: "Amount", icon: "lkr.square.fill") {
                        Text("LKR \(Int(expense.amount).formatted())")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(AppColors.textPrimary)
                    }
                    
                    // Vendor Card
                    if let vendorName = expense.vendorName, !vendorName.isEmpty {
                        DetailCard(title: "Vendor", icon: "building.2.fill") {
                            Text(vendorName)
                                .font(.system(size: 16))
                                .foregroundColor(AppColors.textPrimary)
                        }
                    }
                    
                    // Status Card
                    DetailCard(title: "Payment Status", icon: "creditcard.fill") {
                        HStack {
                            Circle()
                                .fill(statusColor)
                                .frame(width: 10, height: 10)
                            Text(expense.status.rawValue)
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(statusColor)
                        }
                    }
                    
                    // Date Card
                    DetailCard(title: "Due Date", icon: "calendar") {
                        Text(expense.date.formatted(date: .long, time: .omitted))
                            .font(.system(size: 16))
                            .foregroundColor(AppColors.textPrimary)
                    }
                    
                    // Notes Card
                    if !expense.notes.isEmpty {
                        DetailCard(title: "Notes", icon: "note.text") {
                            Text(expense.notes)
                                .font(.system(size: 14))
                                .foregroundColor(AppColors.textSecondary)
                        }
                    }
                    
                    // Delete Button
                    Button(action: { showingDeleteAlert = true }) {
                        HStack {
                            Image(systemName: "trash.fill")
                            Text("Delete Expense")
                        }
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(AppColors.error)
                        .cornerRadius(16)
                    }
                    .padding(.top, 8)
                }
                .padding(24)
            }
            .background(AppColors.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(AppColors.primary)
                }
            }
            .alert("Delete Expense", isPresented: $showingDeleteAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Delete", role: .destructive) {
                    Task {
                        let expenseAmount = expense.amount
                        await budgetVM.deleteExpense(expenseId: expense.id, weddingId: expense.weddingId)
                        await weddingVM.updateSpentBudget(budgetVM.getTotalSpent() - expenseAmount)
                        dismiss()
                    }
                }
            } message: {
                Text("Are you sure you want to delete this expense? This action cannot be undone.")
            }
        }
    }
    
    private var statusColor: Color {
        switch expense.status {
        case .paid: return Color(hex: "#2E7D32")
        case .partial: return Color(hex: "#FF9800")
        case .pending: return Color(hex: "#C62828")
        }
    }
}

// MARK: - Detail Card
struct DetailCard<Content: View>: View {
    let title: String
    let icon: String
    let content: Content
    
    init(title: String, icon: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundColor(AppColors.primary)
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(AppColors.textSecondary)
            }
            
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.04), radius: 8, y: 2)
    }
}
