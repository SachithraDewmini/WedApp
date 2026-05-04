//
//  VendorListView.swift
//  WedPlan
//

import SwiftUI
import MapKit
import FirebaseFirestore

struct VendorListView: View {
    @EnvironmentObject var weddingVM: WeddingViewModel
    @StateObject private var vendorVM = VendorViewModel()
    @State private var showAddVendor = false
    @State private var selectedFilter: VendorFilter = .all
    @State private var selectedVendorForDetail: VendorModel?
    @State private var showFullMapView = false
    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var selectedMapVendor: VendorModel?
    
    enum VendorFilter: String, CaseIterable {
        case all = "All"
        case booked = "Booked"
        case deposit = "Deposit"
        case enquired = "Enquired"
    }
    
    // Get vendors with valid location coordinates
    private var vendorsWithLocation: [VendorModel] {
        vendorVM.vendors.filter { $0.locationCoordinate != nil }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: 16) {
                        // Stats Row
                        HStack(spacing: 0) {
                            StatCard(value: vendorVM.bookedCount, label: "Booked", color: Color(hex: "#2E7D32"))
                            StatCard(value: vendorVM.depositCount, label: "Deposit", color: Color(hex: "#2196F3"))
                            StatCard(value: vendorVM.enquiredCount, label: "Enquired", color: Color(hex: "#FF9800"))
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 12)
                        
                        // Map Card - Shows all vendor locations
                        if !vendorsWithLocation.isEmpty {
                            MapCardView(
                                vendors: vendorsWithLocation,
                                onTapMap: { showFullMapView = true },
                                onSelectVendor: { vendor in
                                    selectedVendorForDetail = vendor
                                }
                            )
                            .padding(.horizontal, 20)
                        }
                        
                        // Search Bar
                        HStack {
                            Image(systemName: "magnifyingglass")
                                .foregroundColor(AppColors.textLight)
                                .font(.system(size: 16))
                            TextField("Search vendors...", text: $vendorVM.searchText)
                                .font(.system(size: 15))
                            if !vendorVM.searchText.isEmpty {
                                Button(action: { vendorVM.searchText = "" }) {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(AppColors.textLight)
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(Color.white)
                        .cornerRadius(12)
                        .shadow(color: Color.black.opacity(0.04), radius: 4, x: 0, y: 2)
                        .padding(.horizontal, 20)
                        
                        // Filter Pills - Status
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(VendorFilter.allCases, id: \.self) { filter in
                                    FilterPill(
                                        title: filter.rawValue,
                                        isSelected: selectedFilter == filter,
                                        color: AppColors.primary
                                    ) {
                                        withAnimation {
                                            selectedFilter = filter
                                            updateFilter()
                                        }
                                    }
                                }
                            }
                            .padding(.horizontal, 20)
                        }
                        
                        // Category Filter Pills
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(VendorCategory.allCases, id: \.self) { category in
                                    CategoryFilterPill(
                                        title: category.rawValue,
                                        icon: category.icon,
                                        isSelected: vendorVM.selectedCategory == category,
                                        color: Color(hex: category.color)
                                    ) {
                                        if vendorVM.selectedCategory == category {
                                            vendorVM.selectedCategory = nil
                                        } else {
                                            vendorVM.selectedCategory = category
                                        }
                                    }
                                }
                            }
                            .padding(.horizontal, 20)
                        }
                        
                        // Vendor List
                        if vendorVM.isLoading {
                            ProgressView()
                                .scaleEffect(1.2)
                                .padding(.top, 60)
                        } else if vendorVM.filteredVendors.isEmpty {
                            EmptyVendorView(onAddVendor: { showAddVendor = true })
                                .padding(.top, 40)
                        } else {
                            LazyVStack(spacing: 16) {
                                ForEach(vendorVM.filteredVendors) { vendor in
                                    VendorCard(vendor: vendor)
                                        .onTapGesture {
                                            selectedVendorForDetail = vendor
                                        }
                                }
                            }
                            .padding(.horizontal, 20)
                            .padding(.top, 16)
                            .padding(.bottom, 20)
                        }
                    }
                }
                .refreshable {
                    if let wedding = weddingVM.wedding {
                        await vendorVM.loadVendors(weddingId: wedding.id)
                    }
                }
            }
            .background(AppColors.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Vendors")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(AppColors.textPrimary)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showAddVendor = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .foregroundColor(AppColors.primary)
                            .font(.system(size: 22))
                    }
                }
            }
            .sheet(isPresented: $showAddVendor) {
                if let wedding = weddingVM.wedding {
                    AddVendorView(weddingId: wedding.id, vendorVM: vendorVM)
                }
            }
            .sheet(item: $selectedVendorForDetail) { vendor in
                VendorDetailView(vendor: vendor, vendorVM: vendorVM)
            }
            .sheet(isPresented: $showFullMapView) {
                FullMapSheet(vendors: vendorsWithLocation, vendorVM: vendorVM)
            }
            .task {
                if let wedding = weddingVM.wedding {
                    await vendorVM.loadVendors(weddingId: wedding.id)
                }
            }
            .onAppear {
                if let wedding = weddingVM.wedding {
                    Task {
                        await vendorVM.loadVendors(weddingId: wedding.id)
                    }
                }
            }
        }
    }
    
    private func updateFilter() {
        switch selectedFilter {
        case .all:
            vendorVM.selectedStatus = nil
        case .booked:
            vendorVM.selectedStatus = .booked
        case .deposit:
            vendorVM.selectedStatus = .deposit
        case .enquired:
            vendorVM.selectedStatus = .enquired
        }
    }
}

