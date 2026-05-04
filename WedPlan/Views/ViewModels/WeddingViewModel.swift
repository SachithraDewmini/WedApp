//
//  WeddingViewModel.swift
//  WedPlan
//

import Foundation
import FirebaseFirestore
import FirebaseAuth
internal import Combine

@MainActor
class WeddingViewModel: ObservableObject {
    @Published var wedding: WeddingModel?
    @Published var isLoading: Bool = false
    @Published var errorMessage: String = ""
    @Published var successMessage: String = ""

    private let db: Firestore
    private var listener: ListenerRegistration?

    init() {
        self.db = Firestore.firestore()
    }

    deinit {
        listener?.remove()
    }

    // MARK: - Load Wedding
    func loadWedding() async {
        guard let uid = Auth.auth().currentUser?.uid else {
            print("⚠️ No authenticated user")
            return
        }
        
        isLoading = true
        do {
            let snapshot = try await db.collection("weddings")
                .whereField("userId", isEqualTo: uid)
                .limit(to: 1)
                .getDocuments()

            if let doc = snapshot.documents.first,
               let w = WeddingModel.fromFirestore(id: doc.documentID, data: doc.data()) {
                wedding = w
                print("✅ Wedding loaded successfully")
            } else {
                print("⚠️ No wedding found for user")
                wedding = nil
            }
        } catch {
            errorMessage = error.localizedDescription
            print("❌ Error loading wedding: \(error)")
        }
        isLoading = false
    }
    
    // MARK: - Create Wedding from User
    func createWeddingFromUser(_ user: UserModel) async {
        isLoading = true
        
        let budgetValue = Double(user.totalBudget.replacingOccurrences(of: ",", with: "")) ?? 500000
        
        let newWedding = WeddingModel(
            id: UUID().uuidString,
            userId: user.id,
            brideName: user.brideName,
            groomName: user.groomName,
            weddingDate: user.weddingDate,
            totalBudget: budgetValue,
            spentBudget: 0,
            venueLocation: user.venueLocation,
            weddingStyle: user.weddingStyle,
            guestCount: 0,
            vendors: [],
            tasks: defaultTasks(weddingDate: user.weddingDate),
            createdAt: Date(),
            updatedAt: Date()
        )
        
        do {
            try await db.collection("weddings").document(newWedding.id).setData(newWedding.toFirestore())
            wedding = newWedding
            successMessage = "Wedding plan created successfully!"
            print("✅ Wedding created successfully")
        } catch {
            errorMessage = error.localizedDescription
            print("❌ Error creating wedding: \(error)")
        }
        
        isLoading = false
    }

