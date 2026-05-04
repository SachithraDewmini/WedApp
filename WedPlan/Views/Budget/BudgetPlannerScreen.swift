//
//  BudgetPlannerScreen.swift
//  WedPlan
//

import SwiftUI

// MARK: - Helper Extension for Number Formatting
extension Double {
    func formatK() -> String {
        if self >= 1_000_000 {
            return String(format: "%.1fM", self / 1_000_000)
        } else if self >= 1_000 {
            return String(format: "%.0fk", self / 1_000)
        } else {
            return String(format: "%.0f", self)
        }
    }
}

func formatK(_ value: Double) -> String {
    return value.formatK()
}

struct BudgetPlannerScreen: View {
    @ObservedObject var budgetVM: BudgetViewModel
    let wedding: WeddingModel?
    let onAddExpense: () -> Void
    let onSelectExpense: (ExpenseModel) -> Void
    
    @State private var showingEditBudget = false
    @State private var newBudgetText = ""
    @EnvironmentObject var weddingVM: WeddingViewModel

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 20) {
                if let wedding = wedding {
                    
                    let totalSpent = budgetVM.getTotalSpent()
                    let usedPercentage = wedding.totalBudget > 0 ? (totalSpent / wedding.totalBudget) * 100 : 0
                    
                    // 1 ── Budget Summary Card (Total Budget + Remaining on Left, Donut on Right)
                    BudgetSummaryCard(
                        totalBudget: wedding.totalBudget,
                        totalSpent: totalSpent,
                        usedPercentage: usedPercentage,
                        onEdit: {
                            newBudgetText = "\(Int(wedding.totalBudget))"
                            showingEditBudget = true
                        }
                    )

                    // 2 ── Category breakdown ring chart
                    if !budgetVM.expenses.isEmpty && totalSpent > 0 {
                        ExpenseCategoriesDonutChart(
                            categoryTotals: budgetVM.getCategoryTotals(),
                            totalSpent: totalSpent
                        )
                    }

                    // 3 ── Expense list
                    ExpensesListCard(
                        expenses: budgetVM.expenses,
                        onSelectExpense: onSelectExpense
                    )

                } else {
                    EmptyBudgetView()
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .alert("Update Budget", isPresented: $showingEditBudget) {
            TextField("Enter amount", text: $newBudgetText)
                .keyboardType(.numberPad)
            Button("Cancel", role: .cancel) { }
            Button("Save") {
                if let newAmount = Double(newBudgetText.filter { "0123456789".contains($0) }) {
                    Task { await weddingVM.updateTotalBudget(newAmount) }
                }
            }
        } message: {
            Text("Enter your new total wedding budget target")
        }
        .background(AppColors.background.ignoresSafeArea())
        .refreshable {
            if let w = wedding {
                await budgetVM.loadExpenses(weddingId: w.id)
            }
        }
        .onAppear {
            if let wedding = wedding {
                let totalSpent = budgetVM.getTotalSpent()
                print("📊 BudgetPlanner - Total Budget: \(wedding.totalBudget), Total Spent: \(totalSpent), Used%: \(wedding.totalBudget > 0 ? (totalSpent / wedding.totalBudget) * 100 : 0)")
            }
        }
    }
}

// MARK: - Budget Summary Card (Left: Budget Info, Right: Donut Chart)
struct BudgetSummaryCard: View {
    let totalBudget: Double
    let totalSpent: Double
    let usedPercentage: Double
    let onEdit: () -> Void

    private var remaining: Double { max(0, totalBudget - totalSpent) }

