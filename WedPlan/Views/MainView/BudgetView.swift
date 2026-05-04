// Views/MainView/BudgetView.swift

import SwiftUI
import FirebaseAuth
import LocalAuthentication

struct BudgetView: View {
    @EnvironmentObject var weddingVM: WeddingViewModel
    @EnvironmentObject var budgetVM: BudgetViewModel

    @State private var showAddExpense    = false
    @State private var isUnlocked       = false
    @State private var selectedExpense: ExpenseModel?

    var body: some View {
        NavigationView {
            Group {
                if budgetVM.isBudgetLocked && !isUnlocked {
                    BudgetLockScreen(isUnlocked: $isUnlocked, budgetVM: budgetVM)
                } else {
                    BudgetPlannerScreen(
                        budgetVM: budgetVM,
                        wedding: weddingVM.wedding,
                        onAddExpense: { showAddExpense = true },
                        onSelectExpense: { selectedExpense = $0 }
                    )
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Budget Planner")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(AppColors.textPrimary)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    if isUnlocked || !budgetVM.isBudgetLocked {
                        Button { showAddExpense = true } label: {
                            Image(systemName: "plus.circle.fill")
                                .foregroundColor(AppColors.primary)
                                .font(.system(size: 22))
                        }
                    }
                }
            }
            .sheet(isPresented: $showAddExpense) {
                if let wedding = weddingVM.wedding {
                    AddExpenseScreen(
                        weddingId: wedding.id,
                        budgetVM: budgetVM,
                        weddingVM: weddingVM
                    )
                }
            }
            .sheet(item: $selectedExpense) { expense in
                ExpenseDetailScreen(
                    expense: expense,
                    budgetVM: budgetVM,
                    weddingVM: weddingVM
                )
            }
            // KEY FIX: Load expenses as soon as weddingVM.wedding is available.
            // Previous code only ran once in .task — if wedding loaded after the task
            // ran, expenses were never fetched.
            .task {
                budgetVM.checkBiometricAvailability()
                await loadExpensesIfNeeded()
            }
            // Re-load when the wedding changes (e.g. after login completes)
            .onChange(of: weddingVM.wedding?.id) { _, newId in
                guard let id = newId else { return }
                Task { await budgetVM.loadExpenses(weddingId: id) }
            }
            // Sync spent budget back to WeddingViewModel whenever expenses change
            .onChange(of: budgetVM.expenses.count) { _, _ in
                Task {
                    await weddingVM.updateSpentBudget(budgetVM.getTotalSpent())
                }
            }
        }
    }

    // MARK: - Helpers
    private func loadExpensesIfNeeded() async {
        guard let wedding = weddingVM.wedding else {
            // Wedding might not have loaded yet — wait a moment and retry
            try? await Task.sleep(nanoseconds: 1_000_000_000)   // 1 second
            if let wedding = weddingVM.wedding {
                await budgetVM.loadExpenses(weddingId: wedding.id)
            }
            return
        }
        await budgetVM.loadExpenses(weddingId: wedding.id)
    }
}
