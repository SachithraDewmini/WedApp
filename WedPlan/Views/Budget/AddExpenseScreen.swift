//
//  AddExpenseScreen.swift
//  WedPlan
//

import SwiftUI
import FirebaseAuth

struct AddExpenseScreen: View {
    let weddingId: String
    @ObservedObject var budgetVM: BudgetViewModel
    @ObservedObject var weddingVM: WeddingViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var selectedCategory: ExpenseModel.ExpenseCategory = .venue
    @State private var vendorName = ""
    @State private var amount = ""
    @State private var dueDate = Date()
    @State private var selectedStatus: ExpenseModel.PaymentStatus = .pending
    @State private var notes = ""
    
    // All available categories
    private let allCategories = ExpenseModel.ExpenseCategory.allCases
    
    var body: some View {
        NavigationView {
            Form {
                // MARK: - Category Selection Section
                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(allCategories, id: \.self) { category in
                                CategoryChip(
                                    category: category,
                                    isSelected: selectedCategory == category,
                                    onTap: { selectedCategory = category }
                                )
                            }
                        }
                        .padding(.horizontal, 4)
                        .padding(.vertical, 8)
                    }
                } header: {
                    Text("Category")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(AppColors.textSecondary)
                }
                
                // MARK: - Vendor / Item Name
                Section {
                    TextField("e.g., The Grand Pavilion", text: $vendorName)
                        .font(.system(size: 16))
                } header: {
                    Text("Vendor / Item Name")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(AppColors.textSecondary)
                }
                
                // MARK: - Amount & Due Date Row (Left: Amount, Right: Due Date)
                Section {
                    HStack(spacing: 16) {
                        // Amount Field - Left Side
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Amount")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(AppColors.textSecondary)
                            
                            HStack {
                                Text("LKR")
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundColor(AppColors.textSecondary)
                                TextField("0", text: $amount)
                                    .keyboardType(.decimalPad)
                                    .font(.system(size: 16))
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(AppColors.inputFill)
                            .cornerRadius(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(AppColors.inputBorder, lineWidth: 1)
                            )
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        
                        // Due Date Field - Right Side
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Due Date")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(AppColors.textSecondary)
                            
                            DatePicker("", selection: $dueDate, displayedComponents: .date)
                                .datePickerStyle(.compact)
                                .labelsHidden()
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(AppColors.inputFill)
                                .cornerRadius(8)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(AppColors.inputBorder, lineWidth: 1)
                                )
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                } header: {
                    Text("Amount & Due Date")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(AppColors.textSecondary)
                }
                
                // MARK: - Payment Status Section
                Section {
                    HStack(spacing: 12) {
                        ForEach(ExpenseModel.PaymentStatus.allCases, id: \.self) { status in
                            PaymentStatusChip(
                                status: status,
                                isSelected: selectedStatus == status,
                                onTap: { selectedStatus = status }
                            )
                        }
                    }
                    .padding(.vertical, 8)
                } header: {
                    Text("Payment Status")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(AppColors.textSecondary)
                }
                
                // MARK: - Notes
                Section {
                    TextField("Optional notes", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                        .font(.system(size: 14))
                } header: {
                    Text("Notes")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(AppColors.textSecondary)
                }
                
                // MARK: - Save Button Section
                Section {
                    Button(action: saveExpense) {
                        HStack {
                            Spacer()
                            if budgetVM.isLoading {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Text("Save Expense")
                                    .font(.system(size: 16, weight: .semibold))
                            }
                            Spacer()
                        }
                        .foregroundColor(.white)
                        .padding(.vertical, 14)
                        .background(isFormValid ? AppColors.primary : AppColors.primary.opacity(0.5))
                        .cornerRadius(10)
                    }
                    .disabled(!isFormValid || budgetVM.isLoading)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppColors.background)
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
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(isSelected ? .white : Color(hex: category.color))
                
                Text(category.rawValue)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(isSelected ? .white : AppColors.textPrimary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                Capsule()
                    .fill(isSelected ? Color(hex: category.color) : AppColors.inputFill)
            )
            .overlay(
                Capsule()
                    .stroke(isSelected ? Color.clear : AppColors.inputBorder, lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Payment Status Chip
struct PaymentStatusChip: View {
    let status: ExpenseModel.PaymentStatus
    let isSelected: Bool
    let onTap: () -> Void
    
    var statusColor: Color {
        switch status {
        case .paid:
            return Color(hex: "#2E7D32")  // Green
        case .partial:
            return Color(hex: "#FF9800")  // Orange
        case .pending:
            return Color(hex: "#C62828")  // Red
        }
    }
    
    var statusLightColor: Color {
        switch status {
        case .paid:
            return Color(hex: "#2E7D32").opacity(0.12)
        case .partial:
            return Color(hex: "#FF9800").opacity(0.12)
        case .pending:
            return Color(hex: "#C62828").opacity(0.12)
        }
    }
    
    var statusIcon: String {
        switch status {
        case .paid:
            return "checkmark.circle.fill"
        case .partial:
            return "clock.fill"
        case .pending:
            return "hourglass"
        }
    }
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 8) {
                Image(systemName: statusIcon)
                    .font(.system(size: 14))
                    .foregroundColor(isSelected ? .white : statusColor)
                
                Text(status.rawValue)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(isSelected ? .white : statusColor)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? statusColor : statusLightColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(isSelected ? Color.clear : statusColor.opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}