// MARK: - Map Card View
struct MapCardView: View {
    let vendors: [VendorModel]
    let onTapMap: () -> Void
    let onSelectVendor: (VendorModel) -> Void
    @State private var cameraPosition: MapCameraPosition
    
    init(vendors: [VendorModel], onTapMap: @escaping () -> Void, onSelectVendor: @escaping (VendorModel) -> Void) {
        self.vendors = vendors
        self.onTapMap = onTapMap
        self.onSelectVendor = onSelectVendor
        
        // Calculate center position for the map
        if let firstVendor = vendors.first, let coordinate = firstVendor.locationCoordinate {
            _cameraPosition = State(initialValue: .region(MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: coordinate.latitude, longitude: coordinate.longitude),
                span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
            )))
        } else {
            _cameraPosition = State(initialValue: .region(MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: 6.9271, longitude: 79.8612),
                span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
            )))
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Header
            HStack {
                Image(systemName: "map.fill")
                    .font(.system(size: 14))
                    .foregroundColor(AppColors.primary)
                Text("Vendor Locations")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(AppColors.textPrimary)
                Spacer()
                Text("\(vendors.count) vendors")
                    .font(.system(size: 12))
                    .foregroundColor(AppColors.textSecondary)
                Button(action: onTapMap) {
                    Text("See All")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(AppColors.primary)
                }
            }
            
            // Map
            Map(position: $cameraPosition) {
                ForEach(vendors, id: \.id) { vendor in
                    if let coordinate = vendor.locationCoordinate {
                        Annotation(vendor.businessName, coordinate: CLLocationCoordinate2D(
                            latitude: coordinate.latitude,
                            longitude: coordinate.longitude
                        )) {
                            MapMarkerPin(vendor: vendor)
                                .onTapGesture {
                                    onSelectVendor(vendor)
                                }
                        }
                    }
                }
            }
            .frame(height: 180)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(AppColors.inputBorder, lineWidth: 1)
            )
            .onTapGesture {
                onTapMap()
            }
        }
        .padding(12)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
    }
}

// MARK: - Stat Card
struct StatCard: View {
    let value: Int
    let label: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundColor(color)
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .speakable("\(label): \(value)")
    }
}

// MARK: - Filter Pill
struct FilterPill: View {
    let title: String
    let isSelected: Bool
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(isSelected ? .white : AppColors.textSecondary)
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
                .background(isSelected ? color : AppColors.inputFill)
                .cornerRadius(20)
        }
    }
}

// MARK: - Category Filter Pill
struct CategoryFilterPill: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12))
                Text(title)
                    .font(.system(size: 13, weight: .medium))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(isSelected ? color : AppColors.inputFill)
            .foregroundColor(isSelected ? .white : AppColors.textPrimary)
            .cornerRadius(20)
        }
    }
}

// MARK: - Vendor Card
struct VendorCard: View {
    let vendor: VendorModel
    
    var body: some View {
        HStack(spacing: 16) {
            // Category Icon
            ZStack {
                Circle()
                    .fill(Color(hex: vendor.category.color).opacity(0.12))
                    .frame(width: 56, height: 56)
                
                Image(systemName: vendor.category.icon)
                    .font(.system(size: 24))
                    .foregroundColor(Color(hex: vendor.category.color))
            }
            
            VStack(alignment: .leading, spacing: 6) {
                Text(vendor.businessName)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(AppColors.textPrimary)
                
                Text(vendor.category.rawValue)
                    .font(.system(size: 13))
                    .foregroundColor(AppColors.textSecondary)
                
                // Rating Stars
                HStack(spacing: 3) {
                    ForEach(1...5, id: \.self) { star in
                        Image(systemName: star <= vendor.rating ? "star.fill" : "star")
                            .font(.system(size: 11))
                            .foregroundColor(star <= vendor.rating ? .yellow : Color.gray.opacity(0.3))
                    }
                }
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 6) {
                Text("LKR \(Int(vendor.price).formatted())")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(AppColors.textPrimary)
                
                Text(vendor.status.rawValue)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(Color(hex: vendor.status.color))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 3)
                    .background(Color(hex: vendor.status.color).opacity(0.1))
                    .cornerRadius(12)
                
                // Location indicator
                if vendor.locationCoordinate != nil {
                    HStack(spacing: 4) {
                        Image(systemName: "location.fill")
                            .font(.system(size: 10))
                            .foregroundColor(.green)
                        Text("Has Location")
                            .font(.system(size: 10))
                            .foregroundColor(.green)
                    }
                }
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(vendor.businessName), \(vendor.category.rawValue)")
        .accessibilityValue("Rating: \(vendor.rating) stars. Price: \(Int(vendor.price)) LKR. Status: \(vendor.status.rawValue).")
        .speakable("\(vendor.businessName). \(vendor.category.rawValue). Rating: \(vendor.rating) stars. Price: \(Int(vendor.price)) LKR. Status: \(vendor.status.rawValue).")
    }
}

// MARK: - Empty Vendor View
struct EmptyVendorView: View {
    let onAddVendor: () -> Void
    
