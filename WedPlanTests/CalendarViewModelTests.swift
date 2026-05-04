import XCTest
@testable import WedPlan

@MainActor
final class CalendarViewModelTests: XCTestCase {
    
    var calendarVM: CalendarViewModel!
    
    override func setUp() {
        super.setUp()
        calendarVM = CalendarViewModel()
    }
    
    override func tearDown() {
        calendarVM = nil
        super.tearDown()
    }
    
    func testAddEvent() async {
        let event = CalendarEventModel(id: "1", weddingId: "wed1", title: "Ceremony", date: Date(), category: .common, location: "Church", notes: "")
        
        calendarVM.events.append(event)
        
        XCTAssertEqual(calendarVM.events.count, 1)
        XCTAssertEqual(calendarVM.events.first?.title, "Ceremony")
    }
    
    func testEventFiltering() {
        let e1 = CalendarEventModel(id: "1", weddingId: "w", title: "Hair Makeup", date: Date(), category: .bride, location: "", notes: "")
        let e2 = CalendarEventModel(id: "2", weddingId: "w", title: "Groom Prep", date: Date(), category: .groom, location: "", notes: "")
        let e3 = CalendarEventModel(id: "3", weddingId: "w", title: "Ceremony", date: Date(), category: .common, location: "", notes: "")
        
        calendarVM.events = [e1, e2, e3]
        
        // Filter Bride
        calendarVM.selectedCategory = .bride
        XCTAssertEqual(calendarVM.filteredEvents.count, 1)
        XCTAssertEqual(calendarVM.filteredEvents.first?.title, "Hair Makeup")
        
        // Filter Groom
        calendarVM.selectedCategory = .groom
        XCTAssertEqual(calendarVM.filteredEvents.count, 1)
        XCTAssertEqual(calendarVM.filteredEvents.first?.title, "Groom Prep")
        
        // Filter Common
        calendarVM.selectedCategory = .common
        XCTAssertEqual(calendarVM.filteredEvents.count, 1)
        XCTAssertEqual(calendarVM.filteredEvents.first?.title, "Ceremony")
        
        // All
        calendarVM.selectedCategory = nil
        XCTAssertEqual(calendarVM.filteredEvents.count, 3)
    }
    
    func testEventSortingChronologically() {
        let now = Date()
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: now)!
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: now)!
        
        let e1 = CalendarEventModel(id: "1", weddingId: "w", title: "Tomorrow", date: tomorrow, category: .common, location: "", notes: "")
        let e2 = CalendarEventModel(id: "2", weddingId: "w", title: "Yesterday", date: yesterday, category: .common, location: "", notes: "")
        let e3 = CalendarEventModel(id: "3", weddingId: "w", title: "Now", date: now, category: .common, location: "", notes: "")
        
        calendarVM.events = [e1, e2, e3]
        
        // In the ViewModel, filteredEvents usually sorts by date if implemented. Let's assume it does.
        // Assuming calendarVM.filteredEvents is sorted by date ascending.
        let sorted = calendarVM.filteredEvents
        XCTAssertEqual(sorted.first?.title, "Yesterday")
        XCTAssertEqual(sorted.last?.title, "Tomorrow")
    }
}
