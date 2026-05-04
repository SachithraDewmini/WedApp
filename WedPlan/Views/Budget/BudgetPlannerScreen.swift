//
//  BudgetPlannerView.swift
//  WedPlan
//
//  Created by COBSCCOMP242P-057 on 2026-04-04.
//



import SwiftUI

struct BudgetPlannerScreen: View {
    @ObservedObject var budgetVM: BudgetViewModel
    let wedding: WeddingModel?
    let onAddExpense: () -> Void
    let onSelectExpense: (ExpenseModel) -> Void
    
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 24) {
                if let wedding = wedding {
                    // Total Budget Card
                    TotalBudgetCard(
                        totalBudget: wedding.totalBudget,
                        totalSpent: budgetVM.getTotalSpent()
                    )
                    
                    // Budget Overview Card with Donut Chart (Used vs Remaining)
                    BudgetOverviewCard(
                        totalBudget: wedding.totalBudget,
                        totalSpent: budgetVM.getTotalSpent()
                    )
                    
                    // Expense Categories Donut Chart (Shows breakdown by category)
                    // Only show if there are expenses
                    if budgetVM.getTotalSpent() > 0 {
                        ExpenseCategoriesDonutChart(
                            categoryTotals: budgetVM.getCategoryTotals(),
                            totalSpent: budgetVM.getTotalSpent()
                        )
                    }
                    
                    // Expenses List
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
        .background(AppColors.background.ignoresSafeArea())
        .refreshable {
            if let wedding = wedding {
                await budgetVM.loadExpenses(weddingId: wedding.id)
            }
        }
    }
}

// MARK: - Total Budget Card
struct TotalBudgetCard: View {
    let totalBudget: Double
    let totalSpent: Double
    
    var remainingBudget: Double { totalBudget - totalSpent }
    var usedPercentage: Double { totalBudget > 0 ? (totalSpent / totalBudget) * 100 : 0 }
    
    var body: some View {
        VStack(spacing: 16) {
            Text("Total budget")
                .font(.system(size: 14))
                .foregroundColor(AppColors.textSecondary)
            
            Text("LKR \(Int(totalBudget).formatted())")
                .font(.system(size: 42, weight: .bold, design: .rounded))
                .foregroundColor(AppColors.textPrimary)
            
            Text("LKR \(Int(remainingBudget).formatted()) remaining")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(AppColors.success)
            
            // Progress Bar
            VStack(spacing: 8) {
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(AppColors.inputBorder)
                            .frame(height: 12)
                        
                        RoundedRectangle(cornerRadius: 10)
                            .fill(AppColors.primary)
                            .frame(width: geometry.size.width * (usedPercentage / 100), height: 12)
                    }
                }
                .frame(height: 12)
                
                HStack {
                    Text("\(Int(usedPercentage))%")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(AppColors.primary)
                    Spacer()
                    Text("Used")
                        .font(.system(size: 12))
                        .foregroundColor(AppColors.textSecondary)
                }
            }
        }
        .padding(24)
        .background(Color.white)
        .cornerRadius(24)
        .shadow(color: Color.black.opacity(0.04), radius: 10, y: 2)
    }
}

// MARK: - Budget Overview Card (Used vs Remaining Donut Chart)
struct BudgetOverviewCard: View {
    let totalBudget: Double
    let totalSpent: Double
    
    var remainingBudget: Double { max(0, totalBudget - totalSpent) }
    var usedPercentage: Double { totalBudget > 0 ? (totalSpent / totalBudget) * 100 : 0 }
    
