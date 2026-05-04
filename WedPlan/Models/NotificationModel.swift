//
//  NotificationModel.swift
//  WedPlan
//

import Foundation
import FirebaseFirestore

struct NotificationModel: Identifiable, Codable {
    var id: String
    var userId: String
    var title: String
    var message: String
    var category: String
    var timestamp: Date
    var isRead: Bool
    
    func toFirestore() -> [String: Any] {
        return [
            "userId": userId,
            "title": title,
            "message": message,
            "category": category,
            "timestamp": Timestamp(date: timestamp),
            "isRead": isRead
        ]
    }
    
    static func fromFirestore(id: String, data: [String: Any]) -> NotificationModel? {
        guard let userId = data["userId"] as? String,
              let title = data["title"] as? String,
              let message = data["message"] as? String,
              let timestamp = (data["timestamp"] as? Timestamp)?.dateValue() else {
            return nil
        }
        
        return NotificationModel(
            id: id,
            userId: userId,
            title: title,
            message: message,
            category: (data["category"] as? String) ?? "general",
            timestamp: timestamp,
            isRead: (data["isRead"] as? Bool) ?? false
        )
    }
}
