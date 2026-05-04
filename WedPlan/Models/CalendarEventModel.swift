//
//  CalendarEventModel.swift
//  WedPlan
//

import Foundation
import FirebaseFirestore
import SwiftUI

struct CalendarEventModel: Identifiable, Codable {
    var id: String
    var userId: String
    var weddingId: String
    var title: String
    var category: EventCategory
    var date: Date
    var location: String?
    var locationCoordinate: GeoPoint?
    var notes: String?
    var reminderMinutes: Int?
    var isSyncedToiOS: Bool
    var ekEventIdentifier: String?
    var createdAt: Date
    var updatedAt: Date
    
    enum EventCategory: String, Codable, CaseIterable {
        case fitting = "Fitting"
        case tasting = "Tasting"
        case meeting = "Meeting"
        case rehearsal = "Rehearsal"
        case payment = "Payment"
        case other = "Other"
        
        var icon: String {
            switch self {
            case .fitting: return "tshirt.fill"
            case .tasting: return "fork.knife"
            case .meeting: return "person.2.fill"
            case .rehearsal: return "theatermasks.fill"
            case .payment: return "creditcard.fill"
            case .other: return "bell.fill"
            }
        }
        
        var colorHex: String {
            switch self {
            case .fitting: return "#FF69B4"
            case .tasting: return "#FF9800"
            case .meeting: return "#2196F3"
            case .rehearsal: return "#9B59B6"
            case .payment: return "#4CAF50"
            case .other: return "#607D8B"
            }
        }
    }
}

// MARK: - Extension for Color
extension CalendarEventModel.EventCategory {
    var color: Color {
        switch self {
        case .fitting: return Color(hex: "#FF69B4")
        case .tasting: return Color(hex: "#FF9800")
        case .meeting: return Color(hex: "#2196F3")
        case .rehearsal: return Color(hex: "#9B59B6")
        case .payment: return Color(hex: "#4CAF50")
        case .other: return Color(hex: "#607D8B")
        }
    }
}

// MARK: - Firestore Mapping
extension CalendarEventModel {
    func toFirestore() -> [String: Any] {
        var data: [String: Any] = [
            "userId": userId,
            "weddingId": weddingId,
            "title": title,
            "category": category.rawValue,
            "date": Timestamp(date: date),
            "location": location ?? "",
            "notes": notes ?? "",
            "reminderMinutes": reminderMinutes ?? 0,
            "isSyncedToiOS": isSyncedToiOS,
            "ekEventIdentifier": ekEventIdentifier ?? "",
            "createdAt": Timestamp(date: createdAt),
            "updatedAt": Timestamp(date: updatedAt)
        ]
        
        // Fix: Explicitly handle GeoPoint? to avoid coercion warning
        if let coordinate = locationCoordinate {
            data["locationCoordinate"] = coordinate
        } else {
            data["locationCoordinate"] = NSNull()
        }
        
        return data
    }
    
    static func fromFirestore(id: String, data: [String: Any]) -> CalendarEventModel? {
        let userId = (data["userId"] as? String) ?? (data["userid"] as? String) ?? ""
        let weddingId = (data["weddingId"] as? String) ?? (data["weddingid"] as? String) ?? ""
        
        guard let title = data["title"] as? String,
              let categoryRaw = data["category"] as? String,
              let category = EventCategory(rawValue: categoryRaw),
              let dateTimestamp = data["date"] as? Timestamp,
              let isSyncedToiOS = data["isSyncedToiOS"] as? Bool,
              let createdAt = (data["createdAt"] as? Timestamp)?.dateValue(),
              let updatedAt = (data["updatedAt"] as? Timestamp)?.dateValue()
        else { return nil }
        
        let date = dateTimestamp.dateValue()
        
        return CalendarEventModel(
            id: id,
            userId: userId,
            weddingId: weddingId,
            title: title,
            category: category,
            date: date,
            location: data["location"] as? String,
            locationCoordinate: data["locationCoordinate"] as? GeoPoint,
            notes: data["notes"] as? String,
            reminderMinutes: data["reminderMinutes"] as? Int,
            isSyncedToiOS: isSyncedToiOS,
            ekEventIdentifier: data["ekEventIdentifier"] as? String,
            createdAt: createdAt,
            updatedAt: updatedAt
        )
    }
}
