//
//  WeddingModel.swift
//  WedPlan
//
//  Created by COBSCCOMP242P-057 on 2026-04-04.
//

import Foundation
import FirebaseFirestore

struct WeddingModel: Codable, Identifiable {
    var id: String                          // Firestore document ID
    var userId: String                      // Firebase Auth UID
    var brideName: String
    var groomName: String
    var weddingDate: Date
    var totalBudget: Double
    var spentBudget: Double
    var venueLocation: String
    var weddingStyle: UserModel.WeddingStyle
    var guestCount: Int
    var vendors: [Vendor]
    var tasks: [WeddingTask]
    var createdAt: Date
    var updatedAt: Date
    
    // Vendor counts (to be updated from external source)
    var bookedVendorsCount: Int = 0
    var pendingVendorsCount: Int = 0

    // Computed
    var remainingBudget: Double { totalBudget - spentBudget }
    var budgetPercentageUsed: Double { totalBudget > 0 ? (spentBudget / totalBudget) * 100 : 0 }
    var daysUntilWedding: Int {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let weddingDay = calendar.startOfDay(for: weddingDate)
        let components = calendar.dateComponents([.day], from: today, to: weddingDay)
        return components.day ?? 0
    }
    var completedTasksCount: Int { tasks.filter { $0.isCompleted }.count }
    var taskProgress: Double { tasks.isEmpty ? 0 : Double(completedTasksCount) / Double(tasks.count) }
    
    // Coding keys for Codable conformance
    enum CodingKeys: String, CodingKey {
        case id, userId, brideName, groomName, weddingDate, totalBudget, spentBudget
        case venueLocation, weddingStyle, guestCount, vendors, tasks, createdAt, updatedAt
        case bookedVendorsCount, pendingVendorsCount
    }
}

// MARK: - Vendor
struct Vendor: Codable, Identifiable {
    var id: String
    var category: VendorCategory
    var name: String
    var contactPhone: String
    var contactEmail: String
    var quotedPrice: Double
    var paidAmount: Double
    var notes: String
    var status: VendorStatus
    var isBooked: Bool

    enum VendorCategory: String, Codable, CaseIterable {
        case photography  = "Photography"
        case catering     = "Catering"
        case flowers      = "Flowers"
        case music        = "Music / DJ"
        case makeup       = "Makeup & Hair"
        case transport    = "Transport"
        case cake         = "Wedding Cake"
        case decoration   = "Decoration"
        case other        = "Other"

        var icon: String {
            switch self {
            case .photography: return "camera.fill"
            case .catering:    return "fork.knife"
            case .flowers:     return "leaf.fill"
            case .music:       return "music.note"
            case .makeup:      return "sparkles"
            case .transport:   return "car.fill"
            case .cake:        return "birthday.cake.fill"
            case .decoration:  return "star.fill"
            case .other:       return "ellipsis.circle.fill"
            }
        }
    }

    enum VendorStatus: String, Codable {
        case pending    = "Pending"
        case confirmed  = "Confirmed"
        case cancelled  = "Cancelled"
    }
}

// MARK: - Wedding Task
struct WeddingTask: Codable, Identifiable {
    var id: String
    var title: String
    var category: TaskCategory
    var dueDate: Date
    var isCompleted: Bool
    var priority: Priority
    var notes: String

    enum TaskCategory: String, Codable, CaseIterable {
        case venue       = "Venue"
        case catering    = "Catering"
        case attire      = "Attire"
        case photography = "Photography"
        case music       = "Music"
        case flowers     = "Flowers"
        case legal       = "Legal"
        case honeymoon   = "Honeymoon"
        case other       = "Other"
    }

    enum Priority: String, Codable {
        case high   = "High"
        case medium = "Medium"
        case low    = "Low"

        var color: String {
            switch self {
            case .high:   return "#C62828"
            case .medium: return "#E65100"
            case .low:    return "#2E7D32"
            }
        }
    }
}

