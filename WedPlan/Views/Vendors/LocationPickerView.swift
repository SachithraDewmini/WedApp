//
//  LocationPickerView.swift
//  WedPlan
//

import SwiftUI
import MapKit
import CoreLocation

struct LocationPickerView: View {
    @Binding var selectedLocation: String
    @Binding var selectedCoordinate: CLLocationCoordinate2D?
    @Environment(\.dismiss) var dismiss
    @State private var searchText = ""
    @State private var searchResults: [MKMapItem] = []
    @State private var cameraPosition: MapCameraPosition = .region(MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 6.9271, longitude: 79.8612),
        span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
    ))
    @State private var selectedMapItem: MKMapItem?
    @State private var isSearching = false
    @FocusState private var isSearchFocused: Bool
    
    var body: some View {
        NavigationView {
            ZStack {
                // Map View
                Map(position: $cameraPosition, selection: $selectedMapItem) {
                    UserAnnotation()
                    
                    // Show all search results as markers
                    ForEach(searchResults, id: \.self) { item in
                        Marker(item.name ?? "Location", coordinate: item.placemark.coordinate)
                            .tag(item)
                    }
                    
                    // Show selected location marker
                    if let coordinate = selectedCoordinate {
                        Marker(selectedLocation.isEmpty ? "Selected Location" : selectedLocation,
                               coordinate: coordinate)
                            .tint(.green)
                    }
                }
                .mapControls {
                    MapUserLocationButton()
                    MapCompass()
                    MapScaleView()
                }
                .onTapGesture { location in
                    // Dismiss keyboard when tapping on map
                    isSearchFocused = false
                }
                .overlay(alignment: .top) {
                    VStack {
                        // Search Bar
                        HStack {
                            Image(systemName: "magnifyingglass")
                                .foregroundColor(.gray)
                            TextField("Search for a location...", text: $searchText)
                                .textFieldStyle(.plain)
                                .focused($isSearchFocused)
                                .onSubmit {
                                    searchLocations()
                                }
                            
                            if !searchText.isEmpty {
                                Button(action: {
                                    searchText = ""
                                    searchResults = []
                                }) {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.gray)
                                }
                            }
                        }
                        .padding(12)
                        .background(.white)
                        .cornerRadius(12)
                        .shadow(radius: 5)
                        .padding(.horizontal)
                        
                        // Search Results List
                        if !searchResults.isEmpty && !isSearching {
                            ScrollView {
                                VStack(alignment: .leading, spacing: 0) {
                                    ForEach(searchResults, id: \.self) { item in
                                        SearchResultRow(item: item)
                                            .onTapGesture {
                                                selectLocation(item)
                                                isSearchFocused = false
                                            }
                                        
                                        if item != searchResults.last {
                                            Divider()
                                        }
                                    }
                                }
                                .background(.white)
                                .cornerRadius(12)
                                .shadow(radius: 5)
                            }
                            .frame(maxHeight: 200)
                            .padding(.horizontal)
                        }
                        
                        // Loading indicator
                        if isSearching {
                            HStack {
                                ProgressView()
                                    .scaleEffect(0.8)
                                Text("Searching...")
                                    .font(.system(size: 14))
                                    .foregroundColor(.gray)
                            }
                            .padding(12)
                            .background(.white)
                            .cornerRadius(12)
                            .shadow(radius: 5)
                            .padding(.horizontal)
                        }
                    }
                    .padding(.top, 8)
                }
                .overlay(alignment: .bottom) {
                    if selectedCoordinate != nil {
                        VStack(spacing: 12) {
                            HStack {
                                Image(systemName: "location.fill")
                                    .foregroundColor(AppColors.primary)
                                Text(selectedLocation.isEmpty ? "Location selected" : selectedLocation)
                                    .font(.system(size: 14))
                                    .lineLimit(2)
                                Spacer()
                                Button(action: {
                                    selectedCoordinate = nil
                                    selectedLocation = ""
                                }) {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.gray)
                                }
                            }
                            .padding(16)
                            .background(.white)
                            .cornerRadius(12)
                            .shadow(radius: 5)
                            
                            Button(action: { dismiss() }) {
                                Text("Confirm Location")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 50)
                                    .background(AppColors.primary)
                                    .cornerRadius(12)
                            }
                        }
                        .padding(.horizontal)
                        .padding(.bottom, 20)
                    }
                }
            }
            .navigationTitle("Select Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(AppColors.primary)
                }
                ToolbarItem(placement: .keyboard) {
                    Button("Done") {
                        isSearchFocused = false
                    }
                }
            }
            .onAppear {
                // Request location permission
                let locationManager = CLLocationManager()
                locationManager.requestWhenInUseAuthorization()
            }
        }
    }
    
    private func searchLocations() {
        guard !searchText.isEmpty else { return }
        
        isSearching = true
        searchResults = []
        
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = searchText
        request.region = MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 6.9271, longitude: 79.8612),
            span: MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1)
        )
        
        let search = MKLocalSearch(request: request)
        search.start { response, error in
            DispatchQueue.main.async {
                isSearching = false
                
                if let error = error {
                    print("Search error: \(error.localizedDescription)")
                    return
                }
                
                if let response = response {
                    searchResults = response.mapItems
                    
                    // If there are results, center map on the first result
                    if let firstItem = response.mapItems.first {
                        let coordinate = firstItem.placemark.coordinate
                        withAnimation {
                            cameraPosition = .region(MKCoordinateRegion(
                                center: coordinate,
                                span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
                            ))
                        }
                    }
                }
            }
        }
    }
    
    private func selectLocation(_ item: MKMapItem) {
        selectedMapItem = item
        selectedCoordinate = item.placemark.coordinate
        
        // Get address
        let placemark = item.value(forKey: "placemark") as? CLPlacemark
        let addressComponents = [
            placemark?.name,
            placemark?.locality,
            placemark?.administrativeArea,
            placemark?.country
        ].compactMap { $0 }
        
        selectedLocation = addressComponents.isEmpty ? (item.name ?? "Selected location") : addressComponents.joined(separator: ", ")
        
        // Center map on selected location with animation
        if let coordinate = selectedCoordinate {
            withAnimation {
                cameraPosition = .region(MKCoordinateRegion(
                    center: coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                ))
            }
        }
        
        // Clear search results
        searchResults = []
        searchText = ""
    }
}

// MARK: - Search Result Row
struct SearchResultRow: View {
    let item: MKMapItem
    
    var body: some View {
        HStack {
            Image(systemName: "mappin.circle.fill")
                .foregroundColor(AppColors.primary)
                .font(.system(size: 24))
            
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name ?? "Unknown")
                    .font(.system(size: 15, weight: .medium))
                
                let placemark = item.value(forKey: "placemark") as? CLPlacemark
                let address = [
                    placemark?.locality,
                    placemark?.administrativeArea
                ].compactMap { $0 }.joined(separator: ", ")
                Text(address.isEmpty ? "Location" : address)
                    .font(.system(size: 12))
                    .foregroundColor(.gray)
                    .lineLimit(1)
            }
            
            Spacer()
        }
        .padding(.vertical, 10)
        .padding(.horizontal)
    }
}
