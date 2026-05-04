//
//  GuestDetailView.swift
//  WedPlan
//

import SwiftUI

struct GuestDetailView: View {
    let guest: GuestModel
    @ObservedObject var guestVM: GuestViewModel
    @Environment(\.dismiss) var dismiss
    @State private var showingDeleteAlert = false
    @State private var editedStatus: GuestModel.RSVPStatus
    @State private var editedNotes: String
    @State private var isUpdating = false
    
    init(guest: GuestModel, guestVM: GuestViewModel) {
        self.guest = guest
        self.guestVM = guestVM
        _editedStatus = State(initialValue: guest.status)
        _editedNotes = State(initialValue: guest.notes ?? "")
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Profile Header
                    VStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .fill(AppColors.primary.opacity(0.1))
                                .frame(width: 100, height: 100)
                            
                            Text(getInitials(guest.fullName))
                                .font(.system(size: 36, weight: .bold))
                                .foregroundColor(AppColors.primary)
                        }
                        
                        Text(guest.fullName)
                            .font(.system(size: 24, weight: .bold))
                            .foregroundColor(AppColors.textPrimary)
                        
                        if guest.isVIP {
                            HStack(spacing: 4) {
                                Image(systemName: "star.fill")
                                    .font(.system(size: 12))
                                    .foregroundColor(.yellow)
                                Text("VIP Guest")
                                    .font(.system(size: 12))
                                    .foregroundColor(AppColors.textSecondary)
                            }
                        }
                    }
                    .padding(.top, 20)
                    
                    // Contact Information
                    GuestInfoCard(title: "Contact Information", icon: "phone.fill") {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Image(systemName: "phone.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(AppColors.primary)
                                    .frame(width: 20)
                                Text(guest.phoneNumber)
                                    .font(.system(size: 16))
                            }
                            
                            if let email = guest.email, !email.isEmpty {
                                HStack {
                                    Image(systemName: "envelope.fill")
                                        .font(.system(size: 14))
                                        .foregroundColor(AppColors.primary)
                                        .frame(width: 20)
                                    Text(email)
                                        .font(.system(size: 16))
                                }
                            }
                        }
                    }
                    
                    // Wedding Details
                    GuestInfoCard(title: "Wedding Details", icon: "heart.fill") {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Image(systemName: "person.2.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(AppColors.primary)
                                    .frame(width: 20)
                                Text("Side: \(guest.side.rawValue)")
                                    .font(.system(size: 16))
                            }
                            
                            HStack {
                                Image(systemName: "person.3.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(AppColors.primary)
                                    .frame(width: 20)
                                Text("Party Size: \(guest.partySize) \(guest.partySize > 1 ? "guests" : "guest")")
                                    .font(.system(size: 16))
                            }
                        }
                    }
                    
                    // Status Card (Editable)
                    GuestStatusEditCard(
                        status: $editedStatus,
                        isUpdating: isUpdating,
                        onStatusChange: updateGuest
                    )
                    
                    // Notes Card (Editable)
                    GuestNotesEditCard(
                        notes: $editedNotes,
                        isUpdating: isUpdating,
                        onNotesChange: updateGuest
                    )
                    
                    // Delete Button
                    Button(action: { showingDeleteAlert = true }) {
                        HStack {
                            Image(systemName: "trash.fill")
                            Text("Delete Guest")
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
                .padding(24)
            }
            .background(AppColors.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(AppColors.primary)
                }
            }
            .alert("Delete Guest", isPresented: $showingDeleteAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Delete", role: .destructive) {
                    Task {
                        await guestVM.deleteGuest(guestId: guest.id, weddingId: guest.weddingId)
                        dismiss()
                    }
                }
            } message: {
                Text("Are you sure you want to delete this guest? This action cannot be undone.")
            }
            .overlay {
                if isUpdating {
                    Color.black.opacity(0.3)
                        .ignoresSafeArea()
                        .overlay {
                            VStack(spacing: 16) {
                                ProgressView()
                                    .scaleEffect(1.5)
                                    .tint(.white)
                                Text("Updating...")
                                    .font(.system(size: 14))
                                    .foregroundColor(.white)
                            }
                            .padding(24)
                            .background(Color.black.opacity(0.75))
                            .cornerRadius(16)
                        }
                }
            }
        }
    }
    
    private func updateGuest() {
        Task {
            isUpdating = true
            
            var updatedGuest = guest
            updatedGuest.status = editedStatus
            updatedGuest.notes = editedNotes.isEmpty ? nil : editedNotes
            updatedGuest.updatedAt = Date()
            
            await guestVM.updateGuest(updatedGuest)
            
            isUpdating = false
        }
    }
    
    private func getInitials(_ name: String) -> String {
        let parts = name.split(separator: " ")
        if let first = parts.first, let last = parts.last, parts.count > 1 {
            return "\(first.first?.uppercased() ?? "")\(last.first?.uppercased() ?? "")"
        }
        return String(name.prefix(2).uppercased())
    }
}

