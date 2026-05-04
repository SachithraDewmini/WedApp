//
//  WeddingDayTimelineView.swift
//  WedPlan
//

import SwiftUI

struct WeddingDayTimelineView: View {
    @ObservedObject var weddingVM: WeddingViewModel
    @StateObject private var timelineVM = TimelineViewModel()
    @State private var showAddEvent = false
    @State private var showingCalendarAlert = false
    @State private var calendarAlertMessage = ""
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                if let wedding = weddingVM.wedding {
                    // Date Header
                    VStack(alignment: .leading, spacing: 8) {
                        Text(formatDate(wedding.weddingDate))
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(AppColors.textPrimary)
                        
                        Text(getWeekday(wedding.weddingDate))
                            .font(.system(size: 16))
                            .foregroundColor(AppColors.textSecondary)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    
                    if timelineVM.isLoading {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .padding()
                    } else if timelineVM.events.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "clock.badge.exclamationmark")
                                .font(.system(size: 40))
                                .foregroundColor(.gray)
                            Text("No timeline events added yet.")
                                .font(.system(size: 16))
                                .foregroundColor(.gray)
                            Text("Tap + to add your wedding day schedule")
                                .font(.system(size: 14))
                                .foregroundColor(.gray)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 40)
                    } else {
                        // Group events by category
                        let brideEvents = timelineVM.events.filter { $0.category == .bride }
                        let groomEvents = timelineVM.events.filter { $0.category == .groom }
                        let commonEvents = timelineVM.events.filter { $0.category == .common }
                        
                        // Bride Section
                        if !brideEvents.isEmpty {
                            TimelineSectionView(
                                title: "Bride's Schedule",
                                icon: "person.fill",
                                color: .pink,
                                events: brideEvents,
                                timelineVM: timelineVM
                            )
                        }
                        
                        // Groom Section
                        if !groomEvents.isEmpty {
                            TimelineSectionView(
                                title: "Groom's Schedule",
                                icon: "person.fill",
                                color: .blue,
                                events: groomEvents,
                                timelineVM: timelineVM
                            )
                        }
                        
                        // Common Section
                        if !commonEvents.isEmpty {
                            TimelineSectionView(
                                title: "Common / Both",
                                icon: "person.2.fill",
                                color: .purple,
                                events: commonEvents,
                                timelineVM: timelineVM
                            )
                        }
                    }
                    
                    // Save to Calendar Button
                    Button(action: { Task { await saveTimelineToCalendar() } }) {
                        HStack {
                            Image(systemName: "calendar.badge.plus")
                            Text("Save Timeline to Calendar")
                        }
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(AppColors.primary)
                        .cornerRadius(16)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    .padding(.bottom, 40)
                }
            }
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationTitle("Wedding Day Timeline")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    showAddEvent = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .foregroundColor(AppColors.primary)
                        .font(.system(size: 22))
                }
            }
        }
        .sheet(isPresented: $showAddEvent) {
            if let wedding = weddingVM.wedding {
                AddTimelineEventView(timelineVM: timelineVM, weddingId: wedding.id)
            }
        }
        .alert("Calendar Sync", isPresented: $showingCalendarAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(calendarAlertMessage)
        }
        .task {
            if let wedding = weddingVM.wedding {
                timelineVM.loadEvents(weddingId: wedding.id)
            }
        }
        // FIXED: iOS 17+ compatible onChange syntax
        .onChange(of: weddingVM.wedding?.id) { oldValue, newValue in
            if let id = newValue {
                timelineVM.loadEvents(weddingId: id)
            }
        }
    }
    
    // MARK: - Helper Functions
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMM d, yyyy"
        return formatter.string(from: date)
    }
    
    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: date)
    }
    
    private func getWeekday(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE"
        return formatter.string(from: date)
    }
    
    // MARK: - Save to Calendar (Fixed with proper error handling)
    private func saveTimelineToCalendar() async {
        let calendarService = CalendarService.shared
        let hasAccess = await calendarService.requestAccess()
        
        guard hasAccess else {
            await MainActor.run {
                calendarAlertMessage = "Please grant calendar access in Settings to save timeline events."
                showingCalendarAlert = true
            }
            return
        }
        
        var successCount = 0
        var failedEvents: [String] = []
        
        for event in timelineVM.events {
            // Create calendar event model
            let calendarEvent = CalendarEventModel(
                id: UUID().uuidString,
                userId: event.userId,
                weddingId: event.weddingId,
                title: event.title,
                category: .other,
                date: event.time,
                location: event.location,
                locationCoordinate: nil,
                notes: event.description,
                reminderMinutes: 60,
                isSyncedToiOS: false,
                ekEventIdentifier: nil,
                createdAt: Date(),
                updatedAt: Date()
            )
            
            let identifier = await calendarService.saveEventToCalendar(calendarEvent)
            if identifier != nil {
                successCount += 1
            } else {
                failedEvents.append(event.title)
            }
        }
        
        await MainActor.run {
            if successCount == timelineVM.events.count {
                calendarAlertMessage = "✅ All \(successCount) timeline events saved to your calendar!"
            } else {
                calendarAlertMessage = "✅ Saved \(successCount) of \(timelineVM.events.count) events.\nFailed: \(failedEvents.joined(separator: ", "))"
            }
            showingCalendarAlert = true
        }
    }
}

