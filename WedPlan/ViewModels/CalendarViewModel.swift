//
//  CalendarViewModel.swift
//  WedPlan
//
//  FIXED: deleteEvent now removes from iOS Calendar using ekEventIdentifier.
//

import Foundation
import SwiftUI
import EventKit
import Combine
import FirebaseAuth
import FirebaseFirestore

@MainActor
class CalendarViewModel: ObservableObject {
    @Published var events: [CalendarEventModel] = []
    @Published var isLoading = false
    @Published var errorMessage = ""
    @Published var currentMonth = Date()
    @Published var wedding: WeddingModel?
    @Published var isCalendarAuthorized = false
    @Published var currentWeddingId: String = ""

    private let db = Firestore.firestore()
    private let calendarService = CalendarService.shared

    var eventsForCurrentMonth: [CalendarEventModel] {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.year, .month], from: currentMonth)
        let startOfMonth = calendar.date(from: components)!
        let endOfMonth = calendar.date(byAdding: DateComponents(month: 1, day: -1), to: startOfMonth)!
        return events.filter { $0.date >= startOfMonth && $0.date <= endOfMonth }
                     .sorted { $0.date < $1.date }
    }

    // MARK: - Load Events
    func loadEvents(weddingId: String) async {
        isLoading = true
        currentWeddingId = weddingId
        do {
            let snapshot = try await db.collection("calendarEvents")
                .whereField("weddingId", isEqualTo: weddingId)
                .getDocuments()
            events = snapshot.documents.compactMap {
                CalendarEventModel.fromFirestore(id: $0.documentID, data: $0.data())
            }
            print("📅 Loaded \(events.count) events")
            // Schedule notifications
            WeddingNotificationService.shared.scheduleCalendarReminders(events: events)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func loadEventsByUserId(userId: String) async {
        isLoading = true
        do {
            let snapshot = try await db.collection("calendarEvents")
                .whereField("userId", isEqualTo: userId)
                .getDocuments()
            events = snapshot.documents.compactMap {
                CalendarEventModel.fromFirestore(id: $0.documentID, data: $0.data())
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    // MARK: - Add Event
    func addEvent(_ event: CalendarEventModel) async {
        isLoading = true
        do {
            try await db.collection("calendarEvents").document(event.id).setData(event.toFirestore())
            await loadEvents(weddingId: event.weddingId)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    // MARK: - Update Event
    func updateEvent(_ event: CalendarEventModel) async {
        isLoading = true
        do {
            try await db.collection("calendarEvents").document(event.id).updateData(event.toFirestore())
            await loadEvents(weddingId: event.weddingId)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    // MARK: - Delete Event (also removes from iOS Calendar)
    func deleteEvent(eventId: String, weddingId: String) async {
        isLoading = true

        // ✅ Remove from iOS Calendar first
        if let event = events.first(where: { $0.id == eventId }),
           let ekId = event.ekEventIdentifier, !ekId.isEmpty {
            calendarService.deleteEventFromCalendar(ekEventIdentifier: ekId)
        }

        do {
            try await db.collection("calendarEvents").document(eventId).delete()
            await loadEvents(weddingId: weddingId)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    // MARK: - Calendar Sync Methods
    func syncFirebaseEventsToCalendar(events: [CalendarEventModel]) async -> (successCount: Int, totalCount: Int) {
        return await calendarService.syncFirebaseEventsToCalendar(events: events)
    }

    func requestCalendarAccess() async -> Bool {
        let granted = await calendarService.requestAccess()
        let status = EKEventStore.authorizationStatus(for: .event)
        isCalendarAuthorized = (status == .fullAccess || status == .writeOnly)
        return granted
    }

    func checkCalendarAuthorization() -> Bool {
        let status = EKEventStore.authorizationStatus(for: .event)
        isCalendarAuthorized = (status == .fullAccess || status == .writeOnly)
        return isCalendarAuthorized
    }

    func runCalendarTest() async -> Bool {
        return await calendarService.quickTest()
    }
}
