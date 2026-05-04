//
//  ExpenseModel.swift
//  WedPlan
//
//  Created by COBSCCOMP242P-057 on 2026-04-04.
//

import Foundation
import FirebaseFirestore

struct ExpenseModel: Identifiable, Codable {
    var id: String
    var userId: String
    var weddingId: String
    var category: ExpenseCategory
    var amount: Double
    var status: PaymentStatus
    var date: Date
    var notes: String
    var vendorName: String?
    var receiptURL: String?
    var createdAt: Date
    var updatedAt: Date
    
    enum ExpenseCategory: String, Codable, CaseIterable {
        case venue = "Venue"
        case jewelry = "Jewelry"
        case catering = "Catering"
        case photography = "Photography"
        case flowers = "Flowers"
        case music = "Music"
        case attire = "Attire"
        case makeup = "Makeup & Hair"
        case transport = "Transport"
        case other = "Other"
        
        var icon: String {
            switch self {
            case .venue: return "building.2.fill"
            case .jewelry: return "sparkles"
            case .catering: return "fork.knife"
            case .photography: return "camera.fill"
            case .flowers: return "leaf.fill"
            case .music: return "music.note"
            case .attire: return "tshirt.fill"
            case .makeup: return "face.smiling"
            case .transport: return "car.fill"
            case .other: return "ellipsis.circle.fill"
            }
        }
        
        var color: String {
            switch self {
            case .venue: return "#B5002A"
            case .jewelry: return "#FFD700"
            case .catering: return "#FF6B6B"
            case .photography: return "#4ECDC4"
            case .flowers: return "#95E77E"
            case .music: return "#9B59B6"
            case .attire: return "#E74C3C"
            case .makeup: return "#FF69B4"
            case .transport: return "#3498DB"
            case .other: return "#95A5A6"
            }
        }
    }
    
    enum PaymentStatus: String, Codable, CaseIterable {
        case paid = "Paid"
        case partial = "Partial"
        case pending = "Pending"
        
        var color: String {
            switch self {
            case .paid: return "#2E7D32"
            case .partial: return "#FF9800"
            case .pending: return "#C62828"
            }
        }
    }
}

// MARK: - Firestore Mapping
extension ExpenseModel {
    func toFirestore() -> [String: Any] {
        return [
            "userId": userId,
            "weddingId": weddingId,
            "category": category.rawValue,
            "amount": amount,
            "status": status.rawValue,
            "date": Timestamp(date: date),
            "notes": notes,
            "vendorName": vendorName ?? "",
            "receiptURL": receiptURL ?? "",
            "createdAt": Timestamp(date: createdAt),
            "updatedAt": Timestamp(date: updatedAt)
        ]
    }
    
    static func fromFirestore(id: String, data: [String: Any]) -> ExpenseModel? {
        guard let userId = data["userId"] as? String,
              let weddingId = data["weddingId"] as? String,
              let categoryRaw = data["category"] as? String,
              let category = ExpenseCategory(rawValue: categoryRaw),
              let amount = data["amount"] as? Double,
              let statusRaw = data["status"] as? String,
              let status = PaymentStatus(rawValue: statusRaw),
              let date = (data["date"] as? Timestamp)?.dateValue(),
              let notes = data["notes"] as? String,
              let createdAt = (data["createdAt"] as? Timestamp)?.dateValue(),
              let updatedAt = (data["updatedAt"] as? Timestamp)?.dateValue()
        else { return nil }
        
        return ExpenseModel(
            id: id,
            userId: userId,
            weddingId: weddingId,
            category: category,
            amount: amount,
            status: status,
            date: date,
            notes: notes,
            vendorName: data["vendorName"] as? String,
            receiptURL: data["receiptURL"] as? String,
            createdAt: createdAt,
            updatedAt: updatedAt
        )
    }
}
