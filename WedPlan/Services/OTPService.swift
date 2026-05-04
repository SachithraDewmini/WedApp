//
//  OTPService.swift
//  WedPlan
//
//  Created by COBSCCOMP242P-057 on 2026-04-04.
//


import Foundation
import FirebaseFirestore

class OTPService {
    static let shared = OTPService()
    private let db = Firestore.firestore()
    
    // Generate a random 4-digit code
    func generateOTP() -> String {
        let otp = String(format: "%04d", Int.random(in: 0...9999))
        return otp
    }
    
    // Send OTP via email using a Cloud Function or Email service
    func sendOTP(email: String, otp: String) async throws {
        // Store OTP in Firestore with expiration (5 minutes)
        let otpData: [String: Any] = [
            "email": email,
            "otp": otp,
            "createdAt": Timestamp(date: Date()),
            "expiresAt": Timestamp(date: Date().addingTimeInterval(300)), // 5 minutes
            "used": false
        ]
        
        try await db.collection("passwordResetOTPs")
            .document("\(email)_\(Date().timeIntervalSince1970)")
            .setData(otpData)
        
        // In production, you would call a Cloud Function or email service here
        // For demo purposes, we'll just print the OTP
        print("📧 OTP for \(email): \(otp)")
        
        // TODO: Integrate with an email service like SendGrid, Mailgun, or Firebase Extensions
        // Example: Call a Cloud Function
        // let functions = Functions.functions()
        // try await functions.httpsCallable("sendOTPEmail").call(["email": email, "otp": otp])
    }
    
    // Verify OTP
    func verifyOTP(email: String, code: String) async throws -> Bool {
        // Simple query by email only to avoid needing a composite index
        let snapshot = try await db.collection("passwordResetOTPs")
            .whereField("email", isEqualTo: email)
            .getDocuments()
        
        let now = Date()
        
        // Find the valid document in memory
        let validDoc = snapshot.documents.first { doc in
            let data = doc.data()
            let savedOTP = data["otp"] as? String ?? ""
            let isUsed = data["used"] as? Bool ?? true
            let expiresAt = (data["expiresAt"] as? Timestamp)?.dateValue() ?? Date.distantPast
            
            return savedOTP == code && !isUsed && expiresAt > now
        }
        
        guard let document = validDoc else {
            return false
        }
        
        // Mark OTP as used
        try await document.reference.updateData(["used": true])
        
        return true
    }
}
