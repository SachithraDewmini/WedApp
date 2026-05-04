//
//  VendorDetailView.swift
//  WedPlan
//

import SwiftUI
import MapKit
import FirebaseFirestore

struct VendorDetailView: View {
    let vendor: VendorModel
    @ObservedObject var vendorVM: VendorViewModel
    @Environment(\.dismiss) var dismiss
    @State private var showingDeleteAlert = false
    @State private var editedStatus: VendorBookingStatus
    @State private var editedPaidAmount: String
    @State private var isUpdating = false
    @State private var showFullMap = false
    @State private var showEditPaidAmount = false
    @State private var currentPaidAmount: Double  // Add local state for paid amount
    
    init(vendor: VendorModel, vendorVM: VendorViewModel) {
        self.vendor = vendor
        self.vendorVM = vendorVM
        _editedStatus = State(initialValue: vendor.status)
        _editedPaidAmount = State(initialValue: "\(Int(vendor.paidAmount))")
        _currentPaidAmount = State(initialValue: vendor.paidAmount)
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // MARK: - Category Header
                    categoryHeader
                    
                    // MARK: - Contact Information
                    contactInfoCard
                    
                    // MARK: - Pricing (Total Price & Editable Paid Amount)
                    pricingCard
                    
                    // MARK: - Location with Map
                    if let location = vendor.location {
                        locationCard(location: location)
                    }
                    
                    // MARK: - Booking Status (Editable)
                    bookingStatusCard
                    
                    // MARK: - Notes
                    if let notes = vendor.notes {
                        notesCard(notes: notes)
                    }
                    
                    // MARK: - Delete Button
                    deleteButton
                }
                .padding(24)
            }
            .background(AppColors.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(AppColors.primary)
                }
            }
            .alert("Delete Vendor", isPresented: $showingDeleteAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Delete", role: .destructive) {
                    Task {
                        await vendorVM.deleteVendor(vendorId: vendor.id, weddingId: vendor.weddingId)
                        dismiss()
                    }
                }
            } message: {
                Text("Are you sure you want to delete this vendor? This action cannot be undone.")
            }
            .overlay {
                if isUpdating {
                    Color.black.opacity(0.3)
                        .ignoresSafeArea()
                        .overlay {
                            VStack(spacing: 16) {
                                ProgressView()
                                    .scaleEffect(1.5)
                                    .tint(.white)
                                Text("Updating...")
                                    .font(.system(size: 14))
                                    .foregroundColor(.white)
                            }
                            .padding(24)
                            .background(Color.black.opacity(0.75))
                            .cornerRadius(16)
                        }
                }
            }
            .sheet(isPresented: $showFullMap) {
                if let coordinate = vendor.locationCoordinate {
                    FullMapView(
                        latitude: coordinate.latitude,
                        longitude: coordinate.longitude,
                        title: vendor.businessName,
                        address: vendor.location ?? ""
                    )
                }
            }
            .sheet(isPresented: $showEditPaidAmount) {
                EditPaidAmountSheet(
                    currentAmount: currentPaidAmount,
                    onSave: { newAmount in
                        updatePaidAmount(newAmount)
                    }
                )
            }
        }
    }
    
    // MARK: - Category Header
    @ViewBuilder
    private var categoryHeader: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color(hex: vendor.category.color).opacity(0.15))
                    .frame(width: 80, height: 80)
                
                Image(systemName: vendor.category.icon)
                    .font(.system(size: 35))
                    .foregroundColor(Color(hex: vendor.category.color))
            }
            
            Text(vendor.businessName)
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(AppColors.textPrimary)
                .multilineTextAlignment(.center)
            
            Text(vendor.category.rawValue)
                .font(.system(size: 14))
                .foregroundColor(AppColors.textSecondary)
            
            // Rating Stars
            HStack(spacing: 4) {
                ForEach(1...5, id: \.self) { star in
                    Image(systemName: star <= vendor.rating ? "star.fill" : "star")
                        .font(.system(size: 16))
                        .foregroundColor(star <= vendor.rating ? .yellow : Color.gray.opacity(0.4))
                }
            }
        }
        .padding(.top, 20)
    }
    
    // MARK: - Contact Information Card
    @ViewBuilder
    private var contactInfoCard: some View {
        VendorDetailCard(title: "Contact Information", icon: "phone.fill") {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "phone.fill")
                        .frame(width: 24)
                        .foregroundColor(AppColors.primary)
                    Text(vendor.phone)
                        .font(.system(size: 15))
                    Spacer()
                    Button(action: {
                        if let url = URL(string: "tel://\(vendor.phone)") {
                            UIApplication.shared.open(url)
                        }
                    }) {
                        Text("Call")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 6)
                            .background(AppColors.primary)
                            .cornerRadius(15)
                    }
                }
                
                if let email = vendor.email, !email.isEmpty {
                    HStack {
                        Image(systemName: "envelope.fill")
                            .frame(width: 24)
                            .foregroundColor(AppColors.primary)
                        Text(email)
                            .font(.system(size: 15))
                        Spacer()
                        Button(action: {
                            if let url = URL(string: "mailto:\(email)") {
                                UIApplication.shared.open(url)
                            }
                        }) {
                            Text("Email")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.white)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 6)
                                .background(AppColors.primary)
                                .cornerRadius(15)
                        }
                    }
                }
                
                if let contactPerson = vendor.contactPerson, !contactPerson.isEmpty {
                    HStack {
                        Image(systemName: "person.fill")
                            .frame(width: 24)
                            .foregroundColor(AppColors.primary)
                        Text(contactPerson)
                            .font(.system(size: 15))
                    }
                }
            }
        }
    }
    
    // MARK: - Pricing Card (Total Price & Editable Paid Amount)
    @ViewBuilder
    private var pricingCard: some View {
        VendorDetailCard(title: "Pricing", icon: "lkr.square.fill") {
            VStack(alignment: .leading, spacing: 12) {
                // Total Price
                HStack {
                    Text("Total Price:")
                        .foregroundColor(AppColors.textSecondary)
                    Spacer()
                    Text("LKR \(Int(vendor.price).formatted())")
                        .fontWeight(.semibold)
                        .foregroundColor(AppColors.textPrimary)
                }
                
                Divider()
                
                // Paid Amount (Editable) - Using currentPaidAmount for display
                HStack {
                    Text("Paid Amount:")
                        .foregroundColor(AppColors.textSecondary)
                    Spacer()
                    Text("LKR \(Int(currentPaidAmount).formatted())")
                        .fontWeight(.semibold)
                        .foregroundColor(AppColors.success)
                    
                    Button(action: { showEditPaidAmount = true }) {
                        Image(systemName: "pencil.circle.fill")
                            .font(.system(size: 20))
                            .foregroundColor(AppColors.primary)
                    }
                }
                
                if vendor.status == .deposit || (vendor.price - currentPaidAmount) > 0 {
                    Divider()
                    let remaining = vendor.price - currentPaidAmount
                    HStack {
                        Text("Remaining:")
                            .foregroundColor(AppColors.textSecondary)
                        Spacer()
                        Text("LKR \(Int(remaining).formatted())")
                            .fontWeight(.semibold)
                            .foregroundColor(remaining > 0 ? .orange : AppColors.success)
                    }
                }
                
                // Payment Status
                let paymentStatus = getPaymentStatus()
                HStack {
                    Text("Payment Status:")
                        .foregroundColor(AppColors.textSecondary)
                    Spacer()
                    Text(paymentStatus)
                        .fontWeight(.semibold)
                        .foregroundColor(getPaymentStatusColor())
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(getPaymentStatusColor().opacity(0.1))
                        .cornerRadius(8)
                }
            }
        }
    }
    
    private func getPaymentStatus() -> String {
        if currentPaidAmount >= vendor.price {
            return "Fully Paid"
        } else if currentPaidAmount > 0 {
            return "Partially Paid"
        } else {
            return "Not Paid"
        }
    }
    
    private func getPaymentStatusColor() -> Color {
        if currentPaidAmount >= vendor.price {
            return Color(hex: "#2E7D32")
        } else if currentPaidAmount > 0 {
            return Color(hex: "#FF9800")
        } else {
            return Color(hex: "#C62828")
        }
    }
    
    // MARK: - Location Card with Map
    @ViewBuilder
    private func locationCard(location: String) -> some View {
        VendorDetailCard(title: "Location", icon: "location.fill") {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "mappin.circle.fill")
                        .foregroundColor(AppColors.primary)
                        .frame(width: 24)
                    Text(location)
                        .font(.system(size: 14))
                        .lineLimit(2)
                }
                
                // Show mini map if coordinate exists
                if let coordinate = vendor.locationCoordinate {
                    Button(action: { showFullMap = true }) {
                        ZStack(alignment: .bottomTrailing) {
                            MiniMapView(
                                latitude: coordinate.latitude,
                                longitude: coordinate.longitude,
                                title: vendor.businessName
                            )
                            .frame(height: 180)
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(AppColors.inputBorder, lineWidth: 1)
                            )
                            
                            // Map overlay icon
                            Image(systemName: "arrow.up.left.and.arrow.down.right")
                                .font(.system(size: 12))
                                .foregroundColor(.white)
                                .padding(8)
                                .background(Color.black.opacity(0.6))
                                .clipShape(Circle())
                                .padding(8)
                        }
                    }
                    .buttonStyle(PlainButtonStyle())
                    
                    Text("Tap map to view full screen")
                        .font(.system(size: 11))
                        .foregroundColor(AppColors.textLight)
                        .frame(maxWidth: .infinity, alignment: .center)
                } else {
                    // If no coordinates, show address only
                    Button(action: {
                        let encodedAddress = location.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                        if let url = URL(string: "http://maps.apple.com/?q=\(encodedAddress)") {
                            UIApplication.shared.open(url)
                        }
                    }) {
                        HStack {
                            Spacer()
                            Text("Open in Maps")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(AppColors.primary)
                            Image(systemName: "arrow.up.right.square")
                                .font(.system(size: 14))
                                .foregroundColor(AppColors.primary)
                            Spacer()
                        }
                        .padding(.vertical, 8)
                        .background(AppColors.primary.opacity(0.1))
                        .cornerRadius(8)
                    }
                }
            }
        }
    }
    
    // MARK: - Booking Status Card (Editable)
    @ViewBuilder
    private var bookingStatusCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 16))
                    .foregroundColor(AppColors.primary)
                Text("Booking Status")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(AppColors.textSecondary)
            }
            
            HStack(spacing: 12) {
                ForEach(VendorBookingStatus.allCases, id: \.self) { statusOption in
                    BookingStatusEditChip(
                        status: statusOption,
                        isSelected: editedStatus == statusOption,
                        isUpdating: isUpdating,
                        onTap: {
                            if editedStatus != statusOption {
                                editedStatus = statusOption
                                updateVendorStatus()
                            }
                        }
                    )
                }
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.04), radius: 8, y: 2)
    }
    
    // MARK: - Notes Card
    @ViewBuilder
    private func notesCard(notes: String) -> some View {
        VendorDetailCard(title: "Notes", icon: "note.text") {
            Text(notes)
                .font(.system(size: 14))
                .foregroundColor(AppColors.textSecondary)
        }
    }
    
    // MARK: - Delete Button
    @ViewBuilder
    private var deleteButton: some View {
        Button(action: { showingDeleteAlert = true }) {
            HStack {
                Image(systemName: "trash.fill")
                Text("Delete Vendor")
            }
            .font(.system(size: 16, weight: .medium))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(AppColors.error)
            .cornerRadius(16)
        }
        .padding(.top, 8)
    }
    
    // MARK: - Update Vendor Status
    private func updateVendorStatus() {
        Task {
            isUpdating = true
            
            var updatedVendor = vendor
            updatedVendor.status = editedStatus
            updatedVendor.updatedAt = Date()
            
            await vendorVM.updateVendor(updatedVendor)
            
            isUpdating = false
        }
    }
    
    // MARK: - Update Paid Amount
    private func updatePaidAmount(_ newAmount: Double) {
        Task {
            isUpdating = true
            
            var updatedVendor = vendor
            updatedVendor.paidAmount = newAmount
            updatedVendor.updatedAt = Date()
            
            await vendorVM.updateVendor(updatedVendor)
            
            // Update local state immediately
            await MainActor.run {
                currentPaidAmount = newAmount
                isUpdating = false
            }
        }
    }
}

