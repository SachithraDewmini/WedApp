//
//  CalendarService.swift
//  WedPlan
//
//  FIXED:
//  1. All eventStore.save() calls now use commit: true
//  2. Added saveEventToCalendar() for single-event save (called from AddEventView)
//  3. Added deleteEventFromCalendar() for cleanup on delete
//  4. Batch sync uses commit: false per event then one commit() at the end
//

import Foundation
import EventKit
import UIKit

final class CalendarService {
    static let shared = CalendarService()
    private init() {}

    private let eventStore = EKEventStore()
    private let calendarTitle = "WedPlan Events"

    // MARK: - Request Calendar Access
    func requestAccess() async -> Bool {
        let status = EKEventStore.authorizationStatus(for: .event)
        print("📅 Calendar status: \(status.rawValue)")

        switch status {
        case .fullAccess, .writeOnly:
            return true

        case .notDetermined:
            do {
                if #available(iOS 17.0, *) {
                    return try await eventStore.requestFullAccessToEvents()
                } else {
                    return try await eventStore.requestAccess(to: .event)
                }
            } catch {
                print("❌ requestAccess error: \(error)")
                return false
            }

        case .denied, .restricted:
            print("❌ Calendar denied/restricted")
            return false

        @unknown default:
            return false
        }
    }

    // MARK: - Get or Create WedPlan Calendar
    private func getOrCreateCalendar() -> EKCalendar? {
        eventStore.refreshSourcesIfNecessary()

        if let existing = eventStore.calendars(for: .event)
            .first(where: { $0.title == calendarTitle }) {
            return existing
        }

        let calendar = EKCalendar(for: .event, eventStore: eventStore)
        calendar.title = calendarTitle
        calendar.cgColor = UIColor(red: 0.71, green: 0.0, blue: 0.16, alpha: 1.0).cgColor

        // Prefer iCloud source so events sync across devices
        if let icloud = eventStore.sources.first(where: {
            $0.sourceType == .calDAV && $0.title.lowercased().contains("icloud")
        }) {
            calendar.source = icloud
        } else if let def = eventStore.defaultCalendarForNewEvents?.source {
            calendar.source = def
        } else if let local = eventStore.sources.first(where: { $0.sourceType == .local }) {
            calendar.source = local
        } else {
            print("❌ No calendar source available")
            return nil
        }

        do {
            try eventStore.saveCalendar(calendar, commit: true) // ✅ commit required
            print("✅ Created WedPlan calendar")
            return calendar
        } catch {
            print("❌ saveCalendar error: \(error)")
            return nil
        }
    }

    // MARK: - Save ONE Event to iOS Calendar
    /// Called from AddEventView right after saving to Firestore.
    /// Returns the ekEventIdentifier so it can be stored in Firestore.
    func saveEventToCalendar(_ event: CalendarEventModel) async -> String? {
        guard await requestAccess() else {
            print("❌ saveEventToCalendar: no access")
            return nil
        }
        guard let calendar = getOrCreateCalendar() else {
            print("❌ saveEventToCalendar: no calendar")
            return nil
        }

        // Remove old EK event if re-syncing
        if let oldId = event.ekEventIdentifier, !oldId.isEmpty,
           let old = eventStore.event(withIdentifier: oldId) {
            try? eventStore.remove(old, span: .thisEvent, commit: true)
        }

        let ekEvent = EKEvent(eventStore: eventStore)
        ekEvent.title     = event.title
        ekEvent.startDate = event.date
        ekEvent.endDate   = event.date.addingTimeInterval(3600)
        ekEvent.notes     = buildNotes(event)
        ekEvent.location  = event.location
        ekEvent.calendar  = calendar

        if let mins = event.reminderMinutes, mins > 0 {
            ekEvent.addAlarm(EKAlarm(relativeOffset: -Double(mins * 60)))
        }

        do {
            // ✅ commit: true — writes to the calendar database immediately
            try eventStore.save(ekEvent, span: .thisEvent, commit: true)
            print("✅ iOS Calendar event saved: '\(event.title)' id=\(ekEvent.eventIdentifier ?? "nil")")
            return ekEvent.eventIdentifier
        } catch {
            print("❌ iOS Calendar save failed: \(error.localizedDescription)")
            return nil
        }
    }

    // MARK: - Batch Sync (used by CalendarSyncView)
    func syncFirebaseEventsToCalendar(events: [CalendarEventModel]) async -> (successCount: Int, totalCount: Int) {
        print("📅 Batch syncing \(events.count) events...")

        guard await requestAccess() else { return (0, events.count) }
        guard let calendar = getOrCreateCalendar() else { return (0, events.count) }

        var successCount = 0

        for event in events {
            // Remove duplicate if exists
            if let oldId = event.ekEventIdentifier, !oldId.isEmpty,
               let old = eventStore.event(withIdentifier: oldId) {
                try? eventStore.remove(old, span: .thisEvent, commit: false)
            }

            let ekEvent = EKEvent(eventStore: eventStore)
            ekEvent.title     = event.title
            ekEvent.startDate = event.date
            ekEvent.endDate   = event.date.addingTimeInterval(3600)
            ekEvent.notes     = buildNotes(event)
            ekEvent.location  = event.location
            ekEvent.calendar  = calendar

            if let mins = event.reminderMinutes, mins > 0 {
                ekEvent.addAlarm(EKAlarm(relativeOffset: -Double(mins * 60)))
            }

            do {
                // commit: false — queue up changes, commit once at the end
                try eventStore.save(ekEvent, span: .thisEvent, commit: false)
                successCount += 1
            } catch {
                print("❌ Failed to queue '\(event.title)': \(error.localizedDescription)")
            }
        }

        // ✅ Single commit writes ALL queued events to disk at once
        do {
            try eventStore.commit()
            print("✅ Batch committed \(successCount)/\(events.count) events")
        } catch {
            print("❌ Batch commit failed: \(error.localizedDescription)")
            return (0, events.count)
        }

        return (successCount, events.count)
    }

    // MARK: - Delete from iOS Calendar
    func deleteEventFromCalendar(ekEventIdentifier: String) {
        guard !ekEventIdentifier.isEmpty,
              let event = eventStore.event(withIdentifier: ekEventIdentifier) else { return }
        do {
            try eventStore.remove(event, span: .thisEvent, commit: true) // ✅ commit: true
            print("🗑 Deleted EK event \(ekEventIdentifier)")
        } catch {
            print("❌ Delete EK event failed: \(error.localizedDescription)")
        }
    }

    // MARK: - Quick Test
    func quickTest() async -> Bool {
        guard await requestAccess() else { return false }
        guard let calendar = getOrCreateCalendar() else { return false }

        let event = EKEvent(eventStore: eventStore)
        event.title     = "🧪 WedPlan Test Event"
        event.startDate = Date().addingTimeInterval(60)
        event.endDate   = Date().addingTimeInterval(3660)
        event.calendar  = calendar

        do {
            try eventStore.save(event, span: .thisEvent, commit: true) // ✅ commit: true
            print("✅ Test event saved — check Calendar app")
            return true
        } catch {
            print("❌ Test failed: \(error)")
            return false
        }
    }

    // MARK: - Helpers
    func isCalendarAccessGranted() -> Bool {
        let s = EKEventStore.authorizationStatus(for: .event)
        return s == .fullAccess || s == .writeOnly
    }

    func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }

    private func buildNotes(_ event: CalendarEventModel) -> String {
        var parts = ["[WedPlan] \(event.category.rawValue)"]
        if let n = event.notes, !n.isEmpty { parts.append(n) }
        return parts.joined(separator: "\n")
    }
}
