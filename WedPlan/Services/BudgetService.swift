//
//  BudgetService.swift
//  WedPlan
//

import Foundation
import FirebaseFirestore

class BudgetService {
    static let shared = BudgetService()
    private let db = Firestore.firestore()
    
    // MARK: - Fetch Expenses
    func fetchExpenses(weddingId: String) async throws -> [ExpenseModel] {
        print("📊 BudgetService: Fetching expenses for weddingId: \(weddingId)")
        
        // First, let's check what weddingId we're using
        print("📊 Looking for expenses with weddingId: \(weddingId)")
        
        let snapshot = try await db.collection("expenses")
            .whereField("weddingId", isEqualTo: weddingId)
            .getDocuments()
        
        print("📊 BudgetService: Found \(snapshot.documents.count) expense documents")
        
        // If no expenses found with weddingId, let's check all expenses to debug
        if snapshot.documents.isEmpty {
            print("⚠️ No expenses found for weddingId: \(weddingId)")
            
            // Debug: Get all expenses to see what weddingIds exist
            let allExpenses = try await db.collection("expenses").getDocuments()
            print("📊 Total expenses in database: \(allExpenses.documents.count)")
            for doc in allExpenses.documents {
                print("   Document ID: \(doc.documentID)")
                print("   Data: \(doc.data())")
                if let existingWeddingId = doc.data()["weddingId"] as? String {
                    print("   weddingId in doc: \(existingWeddingId)")
                }
            }
        }
        
        let expenses = snapshot.documents.compactMap { doc -> ExpenseModel? in
            let data = doc.data()
            print("📊 Processing expense: \(doc.documentID)")
            print("   Data: \(data)")
            
            // Get the weddingId from the document
            guard let docWeddingId = data["weddingId"] as? String else {
                print("⚠️ Missing weddingId in document: \(doc.documentID)")
                return nil
            }
            
            // Get category as string and convert to enum
            guard let categoryRaw = data["category"] as? String else {
                print("⚠️ Missing category in document: \(doc.documentID)")
                return nil
            }
            
            // Try to match the category string to enum (case-insensitive)
            let category: ExpenseModel.ExpenseCategory?
            if let matched = ExpenseModel.ExpenseCategory.allCases.first(where: {
                $0.rawValue.lowercased() == categoryRaw.lowercased()
            }) {
                category = matched
            } else {
                category = ExpenseModel.ExpenseCategory(rawValue: categoryRaw)
            }
            
            guard let finalCategory = category else {
                print("⚠️ Unknown category: \(categoryRaw)")
                return nil
            }
            
            guard let amount = data["amount"] as? Double else {
                print("⚠️ Missing amount in document: \(doc.documentID)")
                return nil
            }
            
            guard let statusRaw = data["status"] as? String,
                  let status = ExpenseModel.PaymentStatus(rawValue: statusRaw) else {
                print("⚠️ Missing or invalid status in document: \(doc.documentID)")
                return nil
            }
            
            let date = (data["date"] as? Timestamp)?.dateValue() ?? Date()
            let createdAt = (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
            let updatedAt = (data["updatedAt"] as? Timestamp)?.dateValue() ?? Date()
            let notes = data["notes"] as? String ?? ""
            let vendorName = data["vendorName"] as? String
            
            return ExpenseModel(
                id: doc.documentID,
                userId: data["userId"] as? String ?? "",
                weddingId: docWeddingId,
                category: finalCategory,
                amount: amount,
                status: status,
                date: date,
                notes: notes,
                vendorName: vendorName,
                receiptURL: data["receiptURL"] as? String,
                createdAt: createdAt,
                updatedAt: updatedAt
            )
        }
        
        print("📊 BudgetService: Successfully parsed \(expenses.count) expenses")
        for expense in expenses {
            print("   ✅ \(expense.category.rawValue): LKR \(expense.amount) (weddingId: \(expense.weddingId))")
        }
        
        return expenses
    }
    
    // MARK: - Add Expense
    func addExpense(_ expense: ExpenseModel) async throws {
        print("📊 BudgetService: Adding expense to Firestore")
        let data = expense.toFirestore()
        print("   Data being saved: \(data)")
        try await db.collection("expenses").document(expense.id).setData(data)
        print("📊 BudgetService: Expense added successfully")
    }
    
    // MARK: - Delete Expense
    func deleteExpense(expenseId: String) async throws {
        print("📊 BudgetService: Deleting expense: \(expenseId)")
        try await db.collection("expenses").document(expenseId).delete()
        print("📊 BudgetService: Expense deleted successfully")
    }
    
    // MARK: - Update Expense
    func updateExpense(_ expense: ExpenseModel) async throws {
        print("📊 BudgetService: Updating expense: \(expense.id)")
        try await db.collection("expenses").document(expense.id).updateData(expense.toFirestore())
        print("📊 BudgetService: Expense updated successfully")
    }
}