    var body: some View {
        HStack(spacing: 20) {
            // Left Side - Budget Info
            VStack(alignment: .leading, spacing: 12) {
                Text("Total budget")
                    .font(.system(size: 14))
                    .foregroundColor(AppColors.textSecondary)
                
                HStack {
                    Text("LKR \(formatK(totalBudget))")
                        .font(.system(size: 34, weight: .bold, design: .serif))
                        .foregroundColor(AppColors.textPrimary)
                    
                    Button(action: onEdit) {
                        Image(systemName: "pencil.circle.fill")
                            .foregroundColor(AppColors.primary)
                            .font(.system(size: 20))
                    }
                    .accessibilityLabel("Edit total budget")
                    .accessibilityHint("Tap to change your wedding budget target")
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("LKR \(formatK(remaining)) remaining")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(totalSpent > 0 ? AppColors.success : AppColors.textSecondary)
                    
                    if totalSpent > 0 {
                        Text("Used: LKR \(formatK(totalSpent))")
                            .font(.system(size: 13))
                            .foregroundColor(AppColors.textLight)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Wedding Budget Summary")
            .accessibilityValue("Total budget: \(Int(totalBudget)) LKR. Remaining: \(Int(remaining)) LKR. You have used \(Int(usedPercentage)) percent of your budget.")
            
            // Right Side - Donut Chart
            VStack(spacing: 8) {
                ZStack {
                    // Background (remaining)
                    Circle()
                        .stroke(Color(hex: "#E0E0E0"), lineWidth: 16)
                        .frame(width: 110, height: 110)

                    // Used portion
                    Circle()
                        .trim(from: 0, to: usedPercentage / 100)
                        .stroke(AppColors.primary, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                        .frame(width: 110, height: 110)
                        .rotationEffect(.degrees(-90))
                        .animation(.easeOut(duration: 0.4), value: usedPercentage)

                    VStack(spacing: 2) {
                        Text("\(Int(usedPercentage))%")
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundColor(AppColors.textPrimary)
                        Text("Used")
                            .font(.system(size: 10))
                            .foregroundColor(AppColors.textSecondary)
                    }
                }
                
                // Legend
                HStack(spacing: 16) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(AppColors.primary)
                            .frame(width: 8, height: 8)
                        Text("Used")
                            .font(.system(size: 11))
                            .foregroundColor(AppColors.textSecondary)
                    }
                    
                    HStack(spacing: 6) {
                        Circle()
                            .fill(Color(hex: "#E0E0E0"))
                            .frame(width: 8, height: 8)
                        Text("Remaining")
                            .font(.system(size: 11))
                            .foregroundColor(AppColors.textSecondary)
                    }
                }
            }
        }
        .padding(24)
        .background(Color.white)
        .cornerRadius(24)
        .shadow(color: Color.black.opacity(0.06), radius: 15, x: 0, y: 10)
        .speakable("Budget Summary. Total budget: \(Int(totalBudget)). Remaining: \(Int(remaining)). Spent: \(Int(totalSpent)). Used: \(Int(usedPercentage)) percent.")
    }
}

// MARK: - Expense Categories Donut Chart
struct ExpenseCategoriesDonutChart: View {
    let categoryTotals: [ExpenseModel.ExpenseCategory: Double]
    let totalSpent: Double

    private var slices: [CategorySlice] {
        guard totalSpent > 0 else { return [] }
        return categoryTotals
            .filter { $0.value > 0 }
            .map { cat, amt in
                CategorySlice(
                    category: cat,
                    amount: amt,
                    percentage: (amt / totalSpent) * 100,
                    color: Color(hex: cat.color)
                )
            }
            .sorted { $0.percentage > $1.percentage }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Expenses by Category")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(AppColors.textPrimary)

            if slices.isEmpty {
                Text("No category data yet")
                    .font(.system(size: 13))
                    .foregroundColor(AppColors.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 20)
            } else {
                HStack(spacing: 24) {
                    // Left Side - Donut Chart
                    ZStack {
                        Circle()
                            .stroke(Color(hex: "#F0F0F0"), lineWidth: 20)
                            .frame(width: 130, height: 130)

                        ForEach(Array(slices.enumerated()), id: \.element.id) { index, slice in
                            let start = cumulativeFraction(upTo: index)
                            let end = cumulativeFraction(upTo: index + 1)

                            Circle()
                                .trim(from: start, to: end)
                                .stroke(slice.color, style: StrokeStyle(lineWidth: 20, lineCap: .butt))
                                .frame(width: 130, height: 130)
                                .rotationEffect(.degrees(-90))
                        }

                        VStack(spacing: 2) {
                            Text("LKR")
                                .font(.system(size: 10))
                                .foregroundColor(AppColors.textLight)
                            Text(formatK(totalSpent))
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundColor(AppColors.textPrimary)
                            Text("spent")
                                .font(.system(size: 10))
                                .foregroundColor(AppColors.textLight)
                        }
                    }

                    // Right Side - Legend
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(slices.prefix(4)) { slice in
                            HStack(spacing: 10) {
                                Circle()
                                    .fill(slice.color)
                                    .frame(width: 10, height: 10)
                                Text(slice.category.rawValue)
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(AppColors.textPrimary)
                                Spacer()
                                Text("\(Int(slice.percentage))%")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(slice.color)
                            }
                        }
                        if slices.count > 4 {
                            Text("+\(slices.count - 4) more categories")
                                .font(.system(size: 11))
                                .foregroundColor(AppColors.textLight)
                                .padding(.top, 4)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .padding(24)
        .background(Color.white)
        .cornerRadius(24)
        .shadow(color: Color.black.opacity(0.06), radius: 15, x: 0, y: 10)
    }
    
    private func cumulativeFraction(upTo index: Int) -> CGFloat {
        let total = slices.reduce(0) { $0 + $1.percentage }
        guard total > 0 else { return 0 }
        let sum = slices.prefix(index).reduce(0) { $0 + $1.percentage }
        return CGFloat(sum / total)
    }
}

// MARK: - Category Slice
struct CategorySlice: Identifiable {
    var id: String { category.rawValue }
    let category: ExpenseModel.ExpenseCategory
    let amount: Double
    let percentage: Double
    let color: Color
}

// MARK: - Expenses List Card
struct ExpensesListCard: View {
    let expenses: [ExpenseModel]
    let onSelectExpense: (ExpenseModel) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("EXPENSES")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(AppColors.primary)

            if expenses.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "tray.fill")
                        .font(.system(size: 40))
                        .foregroundColor(AppColors.inputBorder)
                    Text("No expenses added yet")
                        .font(.system(size: 14))
                        .foregroundColor(AppColors.textSecondary)
                    Text("Tap + to add your first expense")
                        .font(.system(size: 12))
                        .foregroundColor(AppColors.textLight)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                VStack(spacing: 0) {
                    ForEach(expenses) { expense in
                        ExpenseRow(expense: expense)
                            .onTapGesture { onSelectExpense(expense) }
                        Divider()
                            .padding(.leading, 30)
                    }
                }
            }
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.05), radius: 10, y: 2)
    }
}

