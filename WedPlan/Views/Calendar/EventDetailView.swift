//
//  EventDetailView.swift
//  WedPlan
//

import SwiftUI
import EventKit
import MapKit
import FirebaseFirestore

struct EventDetailView: View {
    let event: CalendarEventModel
    @ObservedObject var calendarVM: CalendarViewModel
    @Environment(\.dismiss) var dismiss
    @State private var showingDeleteAlert = false
    @State private var showingEditSheet = false
    @State private var isSyncing = false
    @State private var showFullMap = false
    @State private var locationCoordinate: CLLocationCoordinate2D?
    @State private var isLoadingLocation = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    categoryHeader
                    eventDetailsCard
                    
                    if let location = event.location {
                        locationCard(location: location)
                    }
                    
                    if let notes = event.notes {
                        notesCard(notes: notes)
                    }
                    
                    syncStatusCard
                    deleteButton
                }
                .padding(24)
            }
            .background(AppColors.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(AppColors.primary)
                }
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { showingEditSheet = true }) {
                        Text("Edit")
                            .foregroundColor(AppColors.primary)
                    }
                }
            }
            .alert("Delete Event", isPresented: $showingDeleteAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Delete", role: .destructive) {
                    Task {
                        await calendarVM.deleteEvent(eventId: event.id, weddingId: event.weddingId)
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showingEditSheet) {
                EditEventView(event: event, calendarVM: calendarVM)
            }
            .sheet(isPresented: $showFullMap) {
                if let coordinate = locationCoordinate {
                    EventFullMapView(
                        latitude: coordinate.latitude,
                        longitude: coordinate.longitude,
                        title: event.title,
                        address: event.location ?? ""
                    )
                }
            }
            .overlay {
                if isSyncing {
                    syncOverlay
                }
                if isLoadingLocation {
                    loadingOverlay
                }
            }
            .task {
                await loadLocationCoordinate()
            }
        }
    }
    
    private func loadLocationCoordinate() async {
        if let geoPoint = event.locationCoordinate {
            await MainActor.run {
                locationCoordinate = CLLocationCoordinate2D(
                    latitude: geoPoint.latitude,
                    longitude: geoPoint.longitude
                )
            }
            return
        }
        
        guard let location = event.location, !location.isEmpty else { return }
        
        await MainActor.run { isLoadingLocation = true }
        
        let searchRequest = MKLocalSearch.Request()
        searchRequest.naturalLanguageQuery = location
        let search = MKLocalSearch(request: searchRequest)
        
        do {
            let response = try await search.start()
            if let item = response.mapItems.first {
                await MainActor.run {
                    locationCoordinate = item.placemark.coordinate
                    isLoadingLocation = false
                }
            } else {
                await MainActor.run { isLoadingLocation = false }
            }
        } catch {
            await MainActor.run { isLoadingLocation = false }
        }
    }
    
    private var categoryHeader: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(event.category.color.opacity(0.1))
                    .frame(width: 70, height: 70)
                
                Image(systemName: event.category.icon)
                    .font(.system(size: 28))
                    .foregroundColor(event.category.color)
            }
            
            Text(event.title)
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(AppColors.textPrimary)
                .multilineTextAlignment(.center)
            
            Text(event.category.rawValue)
                .font(.system(size: 14))
                .foregroundColor(AppColors.textSecondary)
        }
        .padding(.top, 20)
    }
    
    private var eventDetailsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            dateRow
            Divider()
            timeRow
            if let reminder = event.reminderMinutes {
                Divider()
                reminderRow(reminder: reminder)
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.04), radius: 8, y: 2)
    }
    
    private var dateRow: some View {
        HStack {
            Image(systemName: "calendar")
                .frame(width: 24)
                .foregroundColor(AppColors.primary)
            Text(formatDate(event.date))
                .font(.system(size: 15))
        }
    }
    
    private var timeRow: some View {
        HStack {
            Image(systemName: "clock")
                .frame(width: 24)
                .foregroundColor(AppColors.primary)
            Text(formatTime(event.date))
                .font(.system(size: 15))
        }
    }
    
    private func reminderRow(reminder: Int) -> some View {
        HStack {
            Image(systemName: "bell.fill")
                .frame(width: 24)
                .foregroundColor(AppColors.primary)
            Text("Reminder: \(formatReminder(reminder))")
                .font(.system(size: 15))
        }
    }
    
    private func locationCard(location: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "location.fill")
                    .frame(width: 24)
                    .foregroundColor(AppColors.primary)
                Text(location)
                    .font(.system(size: 15))
                    .lineLimit(2)
            }
            
            if isLoadingLocation {
                HStack {
                    Spacer()
                    ProgressView()
                        .scaleEffect(0.8)
                    Text("Loading map...")
                        .font(.system(size: 12))
                        .foregroundColor(AppColors.textSecondary)
                    Spacer()
                }
                .padding(.vertical, 20)
            } else if let coordinate = locationCoordinate {
                Button(action: { showFullMap = true }) {
                    ZStack(alignment: .bottomTrailing) {
                        EventMiniMapView(
                            latitude: coordinate.latitude,
                            longitude: coordinate.longitude,
                            title: event.title
                        )
                        .frame(height: 160)
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(AppColors.inputBorder, lineWidth: 1)
                        )
                        
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(.system(size: 12))
                            .foregroundColor(.white)
                            .padding(8)
                            .background(Color.black.opacity(0.6))
                            .clipShape(Circle())
                            .padding(8)
                    }
                }
                .buttonStyle(PlainButtonStyle())
                
                Text("Tap map to view full screen")
                    .font(.system(size: 11))
                    .foregroundColor(AppColors.textLight)
                    .frame(maxWidth: .infinity, alignment: .center)
            } else {
                Button(action: {
                    openInMaps(location: location)
                }) {
                    Text("Open in Maps")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(AppColors.primary)
                        .cornerRadius(8)
                }
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.04), radius: 8, y: 2)
    }
    
    private func notesCard(notes: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "note.text")
                    .frame(width: 24)
                    .foregroundColor(AppColors.primary)
                Text("Notes")
                    .font(.system(size: 14, weight: .medium))
            }
            Text(notes)
                .font(.system(size: 14))
                .foregroundColor(AppColors.textSecondary)
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.04), radius: 8, y: 2)
    }
    
    private var syncStatusCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: event.isSyncedToiOS ? "checkmark.icloud.fill" : "icloud.slash")
                    .foregroundColor(event.isSyncedToiOS ? .green : .orange)
                    .frame(width: 24)
                Text(event.isSyncedToiOS ? "Synced to iOS Calendar" : "Not synced to iOS Calendar")
                    .font(.system(size: 14))
            }
            
            if !event.isSyncedToiOS {
                Button(action: syncToCalendar) {
                    Text("Sync to iOS Calendar")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(AppColors.primary)
                        .cornerRadius(10)
                }
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.04), radius: 8, y: 2)
    }
    
    private var deleteButton: some View {
        Button(action: { showingDeleteAlert = true }) {
            HStack {
                Image(systemName: "trash.fill")
                Text("Delete Event")
            }
            .font(.system(size: 16, weight: .medium))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(AppColors.error)
            .cornerRadius(16)
        }
        .padding(.top, 8)
    }
    
    private var syncOverlay: some View {
        Color.black.opacity(0.3)
            .ignoresSafeArea()
            .overlay {
                VStack(spacing: 16) {
                    ProgressView()
                        .scaleEffect(1.5)
                        .tint(.white)
                    Text("Syncing...")
                        .font(.system(size: 14))
                        .foregroundColor(.white)
                }
                .padding(24)
                .background(Color.black.opacity(0.75))
                .cornerRadius(16)
            }
    }
    
    private var loadingOverlay: some View {
        Color.black.opacity(0.3)
            .ignoresSafeArea()
            .overlay {
                VStack(spacing: 16) {
                    ProgressView()
                        .scaleEffect(1.5)
                        .tint(.white)
                    Text("Loading location...")
                        .font(.system(size: 14))
                        .foregroundColor(.white)
                }
                .padding(24)
                .background(Color.black.opacity(0.75))
                .cornerRadius(16)
            }
    }
    
    private func syncToCalendar() {
        isSyncing = true
        Task {
            var updatedEvent = event
            updatedEvent.isSyncedToiOS = true
            await calendarVM.updateEvent(updatedEvent)
            await MainActor.run { isSyncing = false }
        }
    }
    
    private func openInMaps(location: String) {
        let encodedAddress = location.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        if let url = URL(string: "http://maps.apple.com/?q=\(encodedAddress)") {
            UIApplication.shared.open(url)
        }
    }
    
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
    
    private func formatReminder(_ minutes: Int) -> String {
        if minutes >= 1440 {
            return "1 day before"
        } else if minutes >= 60 {
            let hours = minutes / 60
            return "\(hours) hour\(hours > 1 ? "s" : "") before"
        } else {
            return "\(minutes) minute\(minutes > 1 ? "s" : "") before"
        }
    }
}

