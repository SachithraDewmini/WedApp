//
//  CalendarSyncView.swift
//  WedPlan
//
//  FIXED:
//  1. "Sync All to iOS Calendar" now calls saveEventToCalendar() per event
//     and writes each ekEventIdentifier back to Firestore.
//  2. Shows per-event progress during sync.
//  3. Clear status messaging so user knows what's happening.
//

import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct CalendarSyncView: View {
    @ObservedObject var calendarVM: CalendarViewModel
    @ObservedObject var weddingVM: WeddingViewModel

    @State private var isSyncing = false
    @State private var showAlert = false
    @State private var alertMessage = ""
    @State private var alertSuccess = false
    @State private var hasCalendarAccess = false
    @State private var syncStatus = ""
    @State private var syncProgress: Double = 0
    @State private var syncTotal: Int = 0

    private let calendarService = CalendarService.shared

    // How many events already have an EK identifier saved
    private var alreadySyncedCount: Int {
        calendarVM.events.filter {
            $0.isSyncedToiOS && ($0.ekEventIdentifier?.isEmpty == false)
        }.count
    }

    private var needsSyncCount: Int {
        calendarVM.events.filter {
            !$0.isSyncedToiOS || ($0.ekEventIdentifier?.isEmpty ?? true)
        }.count
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {

                // ── Access Status Card ───────────────────────────────────
                VStack(spacing: 16) {
                    Image(systemName: hasCalendarAccess
                          ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.system(size: 60))
                        .foregroundColor(hasCalendarAccess ? .green : .red)

                    Text(hasCalendarAccess
                         ? "Calendar Access Granted"
                         : "Calendar Access Required")
                        .font(.title2).fontWeight(.semibold)

                    Text(hasCalendarAccess
                         ? "Your iPhone Calendar is connected to WedPlan."
                         : "Tap 'Request Access' to allow WedPlan to write to your Calendar.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
                .background(Color(.systemBackground))
                .cornerRadius(16)
                .padding(.horizontal)

                // ── Events Summary Card ──────────────────────────────────
                VStack(alignment: .leading, spacing: 12) {
                    Text("Events Summary")
                        .font(.headline)

                    HStack {
                        Label("\(calendarVM.events.count) total events", systemImage: "calendar")
                        Spacer()
                    }
                    HStack {
                        Label("\(alreadySyncedCount) synced to iOS", systemImage: "checkmark.circle.fill")
                            .foregroundColor(.green)
                        Spacer()
                    }
                    if needsSyncCount > 0 {
                        HStack {
                            Label("\(needsSyncCount) not yet in iOS Calendar", systemImage: "exclamationmark.circle.fill")
                                .foregroundColor(.orange)
                            Spacer()
                        }
                    }

                    if !calendarVM.events.isEmpty {
                        Divider()
                        Text("Events:")
                            .font(.caption).foregroundColor(.secondary)
                        ForEach(calendarVM.events.prefix(8)) { event in
                            HStack(spacing: 8) {
                                Image(systemName: event.category.icon)
                                    .foregroundColor(event.category.color)
                                    .font(.caption)
                                Text(event.title)
                                    .font(.caption)
                                Spacer()
                                // Show sync status per event
                                Image(systemName: (event.ekEventIdentifier?.isEmpty == false)
                                      ? "checkmark.circle.fill" : "circle")
                                    .foregroundColor((event.ekEventIdentifier?.isEmpty == false)
                                                     ? .green : .gray)
                                    .font(.caption)
                            }
                        }
                        if calendarVM.events.count > 8 {
                            Text("+ \(calendarVM.events.count - 8) more…")
                                .font(.caption).foregroundColor(.secondary)
                        }
                    }
                }
                .padding()
                .background(Color(.systemBackground))
                .cornerRadius(16)
                .padding(.horizontal)

                // ── Progress ─────────────────────────────────────────────
                if isSyncing {
                    VStack(spacing: 8) {
                        ProgressView(value: syncProgress, total: Double(max(syncTotal, 1)))
                            .padding(.horizontal)
                        Text(syncStatus)
                            .font(.caption)
                            .foregroundColor(.blue)
                    }
                    .padding(.horizontal)
                } else if !syncStatus.isEmpty {
                    Text(syncStatus)
                        .font(.caption)
                        .foregroundColor(syncStatus.hasPrefix("✅") ? .green : .orange)
                        .padding(.horizontal)
                }

                Spacer(minLength: 8)

                // ── Buttons ───────────────────────────────────────────────

                // Request Access
                if !hasCalendarAccess {
                    actionButton(
                        label: "Request Calendar Access",
                        icon: "lock.open.fill",
                        color: AppColors.primary
                    ) {
                        Task { await requestAccess() }
                    }
                }

                // ✅ MAIN FIX: Sync all existing events that are missing ekEventIdentifier
                if hasCalendarAccess && needsSyncCount > 0 {
                    actionButton(
                        label: isSyncing
                            ? "Syncing \(Int(syncProgress))/\(syncTotal)…"
                            : "Sync \(needsSyncCount) Events to iOS Calendar",
                        icon: "icloud.and.arrow.down.fill",
                        color: .orange,
                        loading: isSyncing
                    ) {
                        Task { await syncMissingEventsToCalendar() }
                    }
                }

                // Re-sync all (force overwrite)
                if hasCalendarAccess && alreadySyncedCount > 0 {
                    actionButton(
                        label: "Re-Sync All \(calendarVM.events.count) Events",
                        icon: "arrow.triangle.2.circlepath",
                        color: .blue,
                        loading: isSyncing
                    ) {
                        Task { await syncAllEventsToCalendar() }
                    }
                }

                // Test button
                actionButton(
                    label: "Test Calendar Connection",
                    icon: "wrench.fill",
                    color: .purple
                ) {
                    Task { await runTest() }
                }

                // Open Settings
                Button(action: { calendarService.openSettings() }) {
                    Text("Open Settings > Privacy > Calendars")
                        .font(.caption)
                        .foregroundColor(.blue)
                }
                .padding(.bottom, 24)
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Calendar Sync")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { checkCalendarAccess() }
        .alert(alertSuccess ? "Success ✅" : "Notice", isPresented: $showAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(alertMessage)
        }
    }

    // MARK: - Reusable Button
    @ViewBuilder
    private func actionButton(
        label: String,
        icon: String,
        color: Color,
        loading: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack {
                if loading {
                    ProgressView().tint(.white)
                } else {
                    Image(systemName: icon)
                }
                Text(label)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(color)
            .foregroundColor(.white)
            .cornerRadius(12)
        }
        .disabled(isSyncing)
        .padding(.horizontal)
    }

    // MARK: - Check Access
    private func checkCalendarAccess() {
        hasCalendarAccess = calendarService.isCalendarAccessGranted()
    }

    // MARK: - Request Access
    private func requestAccess() async {
        let granted = await calendarService.requestAccess()
        await MainActor.run {
            hasCalendarAccess = granted
            alertSuccess = granted
            alertMessage = granted
                ? "Calendar access granted! Now tap 'Sync Events to iOS Calendar'."
                : "Access denied. Please go to Settings > Privacy > Calendars > WedPlan and turn it ON."
            showAlert = true
        }
    }

    // MARK: - ✅ KEY FIX: Sync only events missing ekEventIdentifier
    private func syncMissingEventsToCalendar() async {
        let missing = calendarVM.events.filter {
            !$0.isSyncedToiOS || ($0.ekEventIdentifier?.isEmpty ?? true)
        }
        await syncEvents(missing)
    }

    // MARK: - Sync ALL events (force re-sync)
    private func syncAllEventsToCalendar() async {
        await syncEvents(calendarVM.events)
    }

    // MARK: - Core sync loop
    private func syncEvents(_ events: [CalendarEventModel]) async {
        guard !events.isEmpty else { return }

        await MainActor.run {
            isSyncing = true
            syncTotal = events.count
            syncProgress = 0
            syncStatus = "Starting sync…"
        }

        var successCount = 0
        let db = Firestore.firestore()

        for (index, event) in events.enumerated() {
            await MainActor.run {
                syncStatus = "Syncing '\(event.title)' (\(index + 1)/\(events.count))…"
            }

            // ✅ Save each event individually so we get back its EK identifier
            let ekIdentifier = await calendarService.saveEventToCalendar(event)

            if let identifier = ekIdentifier, !identifier.isEmpty {
                successCount += 1
                // Write identifier back to Firestore
                do {
                    try await db.collection("calendarEvents").document(event.id).updateData([
                        "ekEventIdentifier": identifier,
                        "isSyncedToiOS": true,
                        "updatedAt": FieldValue.serverTimestamp()
                    ])
                    print("✅ '\(event.title)' → ekEventIdentifier saved")
                } catch {
                    print("❌ Firestore update failed for '\(event.title)': \(error)")
                }
            } else {
                print("❌ iOS Calendar save failed for '\(event.title)'")
            }

            await MainActor.run {
                syncProgress = Double(index + 1)
            }
        }

        // Reload so the UI shows updated sync status
        await calendarVM.loadEvents(weddingId: calendarVM.currentWeddingId)

        await MainActor.run {
            isSyncing = false
            alertSuccess = successCount > 0
            alertMessage = successCount == events.count
                ? "All \(successCount) events synced to your iPhone Calendar! ✅\n\nOpen the Calendar app to check."
                : "\(successCount) of \(events.count) events synced.\nSome failed — check Settings > Privacy > Calendars."
            syncStatus = successCount > 0
                ? "✅ Synced \(successCount)/\(events.count) events to iOS Calendar"
                : "❌ Sync failed — check Calendar permissions"
            showAlert = true
        }
    }

    // MARK: - Test
    private func runTest() async {
        await MainActor.run { syncStatus = "Running test…" }
        let ok = await calendarService.quickTest()
        await MainActor.run {
            syncStatus = ok
                ? "✅ Test event created! Check your Calendar app."
                : "❌ Test failed — check Calendar permissions in Settings."
        }
    }
}
