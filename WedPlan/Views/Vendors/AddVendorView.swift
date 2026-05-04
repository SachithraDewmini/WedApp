//
//  AddVendorView.swift
//  WedPlan
//

import SwiftUI
import FirebaseAuth
import CoreLocation
import FirebaseFirestore

struct AddVendorView: View {
    let weddingId: String
    @ObservedObject var vendorVM: VendorViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var selectedCategory: VendorCategory = .venue
    @State private var businessName = ""
    @State private var contactPerson = ""
    @State private var phone = ""
    @State private var email = ""
    @State private var totalPrice = ""
    @State private var paidAmount = ""
    @State private var rating = 0
    @State private var location = ""
    @State private var locationCoordinate: CLLocationCoordinate2D?
    @State private var notes = ""
    @State private var selectedStatus: VendorBookingStatus = .enquired
    @State private var showLocationPicker = false
    @State private var isExpanded = false
    
    private let mainCategories: [VendorCategory] = [.venue, .catering, .photography, .flowers, .music]
    private let moreCategories: [VendorCategory] = [.makeup, .transport, .cake, .decoration, .other]
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    
                    // MARK: - Category Section
                    categorySection
                    
                    // MARK: - Business Name
                    businessNameSection
                    
                    // MARK: - Contact Information
                    contactSection
                    
                    // MARK: - Pricing Section (Total Price & Paid Amount)
                    pricingSection
                    
                    // MARK: - Rating
                    ratingSection
                    
                    // MARK: - Location with Map Picker
                    locationSection
                    
                    // MARK: - Booking Status
                    bookingStatusSection
                    
                    // MARK: - Notes
                    notesSection
                    
