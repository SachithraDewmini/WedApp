//
//  AddExpenseView.swift
//  WedPlan
//
//  Created by COBSCCOMP242P-057 on 2026-04-04.
//


import SwiftUI
import FirebaseAuth

struct AddExpenseScreen: View {
    let weddingId: String
    @ObservedObject var budgetVM: BudgetViewModel
    @ObservedObject var weddingVM: WeddingViewModel
    @Environment(\.dismiss) var dismiss
    @State private var isOtherCategoryExpanded = false
    
    @State private var selectedCategory: ExpenseModel.ExpenseCategory = .venue
    @State private var vendorName = ""
    @State private var amount = ""
    @State private var dueDate = Date()
    @State private var selectedStatus: ExpenseModel.PaymentStatus = .pending
    @State private var notes = ""
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Category Selection
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Category")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(AppColors.textSecondary)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(ExpenseModel.ExpenseCategory.allCases, id: \.self) { category in
                                    CategoryChip(
                                        category: category,
                                        isSelected: selectedCategory == category,
                                        onTap: { selectedCategory = category }
                                    )
                                }
                            }
                        }
                    }
                    
                    // Vendor / Item Name
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Vendor / Item name")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(AppColors.textSecondary)
                        
                        TextField("Enter vendor or item name", text: $vendorName)
                            .font(.system(size: 16))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 14)
                            .background(AppColors.inputFill)
                            .cornerRadius(12)
                    }
                    
                    // Amount and Due Date Row
                    HStack(spacing: 16) {
                        // Amount
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Amount")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(AppColors.textSecondary)
                            
                            HStack {
                                Text("LKR")
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundColor(AppColors.textSecondary)
                                TextField("0", text: $amount)
                                    .keyboardType(.decimalPad)
                                    .font(.system(size: 16))
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 14)
                            .background(AppColors.inputFill)
                            .cornerRadius(12)
                        }
                        .frame(maxWidth: .infinity)
                        
                        // Due Date
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Due Date")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(AppColors.textSecondary)
                            
                            DatePicker("", selection: $dueDate, displayedComponents: .date)
                                .datePickerStyle(.compact)
                                .labelsHidden()
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(AppColors.inputFill)
                                .cornerRadius(12)
                                .frame(maxWidth: .infinity)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    
                    // Payment Status
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Payment Status")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(AppColors.textSecondary)
                        
                        HStack(spacing: 16) {
                            ForEach(ExpenseModel.PaymentStatus.allCases, id: \.self) { status in
                                StatusChip(
                                    status: status,
                                    isSelected: selectedStatus == status,
                                    onTap: { selectedStatus = status }
                                )
                            }
                        }
                    }
                    
                    // Notes
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Notes")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(AppColors.textSecondary)
                        
                        TextField("Additional notes (optional)", text: $notes, axis: .vertical)
                            .lineLimit(3...6)
                            .font(.system(size: 14))
                            .padding(16)
                            .background(AppColors.inputFill)
                            .cornerRadius(12)
                    }
                    
                    // Save Button
                    Button(action: saveExpense) {
                        Text("Save Expense")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 54)
                            .background(isFormValid ? AppColors.primary : AppColors.primary.opacity(0.5))
                            .cornerRadius(16)
                    }
                    .disabled(!isFormValid)
                    .padding(.top, 8)
                }
                .padding(24)
            }
            .background(AppColors.background.ignoresSafeArea())
            .navigationTitle("Add Expense")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(AppColors.primary)
                }
            }
        }
    }
    
    private var isFormValid: Bool {
        !vendorName.isEmpty && !amount.isEmpty && Double(amount) != nil
    }
    
    private func saveExpense() {
        guard let amountValue = Double(amount.replacingOccurrences(of: ",", with: "")),
              let userId = Auth.auth().currentUser?.uid else { return }
        
        let expense = ExpenseModel(
            id: UUID().uuidString,
            userId: userId,
            weddingId: weddingId,
            category: selectedCategory,
            amount: amountValue,
            status: selectedStatus,
            date: dueDate,
            notes: notes,
            vendorName: vendorName,
            receiptURL: nil,
            createdAt: Date(),
            updatedAt: Date()
        )
        
        Task {
            await budgetVM.addExpense(expense)
            await weddingVM.updateSpentBudget(budgetVM.getTotalSpent() + amountValue)
            dismiss()
        }
    }
}

// MARK: - Category Chip
struct CategoryChip: View {
    let category: ExpenseModel.ExpenseCategory
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 8) {
                Image(systemName: category.icon)
                    .font(.system(size: 14))
                Text(category.rawValue)
                    .font(.system(size: 14, weight: .medium))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(isSelected ? AppColors.primary : AppColors.inputFill)
            .foregroundColor(isSelected ? .white : AppColors.textPrimary)
            .cornerRadius(20)
        }
    }
}

// MARK: - Status Chip
struct StatusChip: View {
    let status: ExpenseModel.PaymentStatus
    let isSelected: Bool
    let onTap: () -> Void
    
    var statusColor: Color {
        switch status {
        case .paid: return Color(hex: "#2E7D32")
        case .partial: return Color(hex: "#FF9800")
        case .pending: return Color(hex: "#C62828")
        }
    }
    
    var body: some View {
        Button(action: onTap) {
            Text(status.rawValue)
                .font(.system(size: 14, weight: .medium))
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(isSelected ? statusColor : AppColors.inputFill)
                .foregroundColor(isSelected ? .white : AppColors.textPrimary)
                .cornerRadius(20)
        }
    }
}
