import XCTest
@testable import WedPlan

@MainActor
final class GuestViewModelTests: XCTestCase {
    
    var guestVM: GuestViewModel!
    
    override func setUp() {
        super.setUp()
        guestVM = GuestViewModel()
    }
    
    override func tearDown() {
        guestVM = nil
        super.tearDown()
    }
    
    func testAddGuest() async {
        let guest = GuestModel(id: "1", weddingId: "wed1", fullName: "John Doe", side: .groom, partySize: 2, isVIP: true, status: .confirmed)
        
        // Simulating the guest addition
        guestVM.guests.append(guest)
        
        XCTAssertEqual(guestVM.guests.count, 1)
        XCTAssertEqual(guestVM.guests.first?.fullName, "John Doe")
        XCTAssertEqual(guestVM.confirmedCount, 2) // party size is 2
    }
    
    func testGuestFiltering() {
        let g1 = GuestModel(id: "1", weddingId: "w", fullName: "A", side: .bride, partySize: 1, isVIP: false, status: .confirmed)
        let g2 = GuestModel(id: "2", weddingId: "w", fullName: "B", side: .groom, partySize: 1, isVIP: true, status: .pending)
        let g3 = GuestModel(id: "3", weddingId: "w", fullName: "C", side: .bride, partySize: 1, isVIP: false, status: .declined)
        
        guestVM.guests = [g1, g2, g3]
        
        // Filter by bride side
        guestVM.selectedSide = .bride
        XCTAssertEqual(guestVM.filteredGuests.count, 2)
        
        // Filter by groom side
        guestVM.selectedSide = .groom
        XCTAssertEqual(guestVM.filteredGuests.count, 1)
        
        // Filter by status pending
        guestVM.selectedSide = nil
        guestVM.selectedStatus = .pending
        XCTAssertEqual(guestVM.filteredGuests.count, 1)
        XCTAssertEqual(guestVM.filteredGuests.first?.fullName, "B")
        
        // Filter by VIP
        guestVM.selectedStatus = nil
        guestVM.selectedVIP = true
        XCTAssertEqual(guestVM.filteredGuests.count, 1)
        
        // Search text
        guestVM.selectedVIP = nil
        guestVM.searchText = "A"
        XCTAssertEqual(guestVM.filteredGuests.count, 1)
    }
    
    func testGuestCounts() {
        let g1 = GuestModel(id: "1", weddingId: "w", fullName: "A", side: .bride, partySize: 2, isVIP: false, status: .confirmed)
        let g2 = GuestModel(id: "2", weddingId: "w", fullName: "B", side: .groom, partySize: 3, isVIP: true, status: .pending)
        let g3 = GuestModel(id: "3", weddingId: "w", fullName: "C", side: .bride, partySize: 1, isVIP: false, status: .declined)
        
        guestVM.guests = [g1, g2, g3]
        
        XCTAssertEqual(guestVM.confirmedCount, 2)
        XCTAssertEqual(guestVM.pendingCount, 3)
        XCTAssertEqual(guestVM.declinedCount, 1)
    }
}
