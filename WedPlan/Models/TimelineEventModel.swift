//
//  TimelineEventModel.swift
//  WedPlan
//

import Foundation
import FirebaseFirestore
import SwiftUI

struct TimelineEventModel: Identifiable, Codable {
    @DocumentID var id: String?
    var weddingId: String
    var userId: String
    var title: String
    var time: Date
    var description: String
    var location: String
    var category: EventCategory
    var icon: String
    var createdAt: Date
    var updatedAt: Date
    
    init(id: String? = nil, weddingId: String, userId: String, title: String, time: Date, description: String, location: String, category: EventCategory, icon: String, createdAt: Date = Date(), updatedAt: Date = Date()) {
        self.id = id
        self.weddingId = weddingId
        self.userId = userId
        self.title = title
        self.time = time
        self.description = description
        self.location = location
        self.category = category
        self.icon = icon
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
    
    enum EventCategory: String, Codable, CaseIterable {
        case bride = "Bride"
        case groom = "Groom"
        case common = "Both"
        
        var displayName: String {
            switch self {
            case .bride: return "Bride's Schedule"
            case .groom: return "Groom's Schedule"
            case .common: return "Common / Both"
            }
        }
        
        var icon: String {
            switch self {
            case .bride: return "person.fill"
            case .groom: return "person.fill"
            case .common: return "person.2.fill"
            }
        }
        
        var color: Color {
            switch self {
            case .bride: return .pink
            case .groom: return .blue
            case .common: return .purple
            }
        }
    }
}

// MARK: - Firestore Mapping
extension TimelineEventModel {
    
    func toFirestore() -> [String: Any] {
        return [
            "weddingId": weddingId,
            "userId": userId,
            "title": title,
            "time": Timestamp(date: time),
            "description": description,
            "location": location,
            "category": category.rawValue,
            "icon": icon,
            "createdAt": Timestamp(date: createdAt),
            "updatedAt": Timestamp(date: updatedAt)
        ]
    }
    
    static func fromFirestore(id: String, data: [String: Any]) -> TimelineEventModel? {
        guard let weddingId = data["weddingId"] as? String,
              let userId = data["userId"] as? String,
              let title = data["title"] as? String,
              let timeStamp = data["time"] as? Timestamp,
              let description = data["description"] as? String,
              let location = data["location"] as? String,
              let categoryRaw = data["category"] as? String,
              let category = EventCategory(rawValue: categoryRaw),
              let icon = data["icon"] as? String,
              let createdAt = (data["createdAt"] as? Timestamp)?.dateValue(),
              let updatedAt = (data["updatedAt"] as? Timestamp)?.dateValue()
        else {
            print("❌ Failed to parse TimelineEventModel: missing required fields")
            return nil
        }
        
        return TimelineEventModel(
            id: id,
            weddingId: weddingId,
            userId: userId,
            title: title,
            time: timeStamp.dateValue(),
            description: description,
            location: location,
            category: category,
            icon: icon,
            createdAt: createdAt,
            updatedAt: updatedAt
        )
    }
}
