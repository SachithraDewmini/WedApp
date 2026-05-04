//
//  Views/MainView/GuestsView.swift
//  WedPlan
//

import SwiftUI
import FirebaseAuth

struct GuestsView: View {
    @EnvironmentObject var weddingVM: WeddingViewModel
    @EnvironmentObject var guestVM: GuestViewModel
    @State private var showAddGuest = false
    @State private var selectedFilter: GuestFilter = .all
    @State private var selectedGuestForDetail: GuestModel?
    
    enum GuestFilter: String, CaseIterable {
        case all = "All"
        case bride = "Bride's"
        case groom = "Groom's"
        case vip = "VIP"
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Stats Bar
                if weddingVM.wedding != nil {
                    GuestStatsBar(
                        confirmed: guestVM.confirmedCount,
                        pending: guestVM.pendingCount,
                        declined: guestVM.declinedCount
                    )
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                }
                
                // Search Bar
                GuestSearchBar(text: $guestVM.searchText, placeholder: "Search guests...")
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                
                // Filter Pills
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(GuestFilter.allCases, id: \.self) { filter in
                            GuestFilterChip(
                                label: filter.rawValue,
                                isSelected: selectedFilter == filter,
                                action: {
                                    withAnimation {
                                        selectedFilter = filter
                                        updateFilter()
                                    }
                                }
                            )
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                }
                
                // Guest List
                if guestVM.isLoading {
                    Spacer()
                    ProgressView()
                        .scaleEffect(1.2)
                    Spacer()
                } else if guestVM.filteredGuests.isEmpty {
                    GuestEmptyView(onAddGuest: { showAddGuest = true })
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(guestVM.filteredGuests) { guest in
                                GuestCard(guest: guest, guestVM: guestVM)
                                    .onTapGesture {
                                        selectedGuestForDetail = guest
                                    }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 20)
                    }
                    .refreshable {
                        if let wedding = weddingVM.wedding {
                            await guestVM.loadGuests(weddingId: wedding.id)
                        }
                    }
                }
            }
            .background(AppColors.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Guest List")
                        .font(.system(size: 18, weight: .semibold, design: .serif))
                        .foregroundColor(AppColors.textPrimary)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showAddGuest = true }) {
                        Image(systemName: "plus.circle.fill")
                            .foregroundColor(AppColors.primary)
                            .font(.system(size: 22))
                    }
                    .accessibilityLabel("Add guest")
                    .accessibilityHint("Tap to add a new guest to your wedding list")
                }
            }
            .sheet(isPresented: $showAddGuest) {
                if let wedding = weddingVM.wedding {
                    AddGuestView(weddingId: wedding.id, guestVM: guestVM)
                }
            }
            .sheet(item: $selectedGuestForDetail) { guest in
                GuestDetailView(guest: guest, guestVM: guestVM)
            }
            .task {
                if let wedding = weddingVM.wedding {
                    print("📋 Loading guests for wedding ID: \(wedding.id)")
                    await guestVM.loadGuests(weddingId: wedding.id)
                }
            }
            .onAppear {
                if let wedding = weddingVM.wedding {
                    Task {
                        await guestVM.loadGuests(weddingId: wedding.id)
                    }
                }
            }
        }
    }
    
    private func updateFilter() {
        switch selectedFilter {
        case .all:
            guestVM.selectedSide = nil
            guestVM.selectedStatus = nil
            guestVM.selectedVIP = nil
        case .bride:
            guestVM.selectedSide = .bride
            guestVM.selectedStatus = nil
            guestVM.selectedVIP = nil
        case .groom:
            guestVM.selectedSide = .groom
            guestVM.selectedStatus = nil
            guestVM.selectedVIP = nil
        case .vip:
            guestVM.selectedSide = nil
            guestVM.selectedStatus = nil
            guestVM.selectedVIP = true
        }
    }
}

// MARK: - Guest Stats Bar
struct GuestStatsBar: View {
    let confirmed: Int
    let pending: Int
    let declined: Int
    
    var body: some View {
        HStack(spacing: 0) {
            GuestStatItem(value: confirmed, label: "Confirmed", color: AppColors.primary)
            
            Rectangle()
                .fill(AppColors.textLight.opacity(0.2))
                .frame(width: 1, height: 40)
            
            GuestStatItem(value: pending, label: "Pending", color: AppColors.primary)
            
            Rectangle()
                .fill(AppColors.textLight.opacity(0.2))
                .frame(width: 1, height: 40)
            
            GuestStatItem(value: declined, label: "Declined", color: AppColors.textLight)
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: AppColors.primary.opacity(0.08), radius: 12, x: 0, y: 6)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Guest Statistics")
        .accessibilityValue("Confirmed: \(confirmed), Pending: \(pending), Declined: \(declined)")
        .speakable("Guest Stats. Confirmed: \(confirmed). Pending: \(pending). Declined: \(declined).")
    }
}

