//
//  CalendarView.swift
//  WedPlan
//

import SwiftUI
import EventKit
import FirebaseAuth

struct CalendarView: View {
    @EnvironmentObject var weddingVM: WeddingViewModel
    @StateObject private var calendarVM = CalendarViewModel()
    @State private var currentMonth = Date()
    @State private var selectedDate: Date?
    @State private var showAddEvent = false
    @State private var selectedEvent: CalendarEventModel?
    @State private var refreshID = UUID()
    @State private var isLoading = true
    
    private let calendar = Calendar.current
    private let daysOfWeek = ["S", "M", "T", "W", "T", "F", "S"]
    
    // Computed property to get events for current month
    private var eventsForCurrentMonth: [CalendarEventModel] {
        let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: currentMonth))!
        let endOfMonth = calendar.date(byAdding: DateComponents(month: 1, day: -1), to: startOfMonth)!
        
        return calendarVM.events.filter { event in
            event.date >= startOfMonth && event.date <= endOfMonth
        }.sorted { $0.date < $1.date }
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                monthHeader
                calendarGrid
                
                if let selectedDate = selectedDate {
                    eventsForSelectedDateSection(selectedDate: selectedDate)
                }
                
                thisMonthEventsSection
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 20)
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Calendar")
                    .font(.system(size: 18, weight: .semibold, design: .serif))
                    .foregroundColor(AppColors.textPrimary)
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showAddEvent = true }) {
                    Image(systemName: "plus.circle.fill")
                        .foregroundColor(AppColors.primary)
                        .font(.system(size: 22))
                }
            }
        }
        .sheet(isPresented: $showAddEvent) {
            if let wedding = weddingVM.wedding {
                AddEventView(weddingId: wedding.id, calendarVM: calendarVM)
            }
        }
        .sheet(item: $selectedEvent) { event in
            EventDetailView(event: event, calendarVM: calendarVM)
        }
        .task {
            await loadEvents()
        }
        .onAppear {
            Task {
                await loadEvents()
            }
        }
        .onChange(of: currentMonth) { oldValue, newValue in
            refreshID = UUID()
        }
        .id(refreshID)
    }
    
    private func loadEvents() async {
        isLoading = true
        
        if let wedding = weddingVM.wedding {
            await calendarVM.loadEvents(weddingId: wedding.id)
        }
        
        if calendarVM.events.isEmpty, let userId = Auth.auth().currentUser?.uid {
            await calendarVM.loadEventsByUserId(userId: userId)
        }
        
        isLoading = false
    }
    
    private var monthHeader: some View {
        HStack {
            Button(action: { changeMonth(by: -1) }) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(AppColors.primary)
            }
            
            Spacer()
            
            Text(monthYearString(from: currentMonth))
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(AppColors.textPrimary)
            
            Spacer()
            
            Button(action: { changeMonth(by: 1) }) {
                Image(systemName: "chevron.right")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(AppColors.primary)
            }
        }
        .padding(.vertical, 12)
    }
    
    private var calendarGrid: some View {
        VStack(spacing: 8) {
            HStack(spacing: 0) {
                ForEach(daysOfWeek, id: \.self) { day in
                    Text(day)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(AppColors.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
            }
            
            let days = generateMonthDays()
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 4) {
                ForEach(days.indices, id: \.self) { index in
                    let day = days[index]
                    if let date = day.date {
                        CalendarDayCell(
                            date: date,
                            isToday: calendar.isDateInToday(date),
                            isSelected: selectedDate != nil && calendar.isDate(date, inSameDayAs: selectedDate!),
                            hasEvents: hasEvents(on: date),
                            events: getEvents(on: date)
                        )
                        .onTapGesture {
                            selectedDate = date
                        }
                    } else {
                        Color.clear
                            .aspectRatio(1, contentMode: .fit)
                    }
                }
            }
        }
        .padding(12)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.04), radius: 8, y: 2)
    }
    
    private func eventsForSelectedDateSection(selectedDate: Date) -> some View {
        let events = getEvents(on: selectedDate)
        
        return VStack(alignment: .leading, spacing: 12) {
            Text("EVENTS")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(AppColors.primary)
            
            if events.isEmpty {
                Text("No events for this day")
                    .font(.system(size: 14))
                    .foregroundColor(AppColors.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 20)
            } else {
                ForEach(events) { event in
                    EventCard(event: event)
                        .onTapGesture {
                            selectedEvent = event
                        }
                }
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.04), radius: 8, y: 2)
    }
    
    private var thisMonthEventsSection: some View {
        let monthEvents = eventsForCurrentMonth
        let groupedEvents = Dictionary(grouping: monthEvents) { event in
            calendar.component(.day, from: event.date)
        }
        
        return VStack(alignment: .leading, spacing: 16) {
            Text("EVENTS THIS MONTH")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(AppColors.primary)
            
            if isLoading {
                ProgressView()
                    .padding()
            } else if monthEvents.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "calendar.badge.exclamationmark")
                        .font(.system(size: 40))
                        .foregroundColor(AppColors.inputBorder)
                    Text("No events this month")
                        .font(.system(size: 14))
                        .foregroundColor(AppColors.textSecondary)
                    Text("Tap + to add an event")
                        .font(.system(size: 12))
                        .foregroundColor(AppColors.textLight)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 30)
            } else {
                ForEach(Array(groupedEvents.keys.sorted()), id: \.self) { day in
                    if let events = groupedEvents[day] {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("\(day)")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(AppColors.primary)
                            
                            ForEach(events) { event in
                                HStack(spacing: 12) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(event.title)
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundColor(AppColors.textPrimary)
                                        
                                        if let location = event.location {
                                            Text(location)
                                                .font(.system(size: 12))
                                                .foregroundColor(AppColors.textSecondary)
                                        }
                                    }
                                    
                                    Spacer()
                                    
                                    if let time = eventTimeString(from: event.date) {
                                        Text(time)
                                            .font(.system(size: 12))
                                            .foregroundColor(AppColors.textLight)
                                    }
                                }
                                .padding(.vertical, 8)
                                
                                if event.id != events.last?.id {
                                    Divider()
                                }
                            }
                        }
                        .padding(.bottom, 12)
                    }
                }
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.04), radius: 8, y: 2)
    }
    
    private func changeMonth(by value: Int) {
        if let newMonth = calendar.date(byAdding: .month, value: value, to: currentMonth) {
            currentMonth = newMonth
        }
    }
    
    private func monthYearString(from date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: date)
    }
    
    private func generateMonthDays() -> [(date: Date?, isCurrentMonth: Bool)] {
        guard let monthInterval = calendar.dateInterval(of: .month, for: currentMonth),
              let monthFirstWeek = calendar.dateInterval(of: .weekOfMonth, for: monthInterval.start),
              let monthLastWeek = calendar.dateInterval(of: .weekOfMonth, for: monthInterval.end - 1)
        else { return [] }
        
        let startDate = monthFirstWeek.start
        let endDate = monthLastWeek.end
        
        var days: [(Date?, Bool)] = []
        var currentDate = startDate
        
        while currentDate < endDate {
            let isCurrentMonth = calendar.isDate(currentDate, equalTo: currentMonth, toGranularity: .month)
            days.append((currentDate, isCurrentMonth))
            currentDate = calendar.date(byAdding: .day, value: 1, to: currentDate)!
        }
        
        return days
    }
    
    private func hasEvents(on date: Date) -> Bool {
        return calendarVM.events.contains { calendar.isDate($0.date, inSameDayAs: date) }
    }
    
    private func getEvents(on date: Date) -> [CalendarEventModel] {
        return calendarVM.events.filter { calendar.isDate($0.date, inSameDayAs: date) }
    }
    
    private func eventTimeString(from date: Date) -> String? {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: date)
    }
}