// MARK: - Guest Status Edit Card
struct GuestStatusEditCard: View {
    @Binding var status: GuestModel.RSVPStatus
    let isUpdating: Bool
    let onStatusChange: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 16))
                    .foregroundColor(AppColors.primary)
                Text("RSVP Status")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(AppColors.textSecondary)
            }
            
            HStack(spacing: 12) {
                ForEach(GuestModel.RSVPStatus.allCases, id: \.self) { statusOption in
                    GuestStatusChip(
                        status: statusOption,
                        isSelected: status == statusOption,
                        isUpdating: isUpdating,
                        onTap: {
                            if status != statusOption {
                                status = statusOption
                                onStatusChange()
                            }
                        }
                    )
                }
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.04), radius: 8, y: 2)
    }
}

// MARK: - Guest Status Chip
struct GuestStatusChip: View {
    let status: GuestModel.RSVPStatus
    let isSelected: Bool
    let isUpdating: Bool
    let onTap: () -> Void
    
    var statusColor: Color {
        switch status {
        case .confirmed: return Color(hex: "#2E7D32")
        case .pending: return Color(hex: "#FF9800")
        case .declined: return Color(hex: "#C62828")
        }
    }
    
    var statusLightColor: Color {
        switch status {
        case .confirmed: return Color(hex: "#2E7D32").opacity(0.12)
        case .pending: return Color(hex: "#FF9800").opacity(0.12)
        case .declined: return Color(hex: "#C62828").opacity(0.12)
        }
    }
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 8) {
                Image(systemName: status == .confirmed ? "checkmark.circle.fill" :
                                        (status == .pending ? "clock.fill" : "xmark.circle.fill"))
                    .font(.system(size: 14))
                Text(status.rawValue)
                    .font(.system(size: 14, weight: .medium))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? statusColor : statusLightColor)
            )
            .foregroundColor(isSelected ? .white : statusColor)
        }
        .disabled(isUpdating)
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Guest Notes Edit Card
struct GuestNotesEditCard: View {
    @Binding var notes: String
    let isUpdating: Bool
    let onNotesChange: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "note.text")
                    .font(.system(size: 16))
                    .foregroundColor(AppColors.primary)
                Text("Notes")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(AppColors.textSecondary)
            }
            
            TextField("Add notes...", text: $notes, axis: .vertical)
                .lineLimit(3...6)
                .font(.system(size: 14))
                .padding(12)
                .background(AppColors.inputFill)
                .cornerRadius(12)
                .disabled(isUpdating)
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.04), radius: 8, y: 2)
    }
}

// MARK: - Guest Info Card
struct GuestInfoCard<Content: View>: View {
    let title: String
    let icon: String
    let content: Content
    
    init(title: String, icon: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundColor(AppColors.primary)
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(AppColors.textSecondary)
            }
            
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.04), radius: 8, y: 2)
    }
}
