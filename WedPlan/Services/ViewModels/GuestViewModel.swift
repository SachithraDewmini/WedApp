//
//  GuestViewModel.swift
//  WedPlan
//

import Foundation
import SwiftUI
internal import Combine
import FirebaseAuth

@MainActor
class GuestViewModel: ObservableObject {
    @Published var guests: [GuestModel] = []
    @Published var isLoading = false
    @Published var errorMessage = ""
    @Published var searchText = ""
    @Published var selectedSide: GuestModel.GuestSide?
    @Published var selectedStatus: GuestModel.RSVPStatus?
    @Published var selectedVIP: Bool?
    
    private let guestService = GuestService.shared
    
    var filteredGuests: [GuestModel] {
        var filtered = guests
        
        if !searchText.isEmpty {
            filtered = filtered.filter { $0.fullName.localizedCaseInsensitiveContains(searchText) }
        }
        
        if let side = selectedSide {
            filtered = filtered.filter { $0.side == side }
        }
        
        if let status = selectedStatus {
            filtered = filtered.filter { $0.status == status }
        }
        
        if let isVIP = selectedVIP {
            filtered = filtered.filter { $0.isVIP == isVIP }
        }
        
        return filtered
    }
    
    var confirmedCount: Int {
        guests.filter { $0.status == .confirmed }.reduce(0) { $0 + $1.partySize }
    }
    
    var pendingCount: Int {
        guests.filter { $0.status == .pending }.reduce(0) { $0 + $1.partySize }
    }
    
    var declinedCount: Int {
        guests.filter { $0.status == .declined }.reduce(0) { $0 + $1.partySize }
    }
    
    func loadGuests(weddingId: String) async {
        isLoading = true
        errorMessage = ""
        
        print("📋 GuestVM: Loading guests for weddingId: \(weddingId)")
        
        do {
            guests = try await guestService.fetchGuests(weddingId: weddingId)
            print("📋 GuestVM: Loaded \(guests.count) guests")
            
            for guest in guests {
                print("   Guest: \(guest.fullName), Status: \(guest.status.rawValue), VIP: \(guest.isVIP)")
            }
        } catch {
            errorMessage = error.localizedDescription
            print("❌ GuestVM loadGuests error: \(error)")
        }
        
        isLoading = false
    }
    
    func addGuest(_ guest: GuestModel) async {
        isLoading = true
        
        do {
            try await guestService.addGuest(guest)
            await loadGuests(weddingId: guest.weddingId)
            print("📋 GuestVM: Guest added successfully")
        } catch {
            errorMessage = error.localizedDescription
            print("❌ GuestVM addGuest error: \(error)")
        }
        
        isLoading = false
    }
    
    func updateGuest(_ guest: GuestModel) async {
        isLoading = true
        
        do {
            try await guestService.updateGuest(guest)
            await loadGuests(weddingId: guest.weddingId)
            print("📋 GuestVM: Guest updated successfully")
        } catch {
            errorMessage = error.localizedDescription
            print("❌ GuestVM updateGuest error: \(error)")
        }
        
        isLoading = false
    }
    
    func deleteGuest(guestId: String, weddingId: String) async {
        isLoading = true
        
        do {
            try await guestService.deleteGuest(guestId: guestId)
            await loadGuests(weddingId: weddingId)
            print("📋 GuestVM: Guest deleted successfully")
        } catch {
            errorMessage = error.localizedDescription
            print("❌ GuestVM deleteGuest error: \(error)")
        }
        
        isLoading = false
    }
    
    func updateGuestStatus(guestId: String, status: GuestModel.RSVPStatus) async {
        guard let index = guests.firstIndex(where: { $0.id == guestId }) else { return }
        var updatedGuest = guests[index]
        updatedGuest.status = status
        updatedGuest.updatedAt = Date()
        await updateGuest(updatedGuest)
    }
}
