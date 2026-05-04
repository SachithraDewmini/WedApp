//
//  EventReminderView.swift
//  WedPlan
//

import SwiftUI
import EventKit
import FirebaseAuth

struct EventReminderView: View {
    @ObservedObject var calendarVM: CalendarViewModel
    @EnvironmentObject var weddingVM: WeddingViewModel
    @State private var reminderTime = 60
    @State private var isSyncing = false
    @State private var syncMessage = ""
    @State private var showAlert = false
    @State private var savedReminders: Set<String> = []
    @State private var upcomingEvents: [CalendarEventModel] = []
    @State private var isLoading = true
    
    var body: some View {
        List {
            Section {
                Picker("Reminder Time", selection: $reminderTime) {
                    Text("At time of event").tag(0)
                    Text("15 minutes before").tag(15)
                    Text("30 minutes before").tag(30)
                    Text("1 hour before").tag(60)
                    Text("2 hours before").tag(120)
                    Text("1 day before").tag(1440)
                }
                .pickerStyle(.menu)
                .onChange(of: reminderTime) { oldValue, newValue in
                    UserDefaults.standard.set(newValue, forKey: "reminderTimePreference")
                }
                
                Button(action: syncAllRemindersToCalendar) {
                    HStack {
                        if isSyncing {
                            ProgressView()
                                .scaleEffect(0.8)
                                .tint(.white)
                        } else {
                            Image(systemName: "bell.badge.fill")
                            Text("Sync All Reminders to Calendar")
                                .font(.system(size: 15, weight: .semibold))
                        }
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(isSyncing ? AppColors.primary.opacity(0.6) : AppColors.primary)
                    .cornerRadius(10)
                }
                .disabled(isSyncing)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            } header: {
                Text("DEFAULT REMINDER")
                    .font(.system(size: 12, weight: .semibold))
            } footer: {
                Text("Tap to sync all reminders to your iOS Calendar")
                    .font(.system(size: 11))
            }
            
            Section {
                if isLoading {
                    HStack {
                        Spacer()
                        ProgressView()
                        Spacer()
                    }
                    .padding()
                } else if upcomingEvents.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "bell.slash.fill")
                            .font(.system(size: 40))
                            .foregroundColor(AppColors.inputBorder)
                        Text("No upcoming events")
                            .font(.system(size: 14))
                            .foregroundColor(AppColors.textSecondary)
                        Text("Add events to your calendar to set reminders")
                            .font(.system(size: 12))
                            .foregroundColor(AppColors.textLight)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 30)
                } else {
                    ForEach(upcomingEvents) { event in
                        EventReminderRow(
                            event: event,
                            reminderTime: reminderTime,
                            isReminderSet: savedReminders.contains(event.id),
                            onToggle: { isSet in
                                if isSet {
                                    addReminder(for: event)
                                } else {
                                    removeReminder(for: event)
                                }
                            }
                        )
                    }
                }
            } header: {
                Text("UPCOMING EVENTS")
                    .font(.system(size: 12, weight: .semibold))
            }
            