// MARK: - Firestore Mapping
extension WeddingModel {
    func toFirestore() -> [String: Any] {
        return [
            "userId":       userId,
            "brideName":    brideName,
            "groomName":    groomName,
            "weddingDate":  Timestamp(date: weddingDate),
            "totalBudget":  totalBudget,
            "spentBudget":  spentBudget,
            "venueLocation": venueLocation,
            "weddingStyle": weddingStyle.rawValue,
            "guestCount":   guestCount,
            "vendors":      vendors.map { v -> [String: Any] in
                [
                    "id":           v.id,
                    "category":     v.category.rawValue,
                    "name":         v.name,
                    "contactPhone": v.contactPhone,
                    "contactEmail": v.contactEmail,
                    "quotedPrice":  v.quotedPrice,
                    "paidAmount":   v.paidAmount,
                    "notes":        v.notes,
                    "status":       v.status.rawValue,
                    "isBooked":     v.isBooked
                ]
            },
            "tasks": tasks.map { t -> [String: Any] in
                [
                    "id":          t.id,
                    "title":       t.title,
                    "category":    t.category.rawValue,
                    "dueDate":     Timestamp(date: t.dueDate),
                    "isCompleted": t.isCompleted,
                    "priority":    t.priority.rawValue,
                    "notes":       t.notes
                ]
            },
            "createdAt":  Timestamp(date: createdAt),
            "updatedAt":  Timestamp(date: updatedAt)
        ]
    }

    static func fromFirestore(id: String, data: [String: Any]) -> WeddingModel? {
        guard
            let userId       = data["userId"] as? String,
            let brideName    = data["brideName"] as? String,
            let groomName    = data["groomName"] as? String,
            let weddingDateTs = data["weddingDate"] as? Timestamp,
            let totalBudget  = data["totalBudget"] as? Double,
            let spentBudget  = data["spentBudget"] as? Double,
            let venueLocation = data["venueLocation"] as? String,
            let weddingStyleRaw = data["weddingStyle"] as? String,
            let weddingStyle = UserModel.WeddingStyle(rawValue: weddingStyleRaw),
            let guestCount   = data["guestCount"] as? Int
        else { return nil }

        // Parse vendors
        let vendorsData = data["vendors"] as? [[String: Any]] ?? []
        let vendors: [Vendor] = vendorsData.compactMap { v in
            guard
                let id       = v["id"] as? String,
                let catRaw   = v["category"] as? String,
                let category = Vendor.VendorCategory(rawValue: catRaw),
                let name     = v["name"] as? String,
                let statusRaw = v["status"] as? String,
                let status   = Vendor.VendorStatus(rawValue: statusRaw)
            else { return nil }
            return Vendor(
                id: id, category: category, name: name,
                contactPhone: v["contactPhone"] as? String ?? "",
                contactEmail: v["contactEmail"] as? String ?? "",
                quotedPrice:  v["quotedPrice"] as? Double ?? 0,
                paidAmount:   v["paidAmount"] as? Double ?? 0,
                notes:        v["notes"] as? String ?? "",
                status: status,
                isBooked:     v["isBooked"] as? Bool ?? false
            )
        }

        // Parse tasks
        let tasksData = data["tasks"] as? [[String: Any]] ?? []
        let tasks: [WeddingTask] = tasksData.compactMap { t in
            guard
                let id       = t["id"] as? String,
                let title    = t["title"] as? String,
                let catRaw   = t["category"] as? String,
                let category = WeddingTask.TaskCategory(rawValue: catRaw),
                let dueDateTs = t["dueDate"] as? Timestamp,
                let priorityRaw = t["priority"] as? String,
                let priority = WeddingTask.Priority(rawValue: priorityRaw)
            else { return nil }
            return WeddingTask(
                id: id, title: title, category: category,
                dueDate:     dueDateTs.dateValue(),
                isCompleted: t["isCompleted"] as? Bool ?? false,
                priority: priority,
                notes:       t["notes"] as? String ?? ""
            )
        }

        return WeddingModel(
            id: id, userId: userId,
            brideName: brideName, groomName: groomName,
            weddingDate:   weddingDateTs.dateValue(),
            totalBudget:   totalBudget,
            spentBudget:   spentBudget,
            venueLocation: venueLocation,
            weddingStyle:  weddingStyle,
            guestCount:    guestCount,
            vendors:       vendors,
            tasks:         tasks,
            createdAt:     (data["createdAt"] as? Timestamp)?.dateValue() ?? Date(),
            updatedAt:     (data["updatedAt"] as? Timestamp)?.dateValue() ?? Date(),
            bookedVendorsCount: data["bookedVendorsCount"] as? Int ?? 0,
            pendingVendorsCount: data["pendingVendorsCount"] as? Int ?? 0
        )
    }
}