// MARK: - Timeline Section View (Extracted for cleaner code)
struct TimelineSectionView: View {
    let title: String
    let icon: String
    let color: Color
    let events: [TimelineEventModel]
    let timelineVM: TimelineViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(color)
                Text(title)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(AppColors.textPrimary)
            }
            .padding(.horizontal, 20)
            
            VStack(spacing: 0) {
                ForEach(Array(events.enumerated()), id: \.element.id) { index, event in
                    TimelineEventRowView(
                        time: formatTime(event.time),
                        title: event.title,
                        description: event.description,
                        location: event.location,
                        icon: event.icon
                    )
                    .contextMenu {
                        Button(role: .destructive) {
                            Task {
                                do {
                                    try await timelineVM.deleteEvent(event)
                                } catch {
                                    print("❌ Failed to delete event: \(error)")
                                }
                            }
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                    
                    if index < events.count - 1 {
                        Divider()
                            .padding(.leading, 116)
                    }
                }
            }
            .padding(.horizontal, 20)
            .background(Color.white)
            .cornerRadius(16)
            .shadow(color: Color.black.opacity(0.04), radius: 4, y: 2)
        }
        .padding(.bottom, 8)
    }
    
    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: date)
    }
}

// MARK: - Timeline Event Row View
struct TimelineEventRowView: View {
    let time: String
    let title: String
    let description: String
    let location: String
    let icon: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            // Time
            Text(time)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(AppColors.primary)
                .frame(width: 80, alignment: .leading)
            
            // Timeline Line with Circle
            ZStack {
                Rectangle()
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 2)
                    .frame(maxHeight: .infinity)
                
                Circle()
                    .fill(AppColors.primary)
                    .frame(width: 12, height: 12)
                    .overlay(
                        Circle()
                            .stroke(Color.white, lineWidth: 2)
                    )
            }
            .frame(width: 20)
            
            // Event Details
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: icon)
                        .font(.system(size: 14))
                        .foregroundColor(AppColors.primary)
                    Text(title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(AppColors.textPrimary)
                }
                
                Text(description)
                    .font(.system(size: 13))
                    .foregroundColor(AppColors.textSecondary)
                    .lineLimit(2)
                
                HStack(spacing: 4) {
                    Image(systemName: "location.fill")
                        .font(.system(size: 10))
                    Text(location)
                        .font(.system(size: 12))
                }
                .foregroundColor(AppColors.textLight)
            }
            
            Spacer()
        }
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}
