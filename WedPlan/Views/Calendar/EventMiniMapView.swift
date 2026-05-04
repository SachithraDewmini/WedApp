//
//  EventMiniMapView.swift
//  WedPlan
//

import SwiftUI
import MapKit

struct EventMiniMapView: View {
    let latitude: Double
    let longitude: Double
    let title: String
    
    var body: some View {
        Map {
            Marker(title, coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: longitude))
        }
        .mapStyle(.standard)
        .disabled(true)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppColors.inputBorder, lineWidth: 1)
        )
        .frame(height: 160)
    }
}