// MARK: - Calendar Day Cell
struct CalendarDayCell: View {
    let date: Date
    let isToday: Bool
    let isSelected: Bool
    let hasEvents: Bool
    let events: [CalendarEventModel]
    
    private let calendar = Calendar.current
    
    var body: some View {
        VStack(spacing: 4) {
            Text("\(calendar.component(.day, from: date))")
                .font(.system(size: 16, weight: isToday ? .bold : .regular))
                .foregroundColor(textColor)
                .frame(width: 36, height: 36)
                .background(backgroundColor)
                .clipShape(Circle())
            
            if hasEvents {
                HStack(spacing: 2) {
                    ForEach(events.prefix(3), id: \.id) { event in
                        Circle()
                            .fill(event.category.color)
                            .frame(width: 4, height: 4)
                    }
                }
                .frame(height: 6)
            } else {
                Spacer().frame(height: 6)
            }
        }
        .frame(height: 50)
    }
    
    private var textColor: Color {
        if isSelected {
            return .white
        } else if isToday {
            return AppColors.primary
        } else {
            return AppColors.textPrimary
        }
    }
    
    private var backgroundColor: Color {
        if isSelected {
            return AppColors.primary
        } else if isToday {
            return AppColors.primary.opacity(0.1)
        } else {
            return Color.clear
        }
    }
}

// MARK: - Event Card
struct EventCard: View {
    let event: CalendarEventModel
    
    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter
    }()
    
    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(event.category.color.opacity(0.1))
                    .frame(width: 44, height: 44)
                
                Image(systemName: event.category.icon)
                    .font(.system(size: 18))
                    .foregroundColor(event.category.color)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(event.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(AppColors.textPrimary)
                
                if let location = event.location {
                    Text(location)
                        .font(.system(size: 12))
                        .foregroundColor(AppColors.textSecondary)
                }
            }
            
            Spacer()
            
            Text(dateFormatter.string(from: event.date))
                .font(.system(size: 12))
                .foregroundColor(AppColors.textLight)
        }
        .padding(12)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.04), radius: 4, y: 2)
    }
}
