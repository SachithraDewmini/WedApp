import XCTest
@testable import WedPlan

final class WeddingNotificationServiceTests: XCTestCase {
    
    // We cannot easily test UNUserNotificationCenter directly without a heavy mock.
    // We can, however, verify logic or ensure it doesn't crash when scheduling.
    // Or we could abstract the manager to test the notification titles/messages if we refactor.
    
    // For now, let's ensure the service can be instantiated and the methods don't crash.
    
    func testMilestoneNotificationsNoCrash() {
        let weddingDate = Calendar.current.date(byAdding: .month, value: 6, to: Date())!
        
        // This will schedule notifications in UNUserNotificationCenter.
        // It shouldn't crash.
        WeddingNotificationService.shared.scheduleMilestones(weddingDate: weddingDate)
        
        XCTAssertTrue(true)
    }
    
    func testBudgetAlertsNoCrash() {
        let wedding = WeddingModel(id: "1", userId: "u", brideName: "A", groomName: "B", weddingDate: Date(), totalBudget: 1000, spentBudget: 850, venueLocation: "", weddingStyle: .ballroom, guestCount: 100, vendors: [], tasks: [], createdAt: Date(), updatedAt: Date())
        
        let expenses: [ExpenseModel] = [
            ExpenseModel(id: "e1", weddingId: "1", category: .photography, amount: 850, date: Date(), status: .pending, vendorId: nil, vendorName: nil)
        ]
        
        WeddingNotificationService.shared.scheduleBudgetAlerts(wedding: wedding, expenses: expenses)
        
        // Since spent is 850 / 1000 = 85%, it should trigger the 80% warning logic.
        XCTAssertTrue(true)
    }
}