// MARK: - Vendor Detail Card
struct VendorDetailCard<Content: View>: View {
    let title: String
    let icon: String
    let content: Content
    
    init(title: String, icon: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundColor(AppColors.primary)
                    .frame(width: 28)
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(AppColors.textSecondary)
            }
            
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.04), radius: 8, y: 2)
    }
}

// MARK: - Booking Status Edit Chip
struct BookingStatusEditChip: View {
    let status: VendorBookingStatus
    let isSelected: Bool
    let isUpdating: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            Text(status.rawValue)
                .font(.system(size: 13, weight: .medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(isSelected ? Color(hex: status.color) : AppColors.inputFill)
                .foregroundColor(isSelected ? .white : AppColors.textPrimary)
                .cornerRadius(20)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(isSelected ? Color.clear : AppColors.inputBorder, lineWidth: 1)
                )
        }
        .disabled(isUpdating)
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Edit Paid Amount Sheet
struct EditPaidAmountSheet: View {
    let currentAmount: Double
    let onSave: (Double) -> Void
    @Environment(\.dismiss) var dismiss
    @State private var amount = ""
    @State private var showError = false
    
    var body: some View {
        NavigationView {
            Form {
                Section {
                    HStack {
                        Text("LKR")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(AppColors.textSecondary)
                        TextField("Enter amount", text: $amount)
                            .keyboardType(.decimalPad)
                            .font(.system(size: 16))
                    }
                } header: {
                    Text("Paid Amount")
                } footer: {
                    Text("Current paid amount: LKR \(Int(currentAmount).formatted())")
                }
                
                if showError {
                    Text("Please enter a valid amount")
                        .foregroundColor(AppColors.error)
                        .font(.system(size: 13))
                }
            }
            .navigationTitle("Update Paid Amount")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveAmount()
                    }
                }
            }
            .onAppear {
                amount = "\(Int(currentAmount))"
            }
        }
    }
    
    private func saveAmount() {
        guard let amountValue = Double(amount.replacingOccurrences(of: ",", with: "")) else {
            showError = true
            return
        }
        
        if amountValue < 0 {
            showError = true
            return
        }
        
        onSave(amountValue)
        dismiss()
    }
}

// MARK: - Full Map View
struct FullMapView: View {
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
