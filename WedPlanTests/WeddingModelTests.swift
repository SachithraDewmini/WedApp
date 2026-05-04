import XCTest
@testable import WedPlan

final class WeddingModelTests: XCTestCase {
    
    func testRemainingBudget() {
        let wedding = WeddingModel(
            id: "test",
            userId: "user",
            brideName: "Olivia",
            groomName: "Leo",
            weddingDate: Date(),
            totalBudget: 1000000,
            spentBudget: 400000,
            venueLocation: "",
            weddingStyle: .ballroom,
            guestCount: 0,
            vendors: [],
            tasks: [],
            createdAt: Date(),
            updatedAt: Date()
        )
        
        XCTAssertEqual(wedding.remainingBudget, 600000)
    }
    
    func testBudgetPercentageUsed() {
        let wedding = WeddingModel(
            id: "test",
            userId: "user",
            brideName: "Olivia",
            groomName: "Leo",
            weddingDate: Date(),
            totalBudget: 1000000,
            spentBudget: 250000,
            venueLocation: "",
            weddingStyle: .ballroom,
            guestCount: 0,
            vendors: [],
            tasks: [],
            createdAt: Date(),
            updatedAt: Date()
        )
        
        XCTAssertEqual(wedding.budgetPercentageUsed, 25.0)
    }
    
    func testTaskProgress() {
        let tasks = [
            WeddingTask(id: "1", title: "T1", category: .other, dueDate: Date(), isCompleted: true, priority: .medium, notes: ""),
            WeddingTask(id: "2", title: "T2", category: .other, dueDate: Date(), isCompleted: false, priority: .medium, notes: ""),
            WeddingTask(id: "3", title: "T3", category: .other, dueDate: Date(), isCompleted: false, priority: .medium, notes: ""),
            WeddingTask(id: "4", title: "T4", category: .other, dueDate: Date(), isCompleted: true, priority: .medium, notes: "")
        ]
        
        let wedding = WeddingModel(
            id: "test",
            userId: "user",
            brideName: "Olivia",
            groomName: "Leo",
            weddingDate: Date(),
            totalBudget: 1000000,
            spentBudget: 0,
            venueLocation: "",
            weddingStyle: .ballroom,
            guestCount: 0,
            vendors: [],
            tasks: tasks,
            createdAt: Date(),
            updatedAt: Date()
        )
        
        XCTAssertEqual(wedding.taskProgress, 0.5)
    }
    
    func testDaysUntilWedding() {
        let calendar = Calendar.current
        let futureDate = calendar.date(byAdding: .day, value: 10, to: Date())!
        
        let wedding = WeddingModel(
            id: "test",
            userId: "user",
            brideName: "Olivia",
            groomName: "Leo",
            weddingDate: futureDate,
            totalBudget: 1000000,
            spentBudget: 0,
            venueLocation: "",
            weddingStyle: .ballroom,
            guestCount: 0,
            vendors: [],
            tasks: [],
            createdAt: Date(),
            updatedAt: Date()
        )
        
        // Use a small range to account for execution time if needed, but 'day' granularity should be fine
        XCTAssertEqual(wedding.daysUntilWedding, 10)
    }
}
