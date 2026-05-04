//
//  AddEventView.swift
//  WedPlan
//
//  FIXED: saveEvent() now calls CalendarService.shared.saveEventToCalendar()
//         when the toggle is ON, and writes the ekEventIdentifier back to Firestore.
//

import SwiftUI
import FirebaseAuth
import FirebaseFirestore
import CoreLocation
import MapKit

struct AddEventView: View {
    let weddingId: String
    @ObservedObject var calendarVM: CalendarViewModel
    @Environment(\.dismiss) var dismiss

    @State private var title = ""
    @State private var selectedCategory: CalendarEventModel.EventCategory = .fitting
    @State private var date = Date()
    @State private var time = Date()
    @State private var location = ""
    @State private var locationCoordinate: CLLocationCoordinate2D?
    @State private var notes = ""
    @State private var addToiOSCalendar = true   // default ON
    @State private var reminderMinutes: Int = 0
    @State private var showLocationPicker = false
    @State private var isSaving = false
    @State private var saveError: String? = nil

    private let reminderOptions = [
        (0,    "None"),
        (15,   "15 minutes before"),
        (30,   "30 minutes before"),
        (60,   "1 hour before"),
        (120,  "2 hours before"),
        (1440, "1 day before")
    ]

    var body: some View {
        NavigationView {
            Form {

                Section {
                    TextField("Event title", text: $title)
                        .font(.system(size: 16))
                }

                Section {
                    categoryPicker
                } header: {
                    Text("Category")
                }

                Section {
                    DatePicker("Due Date", selection: $date, displayedComponents: .date)
                    DatePicker("Time",     selection: $time, displayedComponents: .hourAndMinute)
                }

                Section {
                    Button(action: { showLocationPicker = true }) {
                        HStack {
                            Image(systemName: "map.fill")
                                .foregroundColor(AppColors.primary)
                            Text(location.isEmpty ? "Select Location on Map" : location)
                                .foregroundColor(location.isEmpty ? AppColors.textSecondary : AppColors.textPrimary)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 14))
                                .foregroundColor(AppColors.textLight)
                        }
                    }

                    if !location.isEmpty && locationCoordinate != nil {
                        HStack {
                            Image(systemName: "location.fill").foregroundColor(.green)
                            Text("Location selected").font(.system(size: 12)).foregroundColor(.green)
                            Spacer()
                            Button(action: { location = ""; locationCoordinate = nil }) {
                                Image(systemName: "xmark.circle.fill").foregroundColor(.gray)
                            }
                        }
                        .padding(.top, 4)
                    }
                } header: {
                    Text("Location")
                }

                Section {
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                        .font(.system(size: 14))
                }

                // ── iOS Calendar Sync Toggle ──────────────────────────────
                Section {
                    Toggle(isOn: $addToiOSCalendar) {
                        HStack {
                            Image(systemName: "calendar.badge.plus").foregroundColor(.blue)
                            Text("Add to iOS Calendar").font(.system(size: 15))
                        }
                    }
                    .tint(AppColors.primary)

                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: addToiOSCalendar ? "checkmark.circle.fill" : "info.circle")
                            .foregroundColor(addToiOSCalendar ? .green : .secondary)
                            .font(.system(size: 13))
                        Text(addToiOSCalendar
                             ? "This event will be saved to your iPhone Calendar app."
                             : "Toggle ON to save this event to the iPhone Calendar app.")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                } header: {
                    Text("Sync Options")
                }

                Section {
                    Picker("Set reminder", selection: $reminderMinutes) {
                        ForEach(reminderOptions, id: \.0) { option in
                            Text(option.1).tag(option.0)
                        }
                    }
                    .pickerStyle(.menu)
                }