                    // MARK: - Save Button
                    saveButton
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 20)
            }
            .background(AppColors.background.ignoresSafeArea())
            .navigationTitle("Add Vendor")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(AppColors.primary)
                }
            }
            .sheet(isPresented: $showLocationPicker) {
                LocationPickerView(
                    selectedLocation: $location,
                    selectedCoordinate: $locationCoordinate
                )
            }
        }
    }
    
    // MARK: - Category Section
    @ViewBuilder
    private var categorySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Category")
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(AppColors.textSecondary)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(mainCategories, id: \.self) { category in
                        CategoryButton(
                            title: category.rawValue,
                            icon: category.icon,
                            isSelected: selectedCategory == category,
                            color: Color(hex: category.color)
                        ) {
                            selectedCategory = category
                        }
                    }
                    
                    Button(action: { isExpanded.toggle() }) {
                        HStack(spacing: 4) {
                            Text("Other +")
                                .font(.system(size: 14, weight: .medium))
                            Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                                .font(.system(size: 12))
                        }
                        .foregroundColor(AppColors.primary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(AppColors.primary.opacity(0.1))
                        .cornerRadius(20)
                    }
                }
            }
            
            if isExpanded {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(moreCategories, id: \.self) { category in
                            CategoryButton(
                                title: category.rawValue,
                                icon: category.icon,
                                isSelected: selectedCategory == category,
                                color: Color(hex: category.color)
                            ) {
                                selectedCategory = category
                            }
                        }
                    }
                }
                .padding(.top, 8)
                .transition(.opacity)
            }
        }
    }
    
    // MARK: - Business Name Section
    @ViewBuilder
    private var businessNameSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Business Name")
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(AppColors.textSecondary)
            
            TextField("Enter business name", text: $businessName)
                .font(.system(size: 16))
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(AppColors.inputFill)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(AppColors.inputBorder, lineWidth: 1)
                )
        }
    }
    
    // MARK: - Contact Section
    @ViewBuilder
    private var contactSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Contact Information")
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(AppColors.textSecondary)
            
            TextField("Contact Person", text: $contactPerson)
                .font(.system(size: 16))
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(AppColors.inputFill)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(AppColors.inputBorder, lineWidth: 1)
                )
            
            TextField("Phone Number", text: $phone)
                .keyboardType(.phonePad)
                .font(.system(size: 16))
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(AppColors.inputFill)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(AppColors.inputBorder, lineWidth: 1)
                )
            
            TextField("Email (Optional)", text: $email)
                .keyboardType(.emailAddress)
                .autocapitalization(.none)
                .font(.system(size: 16))
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(AppColors.inputFill)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(AppColors.inputBorder, lineWidth: 1)
                )
        }
    }
    
    // MARK: - Pricing Section (Total Price & Paid Amount)
    @ViewBuilder
    private var pricingSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Pricing")
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(AppColors.textSecondary)
            
            HStack(spacing: 16) {
                // Total Price
                VStack(alignment: .leading, spacing: 8) {
                    Text("Total Price")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(AppColors.textSecondary)
                    
                    HStack {
                        Text("LKR")
                            .foregroundColor(AppColors.textSecondary)
                        TextField("0", text: $totalPrice)
                            .keyboardType(.decimalPad)
                            .font(.system(size: 16))
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .background(AppColors.inputFill)
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(AppColors.inputBorder, lineWidth: 1)
                    )
                }
                .frame(maxWidth: .infinity)
                
                // Paid Amount
                VStack(alignment: .leading, spacing: 8) {
                    Text("Paid Amount")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(AppColors.textSecondary)
                    
                    HStack {
                        Text("LKR")
                            .foregroundColor(AppColors.textSecondary)
                        TextField("0", text: $paidAmount)
                            .keyboardType(.decimalPad)
                            .font(.system(size: 16))
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .background(AppColors.inputFill)
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(AppColors.inputBorder, lineWidth: 1)
                    )
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
    
    // MARK: - Rating Section
    @ViewBuilder
    private var ratingSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Rating")
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(AppColors.textSecondary)
            
            HStack(spacing: 12) {
                ForEach(1...5, id: \.self) { star in
                    Image(systemName: star <= rating ? "star.fill" : "star")
                        .font(.system(size: 32))
                        .foregroundColor(star <= rating ? .yellow : Color.white)
                        .shadow(color: .gray.opacity(0.3), radius: 1, x: 0, y: 1)
                        .onTapGesture {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                rating = star
                            }
                        }
                }
            }
            .padding(.vertical, 8)
        }
    }
    
    // MARK: - Location Section with Map Picker
    @ViewBuilder
    private var locationSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Location")
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(AppColors.textSecondary)
            
            Button(action: { showLocationPicker = true }) {
                HStack {
                    Image(systemName: "map.fill")
                        .foregroundColor(AppColors.primary)
                    Text(location.isEmpty ? "Select Location on Map" : location)
                        .foregroundColor(location.isEmpty ? AppColors.textLight : AppColors.textPrimary)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14))
                        .foregroundColor(AppColors.textLight)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(AppColors.inputFill)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(AppColors.inputBorder, lineWidth: 1)
                )
            }
            
            if !location.isEmpty && locationCoordinate != nil {
                HStack {
                    Image(systemName: "location.fill")
                        .foregroundColor(.green)
                    Text("Location selected")
                        .font(.system(size: 12))
                        .foregroundColor(.green)
                    Spacer()
                    Button(action: {
                        location = ""
                        locationCoordinate = nil
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.gray)
                    }
                }
                .padding(.top, 4)
            }
        }
    }
    
    // MARK: - Booking Status Section
    @ViewBuilder
    private var bookingStatusSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Booking Status")
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(AppColors.textSecondary)
            
            HStack(spacing: 12) {
                ForEach([VendorBookingStatus.enquired, .deposit, .booked], id: \.self) { status in
                    BookingStatusChip(
                        title: status.rawValue,
                        isSelected: selectedStatus == status,
                        color: Color(hex: status.color)
                    ) {
                        selectedStatus = status
                    }
                }
            }
        }
    }
    
    // MARK: - Notes Section
    @ViewBuilder
    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Notes")
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(AppColors.textSecondary)
            
            TextField("Additional notes...", text: $notes, axis: .vertical)
                .lineLimit(3...6)
                .font(.system(size: 14))
                .padding(16)
                .background(AppColors.inputFill)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(AppColors.inputBorder, lineWidth: 1)
                )
        }
    }
    
    // MARK: - Save Button
    @ViewBuilder
    private var saveButton: some View {
        Button(action: saveVendor) {
            Text("Save Vendor")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .background(isFormValid ? AppColors.primary : AppColors.primary.opacity(0.5))
                .cornerRadius(12)
        }
        .disabled(!isFormValid)
        .padding(.top, 8)
        .padding(.bottom, 20)
    }
    
    private var isFormValid: Bool {
        !businessName.isEmpty && !totalPrice.isEmpty && !phone.isEmpty
    }
    
    private func saveVendor() {
        guard let userId = Auth.auth().currentUser?.uid,
              let totalPriceValue = Double(totalPrice.replacingOccurrences(of: ",", with: "")),
              let paidAmountValue = Double(paidAmount.replacingOccurrences(of: ",", with: ""))
        else { return }
        
        let geoPoint: GeoPoint?
        if let coord = locationCoordinate {
            geoPoint = GeoPoint(latitude: coord.latitude, longitude: coord.longitude)
        } else {
            geoPoint = nil
        }
        
        let vendor = VendorModel(
            id: UUID().uuidString,
            userId: userId,
            weddingId: weddingId,
            category: selectedCategory,
            businessName: businessName,
            contactPerson: contactPerson.isEmpty ? nil : contactPerson,
            phone: phone,
            email: email.isEmpty ? nil : email,
            price: totalPriceValue,
            paidAmount: paidAmountValue,
            rating: rating,
            location: location.isEmpty ? nil : location,
            locationCoordinate: geoPoint,
            notes: notes.isEmpty ? nil : notes,
            status: selectedStatus,
            createdAt: Date(),
            updatedAt: Date()
        )
        
        Task {
            await vendorVM.addVendor(vendor)
            dismiss()
        }
    }
}

// MARK: - Category Button
struct CategoryButton: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 14))
                Text(title)
                    .font(.system(size: 14, weight: .medium))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(isSelected ? color : AppColors.inputFill)
            .foregroundColor(isSelected ? .white : AppColors.textPrimary)
            .cornerRadius(20)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Booking Status Chip
struct BookingStatusChip: View {
    let title: String
    let isSelected: Bool
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(isSelected ? color : AppColors.inputFill)
                .foregroundColor(isSelected ? .white : AppColors.textPrimary)
                .cornerRadius(25)
        }
        .buttonStyle(PlainButtonStyle())
    }
}
