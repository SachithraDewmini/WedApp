import XCTest
@testable import WedPlan

final class BudgetLogicTests: XCTestCase {
    
    func testVendorImpactOnBudget() {
        // Mock a wedding
        var wedding = WeddingModel(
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
            tasks: [],
            createdAt: Date(),
            updatedAt: Date()
        )
        
        // Simulating the logic in WeddingViewModel.addVendor
        let vendor = Vendor(
            id: "v1",
            category: .photography,
            name: "Best Photo",
            contactPhone: "",
            contactEmail: "",
            quotedPrice: 200000,
            paidAmount: 50000,
            notes: "",
            status: .confirmed,
            isBooked: true
        )
        
        wedding.vendors.append(vendor)
        wedding.spentBudget += vendor.paidAmount
        
        XCTAssertEqual(wedding.spentBudget, 50000)
        XCTAssertEqual(wedding.remainingBudget, 950000)
        XCTAssertEqual(wedding.vendors.count, 1)
    }
    
    func testBudgetParsingLogic() {
        // Testing the cleaning logic I recently added
        let rawBudgets = ["LKR 900,000", "800000", "LKR 1,200,000.50", "$ 500"]
        
        let cleaned1 = rawBudgets[0].filter { "0123456789.".contains($0) }
        let cleaned2 = rawBudgets[1].filter { "0123456789.".contains($0) }
        let cleaned3 = rawBudgets[2].filter { "0123456789.".contains($0) }
        let cleaned4 = rawBudgets[3].filter { "0123456789.".contains($0) }
        
        XCTAssertEqual(Double(cleaned1), 900000)
        XCTAssertEqual(Double(cleaned2), 800000)
        XCTAssertEqual(Double(cleaned3), 1200000.50)
        XCTAssertEqual(Double(cleaned4), 500)
    }
}