// MARK: - Expense Row
struct ExpenseRow: View {
    let expense: ExpenseModel

    private var statusColor: Color { Color(hex: expense.status.color) }

    var body: some View {
        HStack(spacing: 14) {
            Circle()
                .fill(Color(hex: expense.category.color))
                .frame(width: 10, height: 10)

            VStack(alignment: .leading, spacing: 2) {
                Text(expense.category.rawValue)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(AppColors.textPrimary)
                if let vendor = expense.vendorName, !vendor.isEmpty {
                    Text(vendor)
                        .font(.system(size: 11))
                        .foregroundColor(AppColors.textSecondary)
                }
            }

            Spacer()

            Text("LKR \(formatK(expense.amount))")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(AppColors.textPrimary)

            Text(expense.status.rawValue)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(statusColor)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(statusColor.opacity(0.12))
                .cornerRadius(20)
        }
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(expense.category.rawValue) expense")
        .accessibilityValue("\(Int(expense.amount)) LKR. Status: \(expense.status.rawValue).")
        .accessibilityHint(expense.vendorName != nil ? "Booked with \(expense.vendorName!)" : "No vendor specified")
        .speakable("\(expense.category.rawValue) expense. \(Int(expense.amount)) LKR. Status: \(expense.status.rawValue).")
        .speakable("\(expense.category.rawValue). \(expense.vendorName ?? ""). Amount: \(Int(expense.amount)). Status: \(expense.status.rawValue).")
    }
}

// MARK: - Empty Budget View
struct EmptyBudgetView: View {
    var body: some View {
        VStack(spacing: 24) {
            Spacer(minLength: 80)
            Image(systemName: "creditcard.circle.fill")
                .font(.system(size: 70))
                .foregroundColor(AppColors.primary.opacity(0.4))
            Text("No Budget Data")
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(AppColors.textPrimary)
            Text("Add your first expense to start\ntracking your wedding budget")
                .font(.system(size: 14))
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)
            Spacer(minLength: 80)
        }
        .padding(40)
    }
}
