//
//  FirestoreService.swift
//  WedPlan
//

import Foundation
import FirebaseFirestore
import FirebaseAuth

class FirestoreService {
    static let shared = FirestoreService()
    private let db = Firestore.firestore()

    // MARK: - Save User Profile
    func saveUserProfile(_ user: UserModel) async throws {
        guard let userId = Auth.auth().currentUser?.uid else {
            throw NSError(domain: "FirestoreService", code: 401, userInfo: [NSLocalizedDescriptionKey: "User not authenticated"])
        }
        
        let data: [String: Any] = [
            "userId": userId,
            "brideName": user.brideName,
            "groomName": user.groomName,
            "email": user.email,
            "phone": user.phone,
            "weddingDate": Timestamp(date: user.weddingDate),
            "totalBudget": user.totalBudget,
            "venueLocation": user.venueLocation,
            "weddingStyle": user.weddingStyle.rawValue,
            "createdAt": Timestamp(date: user.createdAt)
        ]
        
        try await db.collection("users").document(user.id).setData(data)
        print("✅ User profile saved for: \(user.email)")
    }
    
    // MARK: - Save Wedding
    func saveWedding(_ wedding: WeddingModel) async throws {
        guard Auth.auth().currentUser?.uid != nil else {
            throw NSError(domain: "FirestoreService", code: 401, userInfo: [NSLocalizedDescriptionKey: "User not authenticated"])
        }
        
        let data: [String: Any] = [
            "userId": wedding.userId,
            "brideName": wedding.brideName,
            "groomName": wedding.groomName,
            "weddingDate": Timestamp(date: wedding.weddingDate),
            "totalBudget": wedding.totalBudget,
            "spentBudget": wedding.spentBudget,
            "venueLocation": wedding.venueLocation,
            "weddingStyle": wedding.weddingStyle.rawValue,
            "guestCount": wedding.guestCount,
            "vendors": wedding.vendors.map { vendor -> [String: Any] in
                return [
                    "id": vendor.id,
                    "category": vendor.category.rawValue,
                    "name": vendor.name,
                    "contactPhone": vendor.contactPhone,
                    "contactEmail": vendor.contactEmail,
                    "quotedPrice": vendor.quotedPrice,
                    "paidAmount": vendor.paidAmount,
                    "notes": vendor.notes,
                    "status": vendor.status.rawValue,
                    "isBooked": vendor.isBooked
                ]
            },
            "tasks": wedding.tasks.map { task -> [String: Any] in
                return [
                    "id": task.id,
                    "title": task.title,
                    "category": task.category.rawValue,
                    "dueDate": Timestamp(date: task.dueDate),
                    "isCompleted": task.isCompleted,
                    "priority": task.priority.rawValue,
                    "notes": task.notes
                ]
            },
            "createdAt": Timestamp(date: wedding.createdAt),
            "updatedAt": Timestamp(date: wedding.updatedAt)
        ]
        
        try await db.collection("weddings").document(wedding.id).setData(data)
        print("✅ Wedding saved for: \(wedding.brideName) & \(wedding.groomName)")
    }
    
    // MARK: - Fetch Wedding
    func fetchWedding(userId: String) async throws -> WeddingModel? {
        let snapshot = try await db.collection("weddings")
            .whereField("userId", isEqualTo: userId)
            .limit(to: 1)
            .getDocuments()
        
        guard let document = snapshot.documents.first else {
            print("⚠️ No wedding found for user: \(userId)")
            return nil
        }
        
        return WeddingModel.fromFirestore(id: document.documentID, data: document.data())
    }

    // MARK: - Fetch User Profile
    func fetchUserProfile(uid: String) async throws -> UserModel? {
        let doc = try await db.collection("users").document(uid).getDocument()
        
        guard let data = doc.data() else {
            print("⚠️ No user data found for uid: \(uid)")
            return nil
        }

        return UserModel(
            id: uid,
            brideName: data["brideName"] as? String ?? "",
            groomName: data["groomName"] as? String ?? "",
            email: data["email"] as? String ?? "",
            phone: data["phone"] as? String ?? "",
            weddingDate: (data["weddingDate"] as? Timestamp)?.dateValue() ?? Date(),
            totalBudget: data["totalBudget"] as? String ?? "",
            venueLocation: data["venueLocation"] as? String ?? "",
            weddingStyle: UserModel.WeddingStyle(rawValue: data["weddingStyle"] as? String ?? "") ?? .ballroom,
            createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        )
    }
}