// MARK: - Edit Event View
struct EditEventView: View {
    let event: CalendarEventModel
    @ObservedObject var calendarVM: CalendarViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var title: String
    @State private var selectedCategory: CalendarEventModel.EventCategory
    @State private var date: Date
    @State private var time: Date
    @State private var location: String
    @State private var locationCoordinate: CLLocationCoordinate2D?
    @State private var notes: String
    @State private var reminderMinutes: Int
    @State private var showLocationPicker = false
    
    private let reminderOptions = [(0, "None"), (15, "15 minutes before"), (30, "30 minutes before"), (60, "1 hour before"), (120, "2 hours before"), (1440, "1 day before")]
    
    init(event: CalendarEventModel, calendarVM: CalendarViewModel) {
        self.event = event
        self.calendarVM = calendarVM
        _title = State(initialValue: event.title)
        _selectedCategory = State(initialValue: event.category)
        _date = State(initialValue: event.date)
        _time = State(initialValue: event.date)
        _location = State(initialValue: event.location ?? "")
        _notes = State(initialValue: event.notes ?? "")
        _reminderMinutes = State(initialValue: event.reminderMinutes ?? 0)
        
        if let geoPoint = event.locationCoordinate {
            _locationCoordinate = State(initialValue: CLLocationCoordinate2D(
                latitude: geoPoint.latitude,
                longitude: geoPoint.longitude
            ))
        }
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section {
                    TextField("Event title", text: $title)
                }
                
                Section {
                    categoryPicker
                } header: {
                    Text("Category")
                }
                
                Section {
                    DatePicker("Due Date", selection: $date, displayedComponents: .date)
                    DatePicker("Time", selection: $time, displayedComponents: .hourAndMinute)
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
                            Image(systemName: "location.fill")
                                .foregroundColor(.green)
                            Text("Location selected")
                                .font(.system(size: 12))
                                .foregroundColor(.green)
                            Spacer()
                            Button(action: {
                                location = ""
                                locationCoordinate = nil
                            }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.gray)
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
                }
                
                Section {
                    Picker("Set reminder", selection: $reminderMinutes) {
                        ForEach(reminderOptions, id: \.0) { option in
                            Text(option.1).tag(option.0)
                        }
                    }
                    .pickerStyle(.menu)
                }
                
                Section {
                    saveButton
                }
            }
            .navigationTitle("Edit Event")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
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
    
