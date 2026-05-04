//
//  VendorModel.swift
//  WedPlan
//

import Foundation
import FirebaseFirestore
import CoreLocation

// MARK: - Vendor Enums
enum VendorCategory: String, Codable, CaseIterable {
    case venue = "Venue"
    case catering = "Catering"
    case photography = "Photography"
    case flowers = "Flowers"
    case music = "Music / DJ"
    case makeup = "Makeup & Hair"
    case transport = "Transport"
    case cake = "Wedding Cake"
    case decoration = "Decoration"
    case other = "Other"
    
    var icon: String {
        switch self {
        case .venue: return "building.2.fill"
        case .catering: return "fork.knife"
        case .photography: return "camera.fill"
        case .flowers: return "leaf.fill"
        case .music: return "music.note"
        case .makeup: return "face.smiling"
        case .transport: return "car.fill"
        case .cake: return "birthday.cake.fill"
        case .decoration: return "sparkles"
        case .other: return "ellipsis.circle.fill"
        }
    }
    
    var color: String {
        switch self {
        case .venue: return "#B5002A"
        case .catering: return "#FF6B6B"
        case .photography: return "#4ECDC4"
        case .flowers: return "#95E77E"
        case .music: return "#9B59B6"
        case .makeup: return "#FF69B4"
        case .transport: return "#3498DB"
        case .cake: return "#FFD700"
        case .decoration: return "#E74C3C"
        case .other: return "#95A5A6"
        }
    }
}

enum VendorBookingStatus: String, Codable, CaseIterable {
    case enquired = "Enquired"
    case deposit = "Deposit Paid"
    case booked = "Booked"
    case cancelled = "Cancelled"
    
    var color: String {
        switch self {
        case .enquired: return "#FF9800"
        case .deposit: return "#2196F3"
        case .booked: return "#2E7D32"
        case .cancelled: return "#C62828"
        }
    }
}

// MARK: - Vendor Model
struct VendorModel: Identifiable, Codable {
    var id: String
    var userId: String
    var weddingId: String
    var category: VendorCategory
    var businessName: String
    var contactPerson: String?
    var phone: String
    var email: String?
    var price: Double
    var paidAmount: Double
    var rating: Int
    var location: String?
    var locationCoordinate: GeoPoint?
    var notes: String?
    var status: VendorBookingStatus
    var createdAt: Date
    var updatedAt: Date
}

// MARK: - Firestore Mapping
extension VendorModel {
    func toFirestore() -> [String: Any] {
        return [
            "userId": userId,
            "weddingId": weddingId,
            "category": category.rawValue,
            "businessName": businessName,
            "contactPerson": contactPerson ?? "",
            "phone": phone,
            "email": email ?? "",
            "price": price,
            "paidAmount": paidAmount,
            "rating": rating,
            "location": location ?? "",
            "locationCoordinate": locationCoordinate as Any,  // Fixed: Explicit cast to Any
            "notes": notes ?? "",
            "status": status.rawValue,
            "createdAt": Timestamp(date: createdAt),
            "updatedAt": Timestamp(date: updatedAt)
        ]
    }
    
    static func fromFirestore(id: String, data: [String: Any]) -> VendorModel? {
        let userId = (data["userId"] as? String) ?? (data["userid"] as? String) ?? ""
        
        guard let weddingId = data["weddingId"] as? String,
              let categoryRaw = data["category"] as? String,
              let category = VendorCategory(rawValue: categoryRaw),
              let businessName = data["businessName"] as? String,
              let phone = data["phone"] as? String,
              let price = data["price"] as? Double,
              let paidAmount = data["paidAmount"] as? Double,
              let rating = data["rating"] as? Int,
              let statusRaw = data["status"] as? String,
              let status = VendorBookingStatus(rawValue: statusRaw),
              let createdAt = (data["createdAt"] as? Timestamp)?.dateValue(),
              let updatedAt = (data["updatedAt"] as? Timestamp)?.dateValue()
        else {
            print("❌ Failed to parse vendor: missing required fields")
            return nil
        }
        
        return VendorModel(
            id: id,
            userId: userId,
            weddingId: weddingId,
            category: category,
            businessName: businessName,
            contactPerson: data["contactPerson"] as? String,
            phone: phone,
            email: data["email"] as? String,
            price: price,
            paidAmount: paidAmount,
            rating: rating,
            location: data["location"] as? String,
            locationCoordinate: data["locationCoordinate"] as? GeoPoint,
            notes: data["notes"] as? String,
            status: status,
            createdAt: createdAt,
            updatedAt: updatedAt
        )
    }
}
