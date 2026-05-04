//
//  BudgetViewModel.swift
//  WedPlan
//

import Foundation
import LocalAuthentication
import SwiftUI
import Combine

@MainActor
class BudgetViewModel: ObservableObject {
    
    // MARK: - Published Properties
    @Published var expenses: [ExpenseModel] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String = ""
    @Published var isBudgetLocked: Bool = true
    @Published var biometricType: LABiometryType = .none
    @Published var currentWeddingId: String = ""

    // MARK: - Load Expenses
    func loadExpenses(weddingId: String) async {
        guard !weddingId.isEmpty else {
            print("⚠️ BudgetVM: weddingId is empty")
            errorMessage = "Wedding ID is empty"
            return
        }
        
        currentWeddingId = weddingId
        isLoading = true
        errorMessage = ""
        
        print("📊 BudgetVM: Loading expenses for weddingId: \(weddingId)")

        do {
            let fetched = try await BudgetService.shared.fetchExpenses(weddingId: weddingId)
            self.expenses = fetched
            print("✅ BudgetVM: Loaded \(fetched.count) expenses")
            print("✅ BudgetVM: Total spent: LKR \(getTotalSpent())")
            
            let totals = getCategoryTotals()
            print("✅ BudgetVM: Category totals:")
            for (category, amount) in totals {
                print("   - \(category.rawValue): LKR \(amount)")
            }
        } catch {
            errorMessage = error.localizedDescription
            print("❌ BudgetVM loadExpenses: \(error.localizedDescription)")
        }

        isLoading = false
    }

    // MARK: - Add Expense
    func addExpense(_ expense: ExpenseModel) async {
        print("📊 BudgetVM: Adding expense: \(expense.category.rawValue) - LKR \(expense.amount)")
        isLoading = true
        do {
            try await BudgetService.shared.addExpense(expense)
            if expense.status == .paid {
                WeddingNotificationService.shared.notifyPaymentConfirmed(category: expense.category.rawValue)
            }
            await loadExpenses(weddingId: expense.weddingId)
            print("✅ BudgetVM: Expense added — total \(expenses.count) expenses")
        } catch {
            errorMessage = error.localizedDescription
            print("❌ BudgetVM addExpense: \(error.localizedDescription)")
        }
        isLoading = false
    }

    // MARK: - Delete Expense
    func deleteExpense(expenseId: String, weddingId: String) async {
        print("📊 BudgetVM: Deleting expense: \(expenseId)")
        isLoading = true
        do {
            try await BudgetService.shared.deleteExpense(expenseId: expenseId)
            await loadExpenses(weddingId: weddingId)
            print("✅ BudgetVM: Expense deleted")
        } catch {
            errorMessage = error.localizedDescription
            print("❌ BudgetVM deleteExpense: \(error.localizedDescription)")
        }
        isLoading = false
    }

    // MARK: - Computed: Total Spent
    func getTotalSpent() -> Double {
        let total = expenses.reduce(0) { $0 + $1.amount }
        return total
    }

    // MARK: - Computed: Category Totals
    func getCategoryTotals() -> [ExpenseModel.ExpenseCategory: Double] {
        var totals: [ExpenseModel.ExpenseCategory: Double] = [:]
        for expense in expenses {
            totals[expense.category, default: 0] += expense.amount
        }
        return totals.filter { $0.value > 0 }
    }

    // MARK: - Chart Slices: Category Breakdown
    func getCategoryChartSlices() -> [DonutChartSlice] {
        let totalSpent = getTotalSpent()
        guard totalSpent > 0 else { return [] }

        return getCategoryTotals()
            .map { category, amount in
                DonutChartSlice(
                    id: category.rawValue,
                    label: category.rawValue,
                    amount: amount,
                    percentage: (amount / totalSpent) * 100,
                    color: Color(hex: category.color)
                )
            }
            .sorted { $0.percentage > $1.percentage }
    }

    // MARK: - Chart Slices: Used vs Remaining
    func getBudgetOverviewSlices(totalBudget: Double) -> [DonutChartSlice] {
        let spent = getTotalSpent()
        let remaining = max(0, totalBudget - spent)
        let usedPct = totalBudget > 0 ? min(100, (spent / totalBudget) * 100) : 0
        let remPct = max(0, 100 - usedPct)

        print("📊 Budget Overview - Total: \(totalBudget), Spent: \(spent), Used%: \(usedPct)")
        
        return [
            DonutChartSlice(
                id: "used",
                label: "Used",
                amount: spent,
                percentage: usedPct,
                color: AppColors.primary
            ),
            DonutChartSlice(
                id: "remaining",
                label: "Remaining",
                amount: remaining,
                percentage: remPct,
                color: Color(hex: "#E0E0E0")
            )
        ]
    }

    // MARK: - Biometrics
    func checkBiometricAvailability() {
        let context = LAContext()
        var error: NSError?
        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            biometricType = context.biometryType
        } else {
            biometricType = .none
        }
    }

    func authenticateWithBiometrics() async -> Bool {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            print("⚠️ Biometrics not available: \(error?.localizedDescription ?? "unknown")")
            return false
        }
        do {
            let success = try await context.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: "Authenticate to view budget details"
            )
            if success { isBudgetLocked = false }
            return success
        } catch {
            print("❌ Biometric auth error: \(error.localizedDescription)")
            return false
        }
    }
}

// MARK: - Donut Chart Data Model
struct DonutChartSlice: Identifiable {
    let id: String
    let label: String
    let amount: Double
    let percentage: Double
    let color: Color
}