    // MARK: - Update Wedding
    func updateWedding() async {
        guard var w = wedding else { return }
        w.updatedAt = Date()
        isLoading = true
        do {
            try await db.collection("weddings").document(w.id).setData(w.toFirestore())
            wedding = w
            successMessage = "Saved!"
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
    
    // MARK: - Update Spent Budget
    func updateSpentBudget(_ newSpent: Double) async {
        guard var w = wedding else { return }
        w.spentBudget = newSpent
        w.updatedAt = Date()
        wedding = w
        
        do {
            try await db.collection("weddings").document(w.id).updateData([
                "spentBudget": newSpent,
                "updatedAt": Timestamp(date: Date())
            ])
            print("✅ Spent budget updated to: \(newSpent)")
        } catch {
            errorMessage = error.localizedDescription
            print("❌ Error updating spent budget: \(error)")
        }
    }

    // MARK: - Add Vendor
    func addVendor(_ vendor: Vendor) async {
        guard var w = wedding else { return }
        w.vendors.append(vendor)
        w.spentBudget += vendor.paidAmount
        wedding = w
        await updateWedding()
    }

    // MARK: - Update Vendor
    func updateVendor(_ vendor: Vendor) async {
        guard var w = wedding else { return }
        if let idx = w.vendors.firstIndex(where: { $0.id == vendor.id }) {
            let oldPaid = w.vendors[idx].paidAmount
            w.spentBudget -= oldPaid
            w.spentBudget += vendor.paidAmount
            w.vendors[idx] = vendor
        }
        wedding = w
        await updateWedding()
    }

    // MARK: - Delete Vendor
    func deleteVendor(id: String) async {
        guard var w = wedding else { return }
        if let idx = w.vendors.firstIndex(where: { $0.id == id }) {
            w.spentBudget -= w.vendors[idx].paidAmount
            w.vendors.remove(at: idx)
        }
        wedding = w
        await updateWedding()
    }

    // MARK: - Toggle Task
    func toggleTask(id: String) async {
        guard var w = wedding else { return }
        if let idx = w.tasks.firstIndex(where: { $0.id == id }) {
            w.tasks[idx].isCompleted.toggle()
        }
        wedding = w
        await updateWedding()
    }

    // MARK: - Add Task
    func addTask(_ task: WeddingTask) async {
        guard var w = wedding else { return }
        w.tasks.append(task)
        wedding = w
        await updateWedding()
    }

    // MARK: - Update Guest Count
    func updateGuestCount(_ count: Int) async {
        guard var w = wedding else { return }
        w.guestCount = count
        wedding = w
        await updateWedding()
    }
    
    // MARK: - Add Expense (Budget)
    func addExpense(_ expense: ExpenseModel) async {
        guard var w = wedding else { return }
        w.spentBudget += expense.amount
        wedding = w
        await updateWedding()
    }
    
    // MARK: - Delete Expense
    func deleteExpense(amount: Double) async {
        guard var w = wedding else { return }
        w.spentBudget -= amount
        if w.spentBudget < 0 {
            w.spentBudget = 0
        }
        wedding = w
        await updateWedding()
    }

    // MARK: - Real-time Listener
    func startListening() {
        guard let uid = Auth.auth().currentUser?.uid else {
            print("⚠️ Cannot start listening - no authenticated user")
            return
        }
        
        listener?.remove()
        listener = db.collection("weddings")
            .whereField("userId", isEqualTo: uid)
            .limit(to: 1)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self else { return }
                if let error = error {
                    print("❌ Listener error: \(error)")
                    return
                }
                if let doc = snapshot?.documents.first,
                   let w = WeddingModel.fromFirestore(id: doc.documentID, data: doc.data()) {
                    Task { @MainActor in
                        self.wedding = w
                        print("✅ Wedding updated from listener")
                    }
                }
            }
    }
    
    // MARK: - Stop Listening
    func stopListening() {
        listener?.remove()
        listener = nil
    }
    
    // MARK: - Refresh Data
    func refreshData() async {
        await loadWedding()
    }

    // MARK: - Default Tasks
    private func defaultTasks(weddingDate: Date) -> [WeddingTask] {
        let calendar = Calendar.current
        var tasks: [WeddingTask] = []
        
        // 12 Months Before
        if let date = calendar.date(byAdding: .month, value: -12, to: weddingDate) {
            tasks.append(WeddingTask(
                id: UUID().uuidString,
                title: "Set total wedding budget",
                category: .other,
                dueDate: date,
                isCompleted: false,
                priority: .high,
                notes: ""
            ))
            tasks.append(WeddingTask(
                id: UUID().uuidString,
                title: "Book wedding venue",
                category: .venue,
                dueDate: date,
                isCompleted: false,
                priority: .high,
                notes: ""
            ))
        }
        
        // 6 Months Before
        if let date = calendar.date(byAdding: .month, value: -6, to: weddingDate) {
            tasks.append(WeddingTask(
                id: UUID().uuidString,
                title: "Book photographer",
                category: .photography,
                dueDate: date,
                isCompleted: false,
                priority: .high,
                notes: ""
            ))
            tasks.append(WeddingTask(
                id: UUID().uuidString,
                title: "Send save-the-dates",
                category: .other,
                dueDate: date,
                isCompleted: false,
                priority: .medium,
                notes: ""
            ))
            tasks.append(WeddingTask(
                id: UUID().uuidString,
                title: "Choose wedding dress",
                category: .attire,
                dueDate: date,
                isCompleted: false,
                priority: .high,
                notes: ""
            ))
        }
        
        // 3 Months Before
        if let date = calendar.date(byAdding: .month, value: -3, to: weddingDate) {
            tasks.append(WeddingTask(
                id: UUID().uuidString,
                title: "Send formal invitations",
                category: .other,
                dueDate: date,
                isCompleted: false,
                priority: .high,
                notes: ""
            ))
            tasks.append(WeddingTask(
                id: UUID().uuidString,
                title: "Book honeymoon travel",
                category: .honeymoon,
                dueDate: date,
                isCompleted: false,
                priority: .medium,
                notes: ""
            ))
            tasks.append(WeddingTask(
                id: UUID().uuidString,
                title: "Book catering service",
                category: .catering,
                dueDate: date,
                isCompleted: false,
                priority: .high,
                notes: ""
            ))
        }
        
        // 1 Month Before
        if let date = calendar.date(byAdding: .month, value: -1, to: weddingDate) {
            tasks.append(WeddingTask(
                id: UUID().uuidString,
                title: "Confirm final guest count",
                category: .other,
                dueDate: date,
                isCompleted: false,
                priority: .high,
                notes: ""
            ))
            tasks.append(WeddingTask(
                id: UUID().uuidString,
                title: "Create seating chart",
                category: .other,
                dueDate: date,
                isCompleted: false,
                priority: .medium,
                notes: ""
            ))
        }
        
        // 1 Week Before
        if let date = calendar.date(byAdding: .day, value: -7, to: weddingDate) {
            tasks.append(WeddingTask(
                id: UUID().uuidString,
                title: "Final dress fitting",
                category: .attire,
                dueDate: date,
                isCompleted: false,
                priority: .high,
                notes: ""
            ))
            tasks.append(WeddingTask(
                id: UUID().uuidString,
                title: "Confirm all vendors",
                category: .other,
                dueDate: date,
                isCompleted: false,
                priority: .high,
                notes: ""
            ))
        }
        
        return tasks
    }
}
