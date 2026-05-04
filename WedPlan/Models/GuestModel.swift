//
//  GuestModel.swift
//  WedPlan
//

import Foundation
import FirebaseFirestore

struct GuestModel: Identifiable, Codable {
    var id: String
    var userId: String
    var weddingId: String
    var fullName: String
    var photoURL: String?
    var side: GuestSide
    var phoneNumber: String
    var email: String?
    var partySize: Int
    var status: RSVPStatus
    var isVIP: Bool
    var dietaryRestrictions: String?
    var tableNumber: Int?
    var notes: String?
    var createdAt: Date
    var updatedAt: Date
    
    enum GuestSide: String, Codable, CaseIterable {
        case bride = "Bride's"
        case groom = "Groom's"
        case both = "Both"
    }
    
    enum RSVPStatus: String, Codable, CaseIterable {
        case confirmed = "Confirmed"
        case pending = "Pending"
        case declined = "Declined"
        
        var color: String {
            switch self {
            case .confirmed: return "#2E7D32"
            case .pending: return "#FF9800"
            case .declined: return "#C62828"
            }
        }
        
        var icon: String {
            switch self {
            case .confirmed: return "checkmark.circle.fill"
            case .pending: return "clock.fill"
            case .declined: return "xmark.circle.fill"
            }
        }
    }
}

// MARK: - Firestore Mapping
extension GuestModel {
    func toFirestore() -> [String: Any] {
        return [
            "userId": userId,
            "weddingId": weddingId,
            "fullName": fullName,
            "photoURL": photoURL ?? "",
            "side": side.rawValue,
            "phoneNumber": phoneNumber,
            "email": email ?? "",
            "partySize": partySize,
            "status": status.rawValue,
            "isVIP": isVIP,
            "dietaryRestrictions": dietaryRestrictions ?? "",
            "tableNumber": tableNumber ?? 0,
            "notes": notes ?? "",
            "createdAt": Timestamp(date: createdAt),
            "updatedAt": Timestamp(date: updatedAt)
        ]
    }
    
    static func fromFirestore(id: String, data: [String: Any]) -> GuestModel? {
        // Support both "userId" and "userID" (Firebase sometimes uses uppercase)
        let userId = (data["userId"] as? String) ?? (data["userID"] as? String) ?? ""
        
        guard let weddingId = data["weddingId"] as? String,
              let fullName = data["fullName"] as? String,
              let sideRaw = data["side"] as? String,
              let side = GuestSide(rawValue: sideRaw) ?? GuestSide(rawValue: sideRaw.capitalized),
              let phoneNumber = data["phoneNumber"] as? String,
              let partySize = data["partySize"] as? Int,
              let statusRaw = (data["status"] as? String)?.capitalized,
              let status = RSVPStatus(rawValue: statusRaw),
              let createdAt = (data["createdAt"] as? Timestamp)?.dateValue(),
              let updatedAt = (data["updatedAt"] as? Timestamp)?.dateValue()
        else {
            print("❌ Failed to parse guest: missing required fields")
            return nil
        }
        
        // Get isVIP - handle both Bool and String cases
        let isVIP: Bool
        if let vipBool = data["isVIP"] as? Bool {
            isVIP = vipBool
        } else if let vipString = data["isVIP"] as? String {
            isVIP = vipString.lowercased() == "true"
        } else {
            isVIP = false
        }
        
        return GuestModel(
            id: id,
            userId: userId,
            weddingId: weddingId,
            fullName: fullName,
            photoURL: data["photoURL"] as? String,
            side: side,
            phoneNumber: phoneNumber,
            email: data["email"] as? String,
            partySize: partySize,
            status: status,
            isVIP: isVIP,
            dietaryRestrictions: data["dietaryRestrictions"] as? String,
            tableNumber: data["tableNumber"] as? Int,
            notes: data["notes"] as? String,
            createdAt: createdAt,
            updatedAt: updatedAt
        )
    }
}