    var body: some View {
        VStack(spacing: 24) {
            ZStack {
                Circle()
                    .fill(AppColors.primary.opacity(0.1))
                    .frame(width: 100, height: 100)
                
                Image(systemName: "storefront.slash.fill")
                    .font(.system(size: 45))
                    .foregroundColor(AppColors.primary)
            }
            
            Text("No Vendors Yet")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(AppColors.textPrimary)
            
            Text("Add your first vendor to start\nmanaging your wedding services")
                .font(.system(size: 14))
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)
            
            Button(action: onAddVendor) {
                HStack {
                    Image(systemName: "plus.circle.fill")
                    Text("Add Vendor")
                }
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(AppColors.primary)
                .cornerRadius(25)
            }
            .speakable("Add your first vendor to start managing your wedding services")
        }
        .frame(maxWidth: .infinity)
        .padding(40)
    }
}

// MARK: - Map Marker Pin
struct MapMarkerPin: View {
    let vendor: VendorModel
    @State private var isPressed = false
    
    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Circle()
                    .fill(Color(hex: vendor.category.color))
                    .frame(width: 36, height: 36)
                    .shadow(color: Color.black.opacity(0.2), radius: 2, x: 0, y: 1)
                    .scaleEffect(isPressed ? 1.1 : 1.0)
                    .animation(.spring(response: 0.3), value: isPressed)
                
                Image(systemName: vendor.category.icon)
                    .font(.system(size: 16))
                    .foregroundColor(.white)
            }
            .onTapGesture {
                isPressed = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    isPressed = false
                }
            }
            
            // Triangle pointer
            Triangle()
                .fill(Color(hex: vendor.category.color))
                .frame(width: 12, height: 8)
                .offset(y: -2)
        }
    }
}

// MARK: - Triangle Shape
struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}

// MARK: - Full Map Sheet
struct FullMapSheet: View {
    let vendors: [VendorModel]
    @ObservedObject var vendorVM: VendorViewModel
    @Environment(\.dismiss) var dismiss
    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var selectedVendor: VendorModel?
    @State private var showVendorDetail = false
    
    var body: some View {
        NavigationView {
            ZStack {
                if vendors.isEmpty {
                    VStack(spacing: 20) {
                        Image(systemName: "map.slash")
                            .font(.system(size: 60))
                            .foregroundColor(AppColors.inputBorder)
                        Text("No vendor locations available")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(AppColors.textSecondary)
                        Text("Add locations to vendors to see them on map")
                            .font(.system(size: 14))
                            .foregroundColor(AppColors.textLight)
                    }
                } else {
                    Map(position: $cameraPosition) {
                        ForEach(vendors, id: \.id) { vendor in
                            if let coordinate = vendor.locationCoordinate {
                                Annotation(vendor.businessName, coordinate: CLLocationCoordinate2D(
                                    latitude: coordinate.latitude,
                                    longitude: coordinate.longitude
                                )) {
                                    MapMarkerPin(vendor: vendor)
                                        .onTapGesture {
                                            selectedVendor = vendor
                                            showVendorDetail = true
                                        }
                                }
                            }
                        }
                    }
                    .mapControls {
                        MapUserLocationButton()
                        MapCompass()
                        MapScaleView()
                    }
                    .onAppear {
                        if let firstVendor = vendors.first,
                           let coordinate = firstVendor.locationCoordinate {
                            cameraPosition = .region(MKCoordinateRegion(
                                center: CLLocationCoordinate2D(
                                    latitude: coordinate.latitude,
                                    longitude: coordinate.longitude
                                ),
                                span: MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1)
                            ))
                        }
                    }
                }
            }
            .navigationTitle("All Vendor Locations")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(AppColors.primary)
                }
            }
            .sheet(isPresented: $showVendorDetail) {
                if let vendor = selectedVendor {
                    VendorDetailView(vendor: vendor, vendorVM: vendorVM)
                }
            }
        }
    }
}
