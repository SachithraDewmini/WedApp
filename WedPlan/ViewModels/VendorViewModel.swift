//
//  VendorViewModel.swift
//  WedPlan
//

import Foundation
import SwiftUI
import Combine

@MainActor
class VendorViewModel: ObservableObject {
    @Published var vendors: [VendorModel] = []
    @Published var isLoading = false
    @Published var errorMessage = ""
    @Published var searchText = ""
    @Published var selectedCategory: VendorCategory?
    @Published var selectedStatus: VendorBookingStatus?
    
    private let vendorService = VendorService.shared
    
    var filteredVendors: [VendorModel] {
        var filtered = vendors
        
        if !searchText.isEmpty {
            filtered = filtered.filter { $0.businessName.localizedCaseInsensitiveContains(searchText) }
        }
        
        if let category = selectedCategory {
            filtered = filtered.filter { $0.category == category }
        }
        
        if let status = selectedStatus {
            filtered = filtered.filter { $0.status == status }
        }
        
        return filtered
    }
    
    var totalBudget: Double {
        vendors.reduce(0) { $0 + $1.price }
    }
    
    var totalPaid: Double {
        vendors.reduce(0) { $0 + $1.paidAmount }
    }
    
    var bookedCount: Int {
        vendors.filter { $0.status == .booked }.count
    }
    
    var depositCount: Int {
        vendors.filter { $0.status == .deposit }.count
    }
    
    var enquiredCount: Int {
        vendors.filter { $0.status == .enquired }.count
    }
    
    func loadVendors(weddingId: String) async {
        isLoading = true
        errorMessage = ""
        
        print("📦 VendorVM: Loading vendors for weddingId: \(weddingId)")
        
        do {
            vendors = try await vendorService.fetchVendors(weddingId: weddingId)
            print("📦 VendorVM: Loaded \(vendors.count) vendors")
            print("📦 VendorVM: Booked: \(bookedCount), Deposit: \(depositCount), Enquired: \(enquiredCount)")
        } catch {
            errorMessage = error.localizedDescription
            print("❌ VendorVM loadVendors error: \(error)")
        }
        
        isLoading = false
    }
    
    func addVendor(_ vendor: VendorModel) async {
        isLoading = true
        
        do {
            try await vendorService.addVendor(vendor)
            if vendor.status == .booked {
                WeddingNotificationService.shared.notifyVendorBooked(name: vendor.businessName)
            }
            await loadVendors(weddingId: vendor.weddingId)
            print("📦 VendorVM: Vendor added successfully")
        } catch {
            errorMessage = error.localizedDescription
            print("❌ VendorVM addVendor error: \(error)")
        }
        
        isLoading = false
    }
    
    func updateVendor(_ vendor: VendorModel) async {
        isLoading = true
        
        do {
            try await vendorService.updateVendor(vendor)
            if vendor.status == .booked {
                WeddingNotificationService.shared.notifyVendorBooked(name: vendor.businessName)
            }
            await loadVendors(weddingId: vendor.weddingId)
            print("📦 VendorVM: Vendor updated successfully")
        } catch {
            errorMessage = error.localizedDescription
            print("❌ VendorVM updateVendor error: \(error)")
        }
        
        isLoading = false
    }
    
    func deleteVendor(vendorId: String, weddingId: String) async {
        isLoading = true
        
        do {
            try await vendorService.deleteVendor(vendorId: vendorId)
            await loadVendors(weddingId: weddingId)
            print("📦 VendorVM: Vendor deleted successfully")
        } catch {
            errorMessage = error.localizedDescription
            print("❌ VendorVM deleteVendor error: \(error)")
        }
        
        isLoading = false
    }
}
