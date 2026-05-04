//
//  VendorService.swift
//  WedPlan
//

import Foundation
import FirebaseFirestore
import FirebaseAuth

class VendorService {
    static let shared = VendorService()
    private let db = Firestore.firestore()
    
    // MARK: - Add Vendor
    func addVendor(_ vendor: VendorModel) async throws {
        print("📦 VendorService: Adding vendor: \(vendor.businessName)")
        try await db.collection("vendors").document(vendor.id).setData(vendor.toFirestore())
        print("📦 VendorService: Vendor added successfully")
    }
    
    // MARK: - Update Vendor
    func updateVendor(_ vendor: VendorModel) async throws {
        print("📦 VendorService: Updating vendor: \(vendor.businessName)")
        try await db.collection("vendors").document(vendor.id).updateData(vendor.toFirestore())
        print("📦 VendorService: Vendor updated successfully")
    }
    
    // MARK: - Delete Vendor
    func deleteVendor(vendorId: String) async throws {
        print("📦 VendorService: Deleting vendor: \(vendorId)")
        try await db.collection("vendors").document(vendorId).delete()
        print("📦 VendorService: Vendor deleted successfully")
    }
    
    // MARK: - Fetch All Vendors
    func fetchVendors(weddingId: String) async throws -> [VendorModel] {
        print("📦 VendorService: Fetching vendors for weddingId: \(weddingId)")
        
        if let currentUser = Auth.auth().currentUser {
            print("📦 Current user ID: \(currentUser.uid)")
        }
        
        let snapshot = try await db.collection("vendors")
            .whereField("weddingId", isEqualTo: weddingId)
            .getDocuments()
        
        print("📦 VendorService: Found \(snapshot.documents.count) vendor documents")
        
        for doc in snapshot.documents {
            print("   Document ID: \(doc.documentID)")
            print("   Data: \(doc.data())")
        }
        
        let vendors = snapshot.documents.compactMap { doc -> VendorModel? in
            let vendor = VendorModel.fromFirestore(id: doc.documentID, data: doc.data())
            if vendor == nil {
                print("⚠️ Failed to parse vendor document: \(doc.documentID)")
            }
            return vendor
        }
        
        print("📦 VendorService: Successfully parsed \(vendors.count) vendors")
        for vendor in vendors {
            print("   ✅ \(vendor.businessName) - \(vendor.category.rawValue) - \(vendor.status.rawValue)")
        }
        
        return vendors
    }
    
    // MARK: - Fetch Vendors by Category
    func fetchVendorsByCategory(weddingId: String, category: VendorCategory) async throws -> [VendorModel] {
        let snapshot = try await db.collection("vendors")
            .whereField("weddingId", isEqualTo: weddingId)
            .whereField("category", isEqualTo: category.rawValue)
            .getDocuments()
        
        return snapshot.documents.compactMap { doc in
            VendorModel.fromFirestore(id: doc.documentID, data: doc.data())
        }
    }
    
    // MARK: - Fetch Vendors by Status
    func fetchVendorsByStatus(weddingId: String, status: VendorBookingStatus) async throws -> [VendorModel] {
        let snapshot = try await db.collection("vendors")
            .whereField("weddingId", isEqualTo: weddingId)
            .whereField("status", isEqualTo: status.rawValue)
            .getDocuments()
        
        return snapshot.documents.compactMap { doc in
            VendorModel.fromFirestore(id: doc.documentID, data: doc.data())
        }
    }
}
