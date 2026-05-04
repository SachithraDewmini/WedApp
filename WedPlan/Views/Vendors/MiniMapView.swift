//
//  MiniMapView.swift
//  WedPlan
//

import SwiftUI
import MapKit

struct MiniMapView: View {
    let latitude: Double
    let longitude: Double
    let title: String
    
    var body: some View {
        Map(initialPosition: .region(MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: latitude, longitude: longitude),
            span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
        ))) {
            Marker(title, coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: longitude))
        }
        .disabled(true)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppColors.inputBorder, lineWidth: 1)
        )
    }
}