                if let error = saveError {
                    Section {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill").foregroundColor(.orange)
                            Text(error).font(.system(size: 13)).foregroundColor(.orange)
                        }
                    }
                }

                Section {
                    saveButton
                }
            }
            .navigationTitle("New Event")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }.foregroundColor(AppColors.primary)
                }
            }
            .sheet(isPresented: $showLocationPicker) {
                EventLocationPickerView(
                    selectedLocation: $location,
                    selectedCoordinate: $locationCoordinate
                )
            }
        }
    }

    // MARK: - Category Picker
    @ViewBuilder
    private var categoryPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(CalendarEventModel.EventCategory.allCases, id: \.self) { category in
                    EventCategoryChip(
                        title: category.rawValue,
                        icon: category.icon,
                        isSelected: selectedCategory == category,
                        color: category.color
                    ) {
                        selectedCategory = category
                    }
                }
            }
            .padding(.vertical, 8)
        }
    }

    // MARK: - Save Button
    @ViewBuilder
    private var saveButton: some View {
        Button(action: saveEvent) {
            HStack {
                if isSaving {
                    ProgressView().tint(.white).scaleEffect(0.9)
                }
                Text(isSaving ? "Saving..." : "Save Event")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background((title.isEmpty || isSaving) ? AppColors.primary.opacity(0.5) : AppColors.primary)
            .cornerRadius(12)
        }
        .disabled(title.isEmpty || isSaving)
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.clear)
    }

    // MARK: - Save Logic
    private func saveEvent() {
        guard let userId = Auth.auth().currentUser?.uid else { return }
        saveError = nil
        isSaving = true

        let combinedDate = mergeDateTime(date: date, time: time)

        let geoPoint: GeoPoint? = locationCoordinate.map {
            GeoPoint(latitude: $0.latitude, longitude: $0.longitude)
        }

        let eventId = UUID().uuidString

        let event = CalendarEventModel(
            id: eventId,
            userId: userId,
            weddingId: weddingId,
            title: title,
            category: selectedCategory,
            date: combinedDate,
            location: location.isEmpty ? nil : location,
            locationCoordinate: geoPoint,
            notes: notes.isEmpty ? nil : notes,
            reminderMinutes: reminderMinutes == 0 ? nil : reminderMinutes,
            isSyncedToiOS: false,
            ekEventIdentifier: nil,
            createdAt: Date(),
            updatedAt: Date()
        )

        Task {
            // STEP 1 — Save to Firestore
            await calendarVM.addEvent(event)
            print("✅ Saved to Firestore: \(event.title)")

            // STEP 2 — Save to iOS Calendar if toggle is ON
            if addToiOSCalendar {
                let service = CalendarService.shared
                let granted = await service.requestAccess()

                if granted {
                    // ✅ THE KEY MISSING CALL — actually saves to iOS Calendar
                    let ekIdentifier = await service.saveEventToCalendar(event)

                    if let identifier = ekIdentifier, !identifier.isEmpty {
                        // STEP 3 — Write ekEventIdentifier back to Firestore
                        let db = Firestore.firestore()
                        do {
                            try await db.collection("calendarEvents").document(eventId).updateData([
                                "ekEventIdentifier": identifier,
                                "isSyncedToiOS": true,
                                "updatedAt": FieldValue.serverTimestamp()
                            ])
                            print("✅ ekEventIdentifier saved to Firestore: \(identifier)")
                        } catch {
                            print("❌ Failed to update Firestore with EK identifier: \(error)")
                        }
                    } else {
                        await MainActor.run {
                            saveError = "Event saved, but couldn't add to iOS Calendar.\nCheck: Settings > Privacy > Calendars > WedPlan = ON"
                        }
                    }
                } else {
                    await MainActor.run {
                        saveError = "Calendar permission denied.\nCheck: Settings > Privacy > Calendars > WedPlan = ON"
                    }
                }
            }

            await MainActor.run {
                isSaving = false
                dismiss()
            }
        }
    }

    // MARK: - Merge date day + time hour/minute
    private func mergeDateTime(date: Date, time: Date) -> Date {
        var cal = Calendar.current
        cal.timeZone = TimeZone.current
        let d = cal.dateComponents([.year, .month, .day], from: date)
        let t = cal.dateComponents([.hour, .minute], from: time)
        var merged = DateComponents()
        merged.year   = d.year
        merged.month  = d.month
        merged.day    = d.day
        merged.hour   = t.hour
        merged.minute = t.minute
        merged.second = 0
        merged.timeZone = TimeZone.current
        return cal.date(from: merged) ?? date
    }
}