struct GuestStatItem: View {
    let value: Int
    let label: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.system(size: 20, weight: .bold, design: .serif))
                .foregroundColor(color)
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Guest Search Bar
struct GuestSearchBar: View {
    @Binding var text: String
    let placeholder: String
    
    var body: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(AppColors.textLight)
            
            TextField(placeholder, text: $text)
                .font(.system(size: 15))
            
            if !text.isEmpty {
                Button(action: { text = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(AppColors.textLight)
                }
            }
        }
        .padding(14)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: AppColors.primary.opacity(0.05), radius: 8, x: 0, y: 4)
    }
}

// MARK: - Guest Filter Chip
struct GuestFilterChip: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(isSelected ? .white : AppColors.textPrimary)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(isSelected ? AppColors.primary : Color.white)
                .cornerRadius(24)
                .shadow(color: AppColors.primary.opacity(isSelected ? 0.2 : 0.05), radius: 6, x: 0, y: 3)
        }
    }
}

// MARK: - Guest Card
struct GuestCard: View {
    let guest: GuestModel
    @ObservedObject var guestVM: GuestViewModel
    
    var body: some View {
        HStack(spacing: 14) {
            // Avatar
            ZStack {
                Circle()
                    .fill(AppColors.primary.opacity(0.1))
                    .frame(width: 52, height: 52)
                
                Text(getInitials(guest.fullName))
                    .font(.system(size: 18, weight: .bold, design: .serif))
                    .foregroundColor(AppColors.primary)
            }
            
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text(guest.fullName)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(AppColors.textPrimary)
                    
                    if guest.isVIP {
                        Image(systemName: "star.fill")
                            .font(.system(size: 12))
                            .foregroundColor(.yellow)
                    }
                }
                
                HStack(spacing: 8) {
                    Text(guest.side.rawValue)
                        .font(.system(size: 12))
                        .foregroundColor(AppColors.textSecondary)
                    
                    if guest.partySize > 1 {
                        Text("• +\(guest.partySize - 1)")
                            .font(.system(size: 12))
                            .foregroundColor(AppColors.textSecondary)
                    }
                }
            }
            
            Spacer()
            
            // Status Badge
            Text(guest.status.rawValue)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(Color(hex: guest.status.color))
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Color(hex: guest.status.color).opacity(0.1))
                .cornerRadius(6)
        }
        .padding(14)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.04), radius: 6, y: 2)
        .speakable("\(guest.fullName). \(guest.status.rawValue). \(guest.side.rawValue) side. Party of \(guest.partySize).")
        .contextMenu {
            Button(action: {
                Task {
                    await guestVM.updateGuestStatus(guestId: guest.id, status: .confirmed)
                }
            }) {
                Label("Mark as Confirmed", systemImage: "checkmark.circle")
            }
            
            Button(action: {
                Task {
                    await guestVM.updateGuestStatus(guestId: guest.id, status: .pending)
                }
            }) {
                Label("Mark as Pending", systemImage: "clock")
            }
            
            Button(action: {
                Task {
                    await guestVM.updateGuestStatus(guestId: guest.id, status: .declined)
                }
            }) {
                Label("Mark as Declined", systemImage: "xmark.circle")
            }
            
            Divider()
            
            Button(role: .destructive, action: {
                Task {
                    await guestVM.deleteGuest(guestId: guest.id, weddingId: guest.weddingId)
                }
            }) {
                Label("Delete Guest", systemImage: "trash")
            }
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

// MARK: - Guest Empty View
struct GuestEmptyView: View {
    let onAddGuest: () -> Void
    
    var body: some View {
        VStack(spacing: 24) {
            Spacer(minLength: 60)
            
            ZStack {
                Circle()
                    .fill(AppColors.primary.opacity(0.1))
                    .frame(width: 100, height: 100)
                
                Image(systemName: "person.2.slash.fill")
                    .font(.system(size: 45))
                    .foregroundColor(AppColors.primary)
            }
            
            Text("No Guests Yet")
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(AppColors.textPrimary)
            
            Text("Add your first guest to start\nmanaging your wedding guest list")
                .font(.system(size: 14))
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)
            
            Button(action: onAddGuest) {
                HStack {
                    Image(systemName: "plus.circle.fill")
                    Text("Add Guest")
                }
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(AppColors.primary)
                .cornerRadius(25)
            }
            
            Spacer(minLength: 60)
        }
        .padding(40)
    }
}
