//
//  GuestService.swift
//  WedPlan
//

import Foundation
import FirebaseFirestore
import FirebaseAuth

class GuestService {
    static let shared = GuestService()
    private let db = Firestore.firestore()
    
    // MARK: - Add Guest
    func addGuest(_ guest: GuestModel) async throws {
        print("📋 GuestService: Adding guest: \(guest.fullName)")
        let data = guest.toFirestore()
        try await db.collection("guests").document(guest.id).setData(data)
        print("📋 GuestService: Guest added successfully")
    }
    
    // MARK: - Update Guest
    func updateGuest(_ guest: GuestModel) async throws {
        print("📋 GuestService: Updating guest: \(guest.fullName)")
        try await db.collection("guests").document(guest.id).updateData(guest.toFirestore())
        print("📋 GuestService: Guest updated successfully")
    }
    
    // MARK: - Delete Guest
    func deleteGuest(guestId: String) async throws {
        print("📋 GuestService: Deleting guest: \(guestId)")
        try await db.collection("guests").document(guestId).delete()
        print("📋 GuestService: Guest deleted successfully")
    }
    
    // MARK: - Fetch All Guests
    func fetchGuests(weddingId: String) async throws -> [GuestModel] {
        print("📋 GuestService: Fetching guests for weddingId: \(weddingId)")
        
        let uid = Auth.auth().currentUser?.uid ?? ""
        let snapshot = try await db.collection("guests")
            .whereField("weddingId", isEqualTo: weddingId)
            .whereField("userId", isEqualTo: uid)
            .getDocuments()
        
        print("📋 GuestService: Found \(snapshot.documents.count) guests with matching weddingId")
        
        // If no guests found, fetch all guests to debug
        if snapshot.documents.isEmpty {
            print("⚠️ No guests found for weddingId: \(weddingId)")
            
            // Get current user ID for debugging
            if let currentUser = Auth.auth().currentUser {
                print("📋 Current user ID: \(currentUser.uid)")
                
                // Try to fetch guests by userId
                let userSnapshot = try await db.collection("guests")
                    .whereField("userId", isEqualTo: currentUser.uid)
                    .getDocuments()
                
                print("📋 Found \(userSnapshot.documents.count) guests for current user")
                
                for doc in userSnapshot.documents {
                    let data = doc.data()
                    print("   Guest doc ID: \(doc.documentID)")
                    print("   weddingId in guest: \(data["weddingId"] as? String ?? "nil")")
                    print("   userId in guest: \(data["userId"] as? String ?? "nil")")
                }
            }
        }
        
        let guests = snapshot.documents.compactMap { doc -> GuestModel? in
            let guest = GuestModel.fromFirestore(id: doc.documentID, data: doc.data())
            if guest == nil {
                print("⚠️ Failed to parse guest document: \(doc.documentID)")
                print("   Data: \(doc.data())")
            }
            return guest
        }
        
        print("📋 GuestService: Successfully parsed \(guests.count) guests")
        for guest in guests {
            print("   ✅ \(guest.fullName) - \(guest.status.rawValue) - Side: \(guest.side.rawValue)")
        }
        
        return guests
    }
    
    // MARK: - Fetch Guest by ID
    func fetchGuest(guestId: String) async throws -> GuestModel? {
        let doc = try await db.collection("guests").document(guestId).getDocument()
        guard let data = doc.data() else { return nil }
        return GuestModel.fromFirestore(id: doc.documentID, data: data)
    }
    
    // MARK: - Fetch Guests by Status
    func fetchGuestsByStatus(weddingId: String) async throws -> [GuestModel.RSVPStatus: Int] {
        let guests = try await fetchGuests(weddingId: weddingId)
        var statusCounts: [GuestModel.RSVPStatus: Int] = [:]
        
        for guest in guests {
            statusCounts[guest.status, default: 0] += guest.partySize
        }
        
        return statusCounts
    }
    
    // MARK: - Get Total Confirmed Guests
    func getTotalConfirmedGuests(weddingId: String) async throws -> Int {
        let guests = try await fetchGuests(weddingId: weddingId)
        return guests.filter { $0.status == .confirmed }.reduce(0) { $0 + $1.partySize }
    }
    
    // MARK: - Search Guests
    func searchGuests(weddingId: String, query: String) async throws -> [GuestModel] {
        let guests = try await fetchGuests(weddingId: weddingId)
        return guests.filter { $0.fullName.localizedCaseInsensitiveContains(query) }
    }
}
