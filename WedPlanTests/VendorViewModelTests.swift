import XCTest
@testable import WedPlan

@MainActor
final class VendorViewModelTests: XCTestCase {
    
    var vendorVM: VendorViewModel!
    
    override func setUp() {
        super.setUp()
        vendorVM = VendorViewModel()
    }
    
    override func tearDown() {
        vendorVM = nil
        super.tearDown()
    }
    
    func testVendorCounts() {
        let v1 = VendorModel(id: "1", weddingId: "w", category: .photography, businessName: "V1", contactName: "", email: "", phone: "", price: 1000, status: .booked, notes: "", isBooked: true)
        let v2 = VendorModel(id: "2", weddingId: "w", category: .catering, businessName: "V2", contactName: "", email: "", phone: "", price: 2000, status: .deposit, notes: "", isBooked: false)
        let v3 = VendorModel(id: "3", weddingId: "w", category: .venue, businessName: "V3", contactName: "", email: "", phone: "", price: 3000, status: .enquired, notes: "", isBooked: false)
        
        vendorVM.vendors = [v1, v2, v3]
        
        XCTAssertEqual(vendorVM.bookedCount, 1)
        XCTAssertEqual(vendorVM.depositCount, 1)
        XCTAssertEqual(vendorVM.enquiredCount, 1)
    }
    
    func testVendorFiltering() {
        let v1 = VendorModel(id: "1", weddingId: "w", category: .photography, businessName: "Photo1", contactName: "", email: "", phone: "", price: 1000, status: .booked, notes: "", isBooked: true)
        let v2 = VendorModel(id: "2", weddingId: "w", category: .catering, businessName: "Food1", contactName: "", email: "", phone: "", price: 2000, status: .deposit, notes: "", isBooked: false)
        
        vendorVM.vendors = [v1, v2]
        
        // Filter by status
        vendorVM.selectedStatus = .booked
        XCTAssertEqual(vendorVM.filteredVendors.count, 1)
        XCTAssertEqual(vendorVM.filteredVendors.first?.businessName, "Photo1")
        
        // Filter by category
        vendorVM.selectedStatus = nil
        vendorVM.selectedCategory = .catering
        XCTAssertEqual(vendorVM.filteredVendors.count, 1)
        XCTAssertEqual(vendorVM.filteredVendors.first?.businessName, "Food1")
        
        // Search text
        vendorVM.selectedCategory = nil
        vendorVM.searchText = "Photo"
        XCTAssertEqual(vendorVM.filteredVendors.count, 1)
        XCTAssertEqual(vendorVM.filteredVendors.first?.businessName, "Photo1")
    }
}
