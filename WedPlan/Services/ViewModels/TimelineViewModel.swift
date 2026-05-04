//
//  TimelineViewModel.swift
//  WedPlan
//

import Foundation
import FirebaseFirestore
import FirebaseAuth
import SwiftUI
internal import Combine  // ← IMPORTANT: Add this import

@MainActor
class TimelineViewModel: ObservableObject {
    
    @Published var events: [TimelineEventModel] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let db = Firestore.firestore()
    private var listener: ListenerRegistration?
    
    func loadEvents(weddingId: String) {
        isLoading = true
        errorMessage = nil
        print("📅 TimelineVM: Loading events for weddingId: \(weddingId)")
        
        // Remove existing listener
        listener?.remove()
        
        // Add snapshot listener for real-time updates
        listener = db.collection("timelines")
            .whereField("weddingId", isEqualTo: weddingId)
            .addSnapshotListener { [weak self] snapshot, error in
                Task { @MainActor in
                    self?.handleSnapshot(snapshot, error: error)
                }
            }
    }
    
    private func handleSnapshot(_ snapshot: QuerySnapshot?, error: Error?) {
        if let error = error {
            self.errorMessage = error.localizedDescription
            self.isLoading = false
            print("❌ Firestore listener error: \(error.localizedDescription)")
            return
        }
        
        guard let documents = snapshot?.documents else {
            self.isLoading = false
            return
        }
        
        print("📊 Received \(documents.count) documents from Firestore")
        
        // Parse documents
        var parsedEvents: [TimelineEventModel] = []
        for doc in documents {
            if let event = TimelineEventModel.fromFirestore(id: doc.documentID, data: doc.data()) {
                parsedEvents.append(event)
            } else {
                print("⚠️ Failed to parse document: \(doc.documentID)")
            }
        }
        
        // Sort by time
        parsedEvents.sort { $0.time < $1.time }
        
        self.events = parsedEvents
        print("✅ Successfully updated \(self.events.count) timeline events")
        self.isLoading = false
    }
    
    func addEvent(_ event: TimelineEventModel) async throws {
        print("📅 TimelineVM: Adding event: \(event.title)")
        
        // Generate new document reference
        let docRef = db.collection("timelines").document()
        var newEvent = event
        newEvent.id = docRef.documentID
        
        // Save to Firestore
        try await docRef.setData(newEvent.toFirestore())
        print("✅ Timeline event added successfully: \(event.title)")
    }
    
    func deleteEvent(_ event: TimelineEventModel) async throws {
        guard let id = event.id else {
            print("❌ Cannot delete: No document ID")
            return
        }
        
        print("📅 TimelineVM: Deleting event: \(event.title)")
        try await db.collection("timelines").document(id).delete()
        print("✅ Timeline event deleted successfully: \(event.title)")
    }
    
    func updateEvent(_ event: TimelineEventModel) async throws {
        guard let id = event.id else {
            print("❌ Cannot update: No document ID")
            return
        }
        
        print("📅 TimelineVM: Updating event: \(event.title)")
        var updatedEvent = event
        updatedEvent.updatedAt = Date()
        
        try await db.collection("timelines").document(id).setData(updatedEvent.toFirestore(), merge: true)
        print("✅ Timeline event updated successfully: \(event.title)")
    }
    
    deinit {
        listener?.remove()
        print("📅 TimelineViewModel deinitialized")
    }
}
