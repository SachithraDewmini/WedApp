//
//
//  WedPlan
//
//  Created by COBSCCOMP242P-057 on 2026-04-04.
//

//
//  NotificationsSettingsView.swift
//  WedPlan
//

import SwiftUI
import UserNotifications

struct NotificationsSettingsView: View {
    @State private var isPushEnabled = false
    @State private var isEmailEnabled = false
    @State private var reminderDays = 7
    @State private var showingPermissionAlert = false
    
    var body: some View {
        List {
            Section {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Push Notifications")
                            .font(.system(size: 16, weight: .medium))
                        Text("Receive updates on your device")
                            .font(.system(size: 12))
                            .foregroundColor(AppColors.textSecondary)
                    }
                    Spacer()
                    Toggle("", isOn: $isPushEnabled)
                        .toggleStyle(SwitchToggleStyle(tint: AppColors.primary))
                        .onChange(of: isPushEnabled) { _, newValue in
                            if newValue {
                                requestNotificationPermission()
                            }
                        }
                }
                .padding(.vertical, 4)
                
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Email Notifications")
                            .font(.system(size: 16, weight: .medium))
                        Text("Get updates via email")
                            .font(.system(size: 12))
                            .foregroundColor(AppColors.textSecondary)
                    }
                    Spacer()
                    Toggle("", isOn: $isEmailEnabled)
                        .toggleStyle(SwitchToggleStyle(tint: AppColors.primary))
                }
                .padding(.vertical, 4)
            } header: {
                Text("NOTIFICATION PREFERENCES")
                    .font(.system(size: 12, weight: .semibold))
            }
            
            Section {
                Picker("Reminder Before Event", selection: $reminderDays) {
                    Text("1 day before").tag(1)
                    Text("3 days before").tag(3)
                    Text("1 week before").tag(7)
                    Text("2 weeks before").tag(14)
                }
                .pickerStyle(.menu)
            } header: {
                Text("REMINDER SETTINGS")
                    .font(.system(size: 12, weight: .semibold))
            }
            
            Section {
                Button(action: sendTestNotification) {
                    HStack {
                        Spacer()
                        Text("Send Local Notification (5s)")
                            .foregroundColor(AppColors.primary)
                        Spacer()
                    }
                }
            } header: {
                Text("TEST NOTIFICATIONS")
                    .font(.system(size: 12, weight: .semibold))
            } footer: {
                VStack(alignment: .leading, spacing: 8) {
                    Text("To see a real 'Push Notification' like WhatsApp:")
                        .font(.system(size: 11, weight: .bold))
                    Text("1. Lock the Simulator (Cmd + L)")
                    Text("2. Run the './send_push.sh' script in your terminal")
                }
                .padding(.top, 8)
            }
        }
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            loadSettings()
        }
        .alert("Notification Permission", isPresented: $showingPermissionAlert) {
            Button("Settings", action: openSettings)
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Please enable notifications in Settings to receive updates")
        }
    }
    
    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
            DispatchQueue.main.async {
                if !granted {
                    isPushEnabled = false
                    showingPermissionAlert = true
                } else {
                    UserDefaults.standard.set(true, forKey: "pushNotifications")
                }
            }
        }
    }
    
    private func sendTestNotification() {
        let content = UNMutableNotificationContent()
        content.title = "WedPlan Reminder"
        content.body = "Don't forget to check your wedding checklist!"
        content.sound = .default
        
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)
        
        UNUserNotificationCenter.current().add(request)
    }
    
    private func loadSettings() {
        isPushEnabled = UserDefaults.standard.bool(forKey: "pushNotifications")
        isEmailEnabled = UserDefaults.standard.bool(forKey: "emailNotifications")
        reminderDays = UserDefaults.standard.integer(forKey: "reminderDays")
        if reminderDays == 0 { reminderDays = 7 }
    }
    
    private func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}
