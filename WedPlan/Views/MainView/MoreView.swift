//
//  MoreView.swift
//  WedPlan
//

import SwiftUI
import LocalAuthentication
import EventKit

struct MoreView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var weddingVM: WeddingViewModel
    @EnvironmentObject var guestVM: GuestViewModel
    @StateObject private var calendarVM = CalendarViewModel()
    @State private var showingEditProfile = false
    @State private var showingAccessibility = false
    @State private var isFaceIDEnabled = false
    @State private var showingSignOutAlert = false
    
    var body: some View {
        NavigationView {
            List {
                // Profile Header
                Section {
                    if let user = authVM.currentUser {
                        VStack(spacing: 20) {
                            HStack(spacing: 16) {
                                // Avatar
                                ZStack {
                                    Circle()
                                        .fill(AppColors.primary.opacity(0.1))
                                        .frame(width: 70, height: 70)
                                    
                                    Text(getInitials("\(user.brideName) & \(user.groomName)"))
                                        .font(.system(size: 24, weight: .bold, design: .serif))
                                        .foregroundColor(AppColors.primary)
                                }
                                
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("\(user.brideName) & \(user.groomName)")
                                        .font(.system(size: 22, weight: .bold, design: .serif))
                                        .foregroundColor(AppColors.textPrimary)
                                    
                                    Button(action: { showingEditProfile = true }) {
                                        HStack(spacing: 4) {
                                            Text("Edit Profile")
                                                .font(.system(size: 13, weight: .medium))
                                            Image(systemName: "pencil.circle.fill")
                                                .font(.system(size: 14))
                                        }
                                        .foregroundColor(AppColors.primary)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 4)
                                        .background(AppColors.primary.opacity(0.1))
                                        .cornerRadius(20)
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                }
                                
                                Spacer()
                            }
                            .onTapGesture {
                                showingEditProfile = true
                            }
                            .accessibilityElement(children: .combine)
                            .accessibilityLabel("Profile: \(user.brideName) and \(user.groomName)")
                            .accessibilityHint("Double tap to edit your profile")
                            
                            // Stats Row
                            if let wedding = weddingVM.wedding {
                                HStack(spacing: 0) {
                                    StatBadge(
                                        value: "\(max(0, wedding.daysUntilWedding))",
                                        label: "days to go",
                                        color: AppColors.primary
                                    )
                                    
                                    Divider().frame(height: 30)
                                    
                                    StatBadge(
                                        value: "LKR \(Int(wedding.totalBudget / 1000).formatted())K",
                                        label: "budget",
                                        color: AppColors.primaryLight
                                    )
                                    
                                    Divider().frame(height: 30)
                                    
                                    StatBadge(
                                        value: "\(guestVM.guests.count)",
                                        label: "guests",
                                        color: AppColors.primaryDark
                                    )
                                }
                                .padding(.vertical, 16)
                                .background(Color.white)
                                .cornerRadius(16)
                                .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 5)
                            }
                        }
                        .padding(.vertical, 12)
                    }
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .sheet(isPresented: $showingEditProfile) {
                    EditProfileView()
                        .environmentObject(authVM)
                }
                
                // Integrations Section
                Section {
                    // Calendar
                    NavigationLink(destination: CalendarView().environmentObject(weddingVM)) {
                        HStack(spacing: 16) {
                            Image(systemName: "calendar")
                                .font(.system(size: 18))
                                .foregroundColor(AppColors.primary)
                                .frame(width: 32, height: 32)
                                .background(AppColors.primary.opacity(0.1))
                                .cornerRadius(8)
                            Text("Calendar & Events")
                                .font(.system(size: 16, weight: .medium))
                        }
                    }

                    // Calendar Sync
                    NavigationLink(destination: CalendarSyncView(calendarVM: calendarVM, weddingVM: weddingVM)) {
                        HStack(spacing: 16) {
                            Image(systemName: "calendar.badge.clock")
                                .font(.system(size: 18))
                                .foregroundColor(AppColors.primary)
                                .frame(width: 32, height: 32)
                                .background(AppColors.primary.opacity(0.1))
                                .cornerRadius(8)
                            Text("Calendar Sync")
                                .font(.system(size: 16, weight: .medium))
                            Spacer()
                        }
                    }
                    
                    // Budget
                    NavigationLink(destination: BudgetView().environmentObject(weddingVM)) {
                        HStack(spacing: 16) {
                            Image(systemName: "creditcard.fill")
                                .font(.system(size: 18))
                                .foregroundColor(AppColors.primary)
                                .frame(width: 32, height: 32)
                                .background(AppColors.primary.opacity(0.1))
                                .cornerRadius(8)
                            Text("Budget Planner")
                                .font(.system(size: 16, weight: .medium))
                        }
                    }
                    
                    // Export
                    NavigationLink(destination: ExportPlanView().environmentObject(weddingVM).environmentObject(authVM)) {
                        HStack(spacing: 16) {
                            Image(systemName: "square.and.arrow.up.fill")
                                .font(.system(size: 18))
                                .foregroundColor(AppColors.primary)
                                .frame(width: 32, height: 32)
                                .background(AppColors.primary.opacity(0.1))
                                .cornerRadius(8)
                            Text("Export Wedding Plan")
                                .font(.system(size: 16, weight: .medium))
                        }
                    }
                } header: {
                    Text("PLANNING TOOLS")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(AppColors.textSecondary)
                }
                
                // Management Section
                Section {
                    // Vendor Management
                    NavigationLink(destination: VendorListView().environmentObject(weddingVM)) {
                        HStack(spacing: 16) {
                            Image(systemName: "storefront.fill")
                                .font(.system(size: 18))
                                .foregroundColor(AppColors.primaryDark)
                                .frame(width: 32, height: 32)
                                .background(AppColors.primaryDark.opacity(0.1))
                                .cornerRadius(8)
                            Text("Vendor Management")
                                .font(.system(size: 16, weight: .medium))
                        }
                    }
                    
                    // Wedding Day Timeline
                    NavigationLink(destination: WeddingDayTimelineView(weddingVM: weddingVM)) {
                        HStack(spacing: 16) {
                            Image(systemName: "clock.fill")
                                .font(.system(size: 18))
                                .foregroundColor(AppColors.primaryDark)
                                .frame(width: 32, height: 32)
                                .background(AppColors.primaryDark.opacity(0.1))
                                .cornerRadius(8)
                            Text("Wedding Day Timeline")
                                .font(.system(size: 16, weight: .medium))
                        }
                    }
                } header: {
                    Text("MANAGEMENT")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(AppColors.textSecondary)
                }

                // App Settings Section
                Section {
                    // Accessibility
                    NavigationLink(destination: AccessibilitySettingsView()) {
                        HStack(spacing: 16) {
                            Image(systemName: "hand.raised.fill")
                                .font(.system(size: 18))
                                .foregroundColor(.blue)
                                .frame(width: 32, height: 32)
                                .background(Color.blue.opacity(0.1))
                                .cornerRadius(8)
                            Text("Accessibility")
                                .font(.system(size: 16, weight: .medium))
                        }
                        .speakable("Open Accessibility Settings")
                    }

                    // Notifications
                    NavigationLink(destination: NotificationsSettingsView()) {
                        HStack(spacing: 16) {
                            Image(systemName: "bell.badge.fill")
                                .font(.system(size: 18))
                                .foregroundColor(.orange)
                                .frame(width: 32, height: 32)
                                .background(Color.orange.opacity(0.1))
                                .cornerRadius(8)
                            Text("Notifications")
                                .font(.system(size: 16, weight: .medium))
                        }
                        .speakable("Open Notification Settings")
                    }
                } header: {
                    Text("APP SETTINGS")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(AppColors.textSecondary)
                }

                // Privacy & Security Section
                Section {
                    Toggle(isOn: $isFaceIDEnabled) {
                        HStack(spacing: 16) {
                            Image(systemName: authVM.biometricIcon)
                                .font(.system(size: 18))
                                .foregroundColor(.green)
                                .frame(width: 32, height: 32)
                                .background(Color.green.opacity(0.1))
                                .cornerRadius(8)
                            Text("Use \(authVM.biometricLabel)")
                                .font(.system(size: 16, weight: .medium))
                        }
                    }
                    .speakable("Toggle Biometric Login")
                    .onChange(of: isFaceIDEnabled) { oldValue, newValue in
                        UserDefaults.standard.set(newValue, forKey: "faceIDEnabled")
                    }
                } header: {
                    Text("PRIVACY & SECURITY")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(AppColors.textSecondary)
                }

                // Support Section
                Section {
                    Button(action: shareApp) {
                        HStack(spacing: 16) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 18))
                                .foregroundColor(.purple)
                                .frame(width: 32, height: 32)
                                .background(Color.purple.opacity(0.1))
                                .cornerRadius(8)
                            Text("Share WedPlan")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(.primary)
                        }
                        .speakable("Share this app with friends")
                    }
                } header: {
                    Text("SUPPORT")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(AppColors.textSecondary)
                }

                // Sync Section
                Section {
                    HStack(spacing: 16) {
                        Image(systemName: "icloud.fill")
                            .font(.system(size: 18))
                            .foregroundColor(.blue)
                            .frame(width: 32, height: 32)
                            .background(Color.blue.opacity(0.1))
                            .cornerRadius(8)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Cloud Sync Status")
                                .font(.system(size: 16, weight: .medium))
                            Text("Wedding data is backed up safely")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                    }
                } header: {
                    Text("SYNC & STORAGE")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(AppColors.textSecondary)
                }
                
                // Sign Out Section
                Section {
                    Button(action: { showingSignOutAlert = true }) {
                        HStack {
                            Spacer()
                            Text("Sign Out")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(AppColors.error)
                            Spacer()
                        }
                        .speakable("Sign out of your account")
                    }
                }
            }
            .navigationTitle("More")
            .navigationBarTitleDisplayMode(.inline)
            .alert("Sign Out", isPresented: $showingSignOutAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Sign Out", role: .destructive) {
                    authVM.signOut()
                }
            } message: {
                Text("Are you sure you want to sign out?")
            }
            .onAppear {
                isFaceIDEnabled = UserDefaults.standard.bool(forKey: "faceIDEnabled")
                if let wedding = weddingVM.wedding {
                    Task {
                        await calendarVM.loadEvents(weddingId: wedding.id)
                        await guestVM.loadGuests(weddingId: wedding.id)
                    }
                }
            }
        }
    }
    
    private func getInitials(_ name: String) -> String {
        let parts = name.split(separator: "&")
        if parts.count >= 2 {
            let first = parts[0].trimmingCharacters(in: .whitespaces)
            let second = parts[1].trimmingCharacters(in: .whitespaces)
            return "\(first.prefix(1))\(second.prefix(1))"
        }
        return String(name.prefix(2).uppercased())
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d MMM yyyy"
        return formatter.string(from: date)
    }
    
    private func checkFaceIDStatus() {
        let context = LAContext()
        var error: NSError?
        isFaceIDEnabled = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
    }
    
    private func shareApp() {
        let text = "Plan your dream wedding with WedPlan! Download now to start your journey."
        let av = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let rootVC = windowScene.windows.first?.rootViewController {
            rootVC.present(av, animated: true)
        }
    }
}

// MARK: - Stat Badge
struct StatBadge: View {
    let value: String
    let label: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(color)
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(value)")
        .speakable("\(label). \(value).")
    }
}