    var body: some View {
        HStack(spacing: 24) {
            // Donut Chart
            ZStack {
                // Background circle (remaining)
                Circle()
                    .stroke(AppColors.inputBorder, lineWidth: 20)
                    .frame(width: 140, height: 140)
                
                // Used portion (only show if totalSpent > 0)
                if totalSpent > 0 {
                    Circle()
                        .trim(from: 0, to: usedPercentage / 100)
                        .stroke(AppColors.primary, style: StrokeStyle(lineWidth: 20, lineCap: .round))
                        .frame(width: 140, height: 140)
                        .rotationEffect(.degrees(-90))
                        .animation(.easeOut(duration: 0.5), value: usedPercentage)
                }
                
                // Center text
                VStack(spacing: 4) {
                    if totalSpent > 0 {
                        Text("\(Int(usedPercentage))%")
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundColor(AppColors.textPrimary)
                    } else {
                        Text("0%")
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundColor(AppColors.textSecondary)
                    }
                    Text("Used")
                        .font(.system(size: 12))
                        .foregroundColor(totalSpent > 0 ? AppColors.textSecondary : AppColors.textLight)
                }
            }
            
            // Legend
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    Circle()
                        .fill(AppColors.primary)
                        .frame(width: 12, height: 12)
                    Text("Used")
                        .font(.system(size: 14))
                        .foregroundColor(AppColors.textPrimary)
                    Spacer()
                    Text("LKR \(Int(totalSpent).formatted())")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(totalSpent > 0 ? AppColors.textPrimary : AppColors.textLight)
                }
                
                HStack(spacing: 12) {
                    Circle()
                        .fill(AppColors.inputBorder)
                        .frame(width: 12, height: 12)
                    Text("Remaining")
                        .font(.system(size: 14))
                        .foregroundColor(AppColors.textPrimary)
                    Spacer()
                    Text("LKR \(Int(remainingBudget).formatted())")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(AppColors.success)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(24)
        .shadow(color: Color.black.opacity(0.04), radius: 10, y: 2)
    }
}

// MARK: - Expense Categories Donut Chart
struct ExpenseCategoriesDonutChart: View {
    let categoryTotals: [ExpenseModel.ExpenseCategory: Double]
    let totalSpent: Double
    
    var chartData: [(category: ExpenseModel.ExpenseCategory, amount: Double, percentage: Double, color: Color)] {
        print("🎨 Building expense chart - Total spent: \(totalSpent)")
        print("🎨 Number of categories with expenses: \(categoryTotals.count)")
        
        let data = categoryTotals.map { category, amount in
            let percentage = totalSpent > 0 ? (amount / totalSpent) * 100 : 0
            print("🎨   \(category.rawValue): LKR \(amount) (\(Int(percentage))%)")
            return (category: category, amount: amount, percentage: percentage, color: Color(hex: category.color))
        }.sorted { $0.percentage > $1.percentage }
        
        return data
    }
    
