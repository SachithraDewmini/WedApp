//
//  WeddingViewModel.swift
//  WedPlan
//

import Foundation
import FirebaseFirestore
import FirebaseAuth
import Combine
import WidgetKit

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

    // MARK: - Sync to Widget
    func syncToWidget(guestCount: Int? = nil) {
        guard let w = wedding else { return }
        
        let days = w.daysUntilWedding
        let progress = Int(w.taskProgress * 100)
        let guests = guestCount ?? w.guestCount
        
        let remaining = w.remainingBudget
        let budgetString: String
        if remaining >= 1000 {
            budgetString = "LKR \(Int(remaining / 1000))K"
        } else {
            budgetString = "LKR \(Int(remaining))"
        }
        
        WidgetDataManager.shared.saveData(
            daysRemaining: days,
            plannedPercentage: progress,
            guestCount: guests,
            budgetLeft: budgetString
        )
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
                
                // AUTO-FIX: If budget is exactly 500,000 (the old default error value),
                // check the user profile to see if it should be higher.
                if w.totalBudget == 500000 {
                    let userDoc = try await db.collection("users").document(uid).getDocument()
                    if let userData = userDoc.data(),
                       let profileBudgetStr = userData["totalBudget"] as? String {
                        let cleaned = profileBudgetStr.filter { "0123456789.".contains($0) }
                        if let actualBudget = Double(cleaned), actualBudget != 500000 {
                            print("🔄 Auto-fixing budget from \(w.totalBudget) to \(actualBudget)")
                            await updateTotalBudget(actualBudget)
                        }
                    }
                }
                
                syncToWidget()
                // Schedule notifications
                WeddingNotificationService.shared.scheduleMilestones(weddingDate: w.weddingDate)
                WeddingNotificationService.shared.scheduleTaskReminders(tasks: w.tasks)
                WeddingNotificationService.shared.scheduleVendorWarnings(wedding: w)
                WeddingNotificationService.shared.scheduleSundayTip()
                print("✅ Wedding loaded successfully and notifications scheduled")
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
        
        // Strip non-numeric characters (except decimal point) before conversion
        let cleanedBudget = user.totalBudget.filter { "0123456789.".contains($0) }
        let budgetValue = Double(cleanedBudget) ?? 500000
        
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
            syncToWidget()
            successMessage = "Saved!"
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
    
    // MARK: - Update Total Budget
    func updateTotalBudget(_ newBudget: Double) async {
        guard var w = wedding else { return }
        w.totalBudget = newBudget
        w.updatedAt = Date()
        wedding = w
        
        do {
            try await db.collection("weddings").document(w.id).updateData([
                "totalBudget": newBudget,
                "updatedAt": Timestamp(date: Date())
            ])
            syncToWidget()
            print("✅ Total budget updated to: \(newBudget)")
        } catch {
            errorMessage = error.localizedDescription
            print("❌ Error updating total budget: \(error)")
        }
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
            syncToWidget()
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
        let oldProgress = w.taskProgress
        
        if let idx = w.tasks.firstIndex(where: { $0.id == id }) {
            w.tasks[idx].isCompleted.toggle()
        }
        wedding = w
        
        // Check for achievement
        let newProgress = w.taskProgress
        let milestones = [0.25, 0.50, 0.75, 1.0]
        for milestone in milestones {
            if oldProgress < milestone && newProgress >= milestone {
                WeddingNotificationService.shared.notifyAchievement(percentage: Int(milestone * 100))
            }
        }
        
        await updateWedding()
        WeddingNotificationService.shared.scheduleTaskReminders(tasks: w.tasks)
        
        // Check if a section was just completed
        if let idx = w.tasks.firstIndex(where: { $0.id == id }), w.tasks[idx].isCompleted {
            let sectionName = getSectionName(for: w.tasks[idx].dueDate)
            let sectionTasks = w.tasks.filter { getSectionName(for: $0.dueDate) == sectionName }
            if sectionTasks.allSatisfy({ $0.isCompleted }) {
                WeddingNotificationService.shared.notifySectionCompleted(sectionName: sectionName)
            }
        }
    }
    
    private func getSectionName(for date: Date) -> String {
        let daysUntilDue = Calendar.current.dateComponents([.day], from: Date(), to: date).day ?? 0
        if daysUntilDue > 180 { return "12 MONTHS BEFORE" }
        else if daysUntilDue > 90 { return "6 MONTHS BEFORE" }
        else if daysUntilDue > 30 { return "3 MONTHS BEFORE" }
        else if daysUntilDue > 0 { return "THIS MONTH" }
        else { return "OVERDUE" }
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
                        self.syncToWidget()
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

// MARK: - Widget Data Manager
class WidgetDataManager {
    static let shared = WidgetDataManager()
    
    private init() {}
    
    func saveData(daysRemaining: Int, plannedPercentage: Int, guestCount: Int, budgetLeft: String) {
        // App Group identifier must match the widget's capabilities if there is one.
        // For now, using UserDefaults to store the data and suppress the compiler error.
        let userDefaults = UserDefaults(suiteName: "group.COBSCCOMP242P-057.WedPlan") ?? UserDefaults.standard
        userDefaults.set(daysRemaining, forKey: "widget_daysRemaining")
        userDefaults.set(plannedPercentage, forKey: "widget_plannedPercentage")
        userDefaults.set(guestCount, forKey: "widget_guestCount")
        userDefaults.set(budgetLeft, forKey: "widget_budgetLeft")
        
        // Notify WidgetKit to refresh all widgets
        WidgetCenter.shared.reloadAllTimelines()
    }
}