    @ViewBuilder
    private var saveButton: some View {
        Button(action: saveEvent) {
            Text("Save Changes")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(title.isEmpty ? AppColors.primary.opacity(0.5) : AppColors.primary)
                .cornerRadius(12)
        }
        .disabled(title.isEmpty)
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.clear)
    }
    
    private func saveEvent() {
        let calendar = Calendar.current
        let combinedDate = calendar.date(
            bySettingHour: calendar.component(.hour, from: time),
            minute: calendar.component(.minute, from: time),
            second: 0,
            of: date
        ) ?? date
        
        let geoPoint: GeoPoint?
        if let coord = locationCoordinate {
            geoPoint = GeoPoint(latitude: coord.latitude, longitude: coord.longitude)
        } else {
            geoPoint = nil
        }
        
        var updatedEvent = event
        updatedEvent.title = title
        updatedEvent.category = selectedCategory
        updatedEvent.date = combinedDate
        updatedEvent.location = location.isEmpty ? nil : location
        updatedEvent.locationCoordinate = geoPoint
        updatedEvent.notes = notes.isEmpty ? nil : notes
        updatedEvent.reminderMinutes = reminderMinutes == 0 ? nil : reminderMinutes
        updatedEvent.updatedAt = Date()
        
        Task {
            await calendarVM.updateEvent(updatedEvent)
            dismiss()
        }
    }
}