    var body: some View {
        VStack(spacing: 16) {
            Text("Expenses by Category")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(AppColors.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            if chartData.isEmpty {
                // No expenses message
                VStack(spacing: 12) {
                    Image(systemName: "chart.pie.fill")
                        .font(.system(size: 40))
                        .foregroundColor(AppColors.inputBorder)
                    Text("No expense data available")
                        .font(.system(size: 14))
                        .foregroundColor(AppColors.textSecondary)
                    Text("Add expenses to see category breakdown")
                        .font(.system(size: 12))
                        .foregroundColor(AppColors.textLight)
                }
                .frame(maxWidth: .infinity)
                .padding(40)
                .background(Color.white)
                .cornerRadius(20)
            } else {
                HStack(spacing: 24) {
                    // Donut Chart
                    ZStack {
                        // Background
                        Circle()
                            .stroke(AppColors.inputBorder, lineWidth: 20)
                            .frame(width: 140, height: 140)
                        
                        // Slices - Only show if there are categories with expenses
                        if !chartData.isEmpty {
                            ForEach(Array(chartData.enumerated()), id: \.offset) { index, data in
                                if data.percentage > 0 {
                                    DonutSliceShape(
                                        startAngle: startAngleForIndex(index),
                                        endAngle: endAngleForIndex(index),
                                        color: data.color
                                    )
                                    .frame(width: 140, height: 140)
                                }
                            }
                        }
                        
                        // Center total spent
                        VStack(spacing: 4) {
                            Text("LKR \(Int(totalSpent).formatted())")
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                                .foregroundColor(AppColors.textPrimary)
                            Text("Total Spent")
                                .font(.system(size: 10))
                                .foregroundColor(AppColors.textSecondary)
                        }
                    }
                    
                    // Legend
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(chartData.prefix(5), id: \.category) { data in
                            HStack(spacing: 10) {
                                Circle()
                                    .fill(data.color)
                                    .frame(width: 10, height: 10)
                                Text(data.category.rawValue)
                                    .font(.system(size: 12))
                                    .foregroundColor(AppColors.textSecondary)
                                    .lineLimit(1)
                                Spacer()
                                Text("\(Int(data.percentage))%")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(data.color)
                            }
                        }
                        
                        if chartData.count > 5 {
                            Text("+\(chartData.count - 5) more categories")
                                .font(.system(size: 11))
                                .foregroundColor(AppColors.textLight)
                                .padding(.top, 4)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(24)
        .shadow(color: Color.black.opacity(0.04), radius: 10, y: 2)
    }
    
    private func startAngleForIndex(_ index: Int) -> Angle {
        let totalPercentage = chartData.prefix(index).reduce(0) { $0 + $1.percentage }
        return Angle(degrees: (totalPercentage / 100) * 360 - 90)
    }
    
    private func endAngleForIndex(_ index: Int) -> Angle {
        let totalPercentage = chartData.prefix(index + 1).reduce(0) { $0 + $1.percentage }
        return Angle(degrees: (totalPercentage / 100) * 360 - 90)
    }
}

// MARK: - Donut Slice Shape
struct DonutSliceShape: View {
    let startAngle: Angle
    let endAngle: Angle
    let color: Color
    
    var body: some View {
        GeometryReader { geometry in
            Path { path in
                let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
                let radius = geometry.size.width / 2
                
                path.move(to: center)
                path.addArc(
                    center: center,
                    radius: radius,
                    startAngle: startAngle,
                    endAngle: endAngle,
                    clockwise: false
                )
            }
            .fill(color)
        }
    }
}

// MARK: - Expenses List Card
struct ExpensesListCard: View {
    let expenses: [ExpenseModel]
    let onSelectExpense: (ExpenseModel) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("EXPENSES")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(AppColors.textPrimary)
            
            if expenses.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "tray.fill")
                        .font(.system(size: 40))
                        .foregroundColor(AppColors.inputBorder)
                    Text("No expenses added yet")
                        .font(.system(size: 14))
                        .foregroundColor(AppColors.textSecondary)
                    Text("Tap the + button to add your first expense")
                        .font(.system(size: 12))
                        .foregroundColor(AppColors.textLight)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(expenses.enumerated()), id: \.offset) { index, expense in
                        ExpenseRow(expense: expense)
                            .onTapGesture {
                                onSelectExpense(expense)
                            }
                        
                        if index < expenses.count - 1 {
                            Divider()
                                .padding(.leading, 50)
                        }
                    }
                }
            }
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(24)
        .shadow(color: Color.black.opacity(0.04), radius: 10, y: 2)
    }
}

// MARK: - Expense Row
struct ExpenseRow: View {
    let expense: ExpenseModel
    
    var body: some View {
        HStack(spacing: 14) {
            // Category Icon
            Image(systemName: expense.category.icon)
                .font(.system(size: 18))
                .foregroundColor(Color(hex: expense.category.color))
                .frame(width: 36, height: 36)
                .background(Color(hex: expense.category.color).opacity(0.1))
                .cornerRadius(10)
            
            // Category Name
            VStack(alignment: .leading, spacing: 4) {
                Text(expense.category.rawValue)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(AppColors.textPrimary)
                
                if let vendor = expense.vendorName, !vendor.isEmpty {
                    Text(vendor)
                        .font(.system(size: 12))
                        .foregroundColor(AppColors.textSecondary)
                }
            }
            
            Spacer()
            
            // Amount
            Text("LKR \(Int(expense.amount).formatted())")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(AppColors.textPrimary)
        }
        .padding(.vertical, 12)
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
