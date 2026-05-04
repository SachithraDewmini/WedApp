//
//  NotificationService.swift
//  WedPlan
//

import Foundation
import FirebaseFirestore
import FirebaseAuth
import Combine

class NotificationService: ObservableObject {
    static let shared = NotificationService()
    private let db = Firestore.firestore()
    
    @Published var notifications: [NotificationModel] = []
    private var listener: ListenerRegistration?
    
    private init() {}
    
    func saveNotification(title: String, message: String, category: String) {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        
        let notification = NotificationModel(
            id: UUID().uuidString,
            userId: uid,
            title: title,
            message: message,
            category: category,
            timestamp: Date(),
            isRead: false
        )
        
        db.collection("notification_history").document(notification.id).setData(notification.toFirestore())
    }
    
    func startListening() {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        
        listener?.remove()
        listener = db.collection("notification_history")
            .whereField("userId", isEqualTo: uid)
            .order(by: "timestamp", descending: true)
            .limit(to: 50)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self = self, let documents = snapshot?.documents else { return }
                self.notifications = documents.compactMap { NotificationModel.fromFirestore(id: $0.documentID, data: $0.data()) }
            }
    }
    
    func markAsRead(id: String) {
        db.collection("notification_history").document(id).updateData(["isRead": true])
    }
    
    func markAllAsRead() {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        db.collection("notification_history")
            .whereField("userId", isEqualTo: uid)
            .whereField("isRead", isEqualTo: false)
            .getDocuments { snapshot, _ in
                snapshot?.documents.forEach { $0.reference.updateData(["isRead": true]) }
            }
    }
    
    func deleteNotification(id: String) {
        db.collection("notification_history").document(id).delete()
    }
    
    func stopListening() {
        listener?.remove()
    }
}
