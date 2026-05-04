//
//  EventFullMapView.swift
//  WedPlan
//

import SwiftUI
import MapKit

struct EventFullMapView: View {
    let latitude: Double
    let longitude: Double
    let title: String
    let address: String
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            Map {
                Marker(title, coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: longitude))
                Annotation(title, coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: longitude)) {
                    VStack {
                        Image(systemName: "mappin.circle.fill")
                            .font(.system(size: 30))
                            .foregroundColor(AppColors.primary)
                        Text(title)
                            .font(.caption)
                            .padding(4)
                            .background(Color.white)
                            .cornerRadius(8)
                    }
                }
            }
            .mapControls {
                MapUserLocationButton()
                MapCompass()
                MapScaleView()
            }
            .navigationTitle("Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(AppColors.primary)
                }
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: {
                        let url = URL(string: "http://maps.apple.com/?ll=\(latitude),\(longitude)&q=\(title)")!
                        UIApplication.shared.open(url)
                    }) {
                        Label("Directions", systemImage: "car.fill")
                    }
                }
            }
        }
    }
}