            Section {
                Button(action: openCalendarSettings) {
                    HStack {
                        Spacer()
                        Text("Open Calendar Settings")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.blue)
                        Spacer()
                    }
                }
            } footer: {
                Text("If reminders don't appear, please grant calendar permissions in Settings")
            }
        }
        .navigationTitle("Event Reminders")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            loadUpcomingEvents()
            loadSavedReminders()
            loadReminderTimePreference()
        }
        .alert("Calendar Sync", isPresented: $showAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(syncMessage)
        }
    }
    
    private func loadUpcomingEvents() {
        isLoading = true
        
        // Get current date
        let currentDate = Date()
        
        // Filter events that are in the future
        let futureEvents = calendarVM.events.filter { $0.date > currentDate }
        
        // Sort by date
        upcomingEvents = futureEvents.sorted { $0.date < $1.date }
        
        print("📅 Loaded \(upcomingEvents.count) upcoming events for reminders")
        for event in upcomingEvents {
            print("   ✅ \(event.title) - \(event.date)")
        }
        
        isLoading = false
    }
    
    private func loadSavedReminders() {
        if let saved = UserDefaults.standard.array(forKey: "savedReminders") as? [String] {
            savedReminders = Set(saved)
        }
    }
    
    private func loadReminderTimePreference() {
        let saved = UserDefaults.standard.integer(forKey: "reminderTimePreference")
        if saved > 0 {
            reminderTime = saved
        }
    }
    
    private func addReminder(for event: CalendarEventModel) {
        Task {
            await MainActor.run { isSyncing = true }
            
            let eventStore = EKEventStore()
            
            let granted: Bool
            if #available(iOS 17.0, *) {
                granted = await withCheckedContinuation { continuation in
                    eventStore.requestFullAccessToReminders { granted, error in
                        continuation.resume(returning: granted)
                    }
                }
            } else {
                granted = await withCheckedContinuation { continuation in
                    eventStore.requestAccess(to: .reminder) { granted, error in
                        continuation.resume(returning: granted)
                    }
                }
            }
            
            guard granted else {
                await MainActor.run {
                    syncMessage = "Please grant calendar permissions in Settings"
                    showAlert = true
                    isSyncing = false
                }
                return
            }
            
            let reminder = EKReminder(eventStore: eventStore)
            reminder.title = event.title
            reminder.notes = event.notes
            reminder.calendar = eventStore.defaultCalendarForNewReminders()
            
            let dueDateComponents = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: event.date)
            reminder.dueDateComponents = dueDateComponents
            
            if reminderTime > 0 {
                let alarm = EKAlarm(relativeOffset: -Double(reminderTime * 60))
                reminder.alarms = [alarm]
            }
            
            do {
                try eventStore.save(reminder, commit: true)
                savedReminders.insert(event.id)
                UserDefaults.standard.set(Array(savedReminders), forKey: "savedReminders")
                
                await MainActor.run {
                    syncMessage = "✅ Reminder added: \(event.title)"
                    showAlert = true
                    isSyncing = false
                }
            } catch {
                await MainActor.run {
                    syncMessage = "❌ Failed to add reminder: \(error.localizedDescription)"
                    showAlert = true
                    isSyncing = false
                }
            }
        }
    }
    
    private func removeReminder(for event: CalendarEventModel) {
        savedReminders.remove(event.id)
        UserDefaults.standard.set(Array(savedReminders), forKey: "savedReminders")
        
        syncMessage = "✅ Reminder removed: \(event.title)"
        showAlert = true
    }
    
    private func syncAllRemindersToCalendar() {
        Task {
            await MainActor.run { isSyncing = true }
            
            let eventStore = EKEventStore()
            
            let granted: Bool
            if #available(iOS 17.0, *) {
                granted = await withCheckedContinuation { continuation in
                    eventStore.requestFullAccessToReminders { granted, error in
                        continuation.resume(returning: granted)
                    }
                }
            } else {
                granted = await withCheckedContinuation { continuation in
                    eventStore.requestAccess(to: .reminder) { granted, error in
                        continuation.resume(returning: granted)
                    }
                }
            }
            
            guard granted else {
                await MainActor.run {
                    syncMessage = "Please grant calendar permissions in Settings"
                    showAlert = true
                    isSyncing = false
                }
                return
            }
            
            var successCount = 0
            var newSavedReminders: Set<String> = []
            
            for event in upcomingEvents {
                let reminder = EKReminder(eventStore: eventStore)
                reminder.title = event.title
                reminder.notes = event.notes
                reminder.calendar = eventStore.defaultCalendarForNewReminders()
                
                let dueDateComponents = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: event.date)
                reminder.dueDateComponents = dueDateComponents
                
                if reminderTime > 0 {
                    let alarm = EKAlarm(relativeOffset: -Double(reminderTime * 60))
                    reminder.alarms = [alarm]
                }
                
                do {
                    try eventStore.save(reminder, commit: true)
                    successCount += 1
                    newSavedReminders.insert(event.id)
                    print("✅ Reminder added for: \(event.title)")
                } catch {
                    print("❌ Failed to add reminder for \(event.title): \(error)")
                }
            }
            
            savedReminders = newSavedReminders
            UserDefaults.standard.set(Array(savedReminders), forKey: "savedReminders")
            
            await MainActor.run {
                syncMessage = "✅ Successfully synced \(successCount) of \(upcomingEvents.count) reminders"
                showAlert = true
                isSyncing = false
            }
        }
    }
    
    private func openCalendarSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}

// MARK: - Event Reminder Row
struct EventReminderRow: View {
    let event: CalendarEventModel
    let reminderTime: Int
    let isReminderSet: Bool
    let onToggle: (Bool) -> Void
    @State private var localIsReminderSet: Bool
    
    init(event: CalendarEventModel, reminderTime: Int, isReminderSet: Bool, onToggle: @escaping (Bool) -> Void) {
        self.event = event
        self.reminderTime = reminderTime
        self.isReminderSet = isReminderSet
        self.onToggle = onToggle
        _localIsReminderSet = State(initialValue: isReminderSet)
    }
    
    var body: some View {
        HStack {
            Image(systemName: event.category.icon)
                .foregroundColor(event.category.color)
                .frame(width: 32)
                .font(.system(size: 20))
            
            VStack(alignment: .leading, spacing: 4) {
                Text(event.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(AppColors.textPrimary)
                
                Text(formatDate(event.date))
                    .font(.system(size: 12))
                    .foregroundColor(AppColors.textSecondary)
                
                if reminderTime > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "bell.fill")
                            .font(.system(size: 10))
                            .foregroundColor(AppColors.primary)
                        Text("Reminder: \(formatReminderTime(reminderTime))")
                            .font(.system(size: 10))
                            .foregroundColor(AppColors.primary)
                    }
                }
            }
            
            Spacer()
            
            Button(action: {
                localIsReminderSet.toggle()
                onToggle(localIsReminderSet)
            }) {
                Image(systemName: localIsReminderSet ? "bell.ring.fill" : "bell")
                    .font(.system(size: 22))
                    .foregroundColor(localIsReminderSet ? AppColors.primary : AppColors.textLight)
            }
        }
        .padding(.vertical, 8)
        .onChange(of: isReminderSet) { oldValue, newValue in
            localIsReminderSet = newValue
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMM d, yyyy 'at' h:mm a"
        return formatter.string(from: date)
    }
    
    private func formatReminderTime(_ minutes: Int) -> String {
        if minutes >= 1440 {
            return "1 day before"
        } else if minutes >= 60 {
            let hours = minutes / 60
            return "\(hours) hour\(hours > 1 ? "s" : "") before"
        } else if minutes > 0 {
            return "\(minutes) minute\(minutes > 1 ? "s" : "") before"
        } else {
            return "At time of event"
        }
    }
}
