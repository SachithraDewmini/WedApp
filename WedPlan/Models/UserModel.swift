//
//  UserModel.swift
//  WedPlan
//
//  Created by COBSCCOMP242P-057 on 2026-04-04.
//

import Foundation

struct UserModel: Codable, Identifiable {
    var id: String           // Firebase UID
    var brideName: String
    var groomName: String
    var email: String
    var phone: String
    var weddingDate: Date
    var totalBudget: String
    var venueLocation: String
    var weddingStyle: WeddingStyle
    var createdAt: Date

    enum WeddingStyle: String, Codable, CaseIterable {
        case ballroom  = "Ballroom / Grand Hall"
        case garden    = "Garden / Outdoor"
        case church    = "Church / Chapel"
        case rooftop   = "Rooftop / Modern"

        var subtitle: String {
            switch self {
            case .ballroom: return "Elegant & timeless"
            case .garden:   return "Natural & romantic"
            case .church:   return "Classic & sacred"
            case .rooftop:  return "Contemporary & chic"
            }
        }

        var icon: String {
            switch self {
            case .ballroom: return "🏛️"
            case .garden:   return "🌿"
            case .church:   return "⛪"
            case .rooftop:  return "🏙️"
            }
        }
    }
}
