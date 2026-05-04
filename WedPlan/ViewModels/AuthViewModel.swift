//
//  AuthViewModel.swift
//  WedPlan
//
//  Created by COBSCCOMP242P-057 on 2026-04-04.
//

import Foundation
import FirebaseAuth
import LocalAuthentication
import Combine
import FirebaseFirestore

@MainActor
class AuthViewModel: ObservableObject {
    @Published var isLoggedIn: Bool = false
    @Published var errorMessage: String = ""
    @Published var isLoading: Bool = false
    @Published var currentUser: UserModel?
    @Published var biometricAvailable: Bool = false
    @Published var biometricType: LABiometryType = .none
    @Published var hasSavedCredentials: Bool = false
    @Published var enableFaceIDOnRegistration: Bool = true

    @Published var basicInfo = BasicInfoData()
    @Published var selectedStyle: UserModel.WeddingStyle = .ballroom

    private let keychainEmailKey = "wedplan_saved_email"
    private let keychainPasswordKey = "wedplan_saved_password"

    init() {
        isLoggedIn = Auth.auth().currentUser?.uid != nil
        checkBiometricAvailability()
        checkSavedCredentials()
        
        print("📱 AuthViewModel initialized")
        print("📱 Biometric Available: \(biometricAvailable)")
        print("📱 Has Saved Credentials: \(hasSavedCredentials)")
        
        if isLoggedIn {
            Task {
                await fetchCurrentUser()
                await loadWeddingForCurrentUser()
            }
        }
    }

    func checkSavedCredentials() {
        let hasEmail = KeychainService.shared.get(key: keychainEmailKey) != nil
        let hasPassword = KeychainService.shared.get(key: keychainPasswordKey) != nil
        hasSavedCredentials = hasEmail && hasPassword
        print("🔐 Saved credentials check - Email: \(hasEmail), Password: \(hasPassword)")
    }

    private func loadWeddingForCurrentUser() async {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        
        do {
            let db = Firestore.firestore()
            let snapshot = try await db.collection("weddings")
                .whereField("userId", isEqualTo: uid)
                .limit(to: 1)
                .getDocuments()
            
            if snapshot.documents.isEmpty {
                print("⚠️ No wedding found for user \(uid)")
            } else {
                print("✅ Wedding found for user \(uid)")
            }
        } catch {
            print("❌ Error loading wedding: \(error)")
        }
    }

    func checkBiometricAvailability() {
        let context = LAContext()
        var error: NSError?
        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            biometricAvailable = true
            biometricType = context.biometryType
            print("✅ Biometric available: \(biometricType == .faceID ? "Face ID" : "Touch ID")")
        } else {
            biometricAvailable = false
            biometricType = .none
            print("❌ Biometric not available: \(error?.localizedDescription ?? "Unknown error")")
        }
    }

    func signInWithBiometrics() async {
        print("🔐 Attempting biometric sign in...")
        
        let context = LAContext()
        var error: NSError?
        
        // Refresh biometric type status
        if context.canEvaluatePolicy(LAPolicy.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            self.biometricType = context.biometryType
            self.biometricAvailable = true
        }

        guard let savedEmail = KeychainService.shared.get(key: keychainEmailKey),
              let savedPassword = KeychainService.shared.get(key: keychainPasswordKey) else {
            errorMessage = "No saved credentials. Please sign in manually first."
            hasSavedCredentials = false
            print("❌ No saved credentials found")
            return
        }

        print("✅ Found saved credentials for: \(savedEmail)")
        isLoading = true
        errorMessage = ""
        
        let reason = "Sign in to WedPlan with \(biometricType == .faceID ? "Face ID" : "Touch ID")"

        do {
            let success = try await context.evaluatePolicy(
                LAPolicy.deviceOwnerAuthenticationWithBiometrics,
                localizedReason: reason
            )
            if success {
                print("✅ Biometric authentication successful")
                await performSignIn(email: savedEmail, password: savedPassword)
            } else {
                print("❌ Biometric authentication failed")
                errorMessage = "Authentication failed"
                isLoading = false
            }
        } catch let error as LAError {
            isLoading = false
            print("❌ LAError: \(error.code.rawValue) - \(error.localizedDescription)")
            switch error.code {
            case .userCancel:
                errorMessage = ""
                print("User cancelled")
            case .biometryNotEnrolled:
                errorMessage = "\(biometricType == .faceID ? "Face ID" : "Touch ID") is not set up on this device."
                print("Biometry not enrolled")
            case .biometryLockout:
                errorMessage = "\(biometricType == .faceID ? "Face ID" : "Touch ID") is locked. Use your passcode to unlock."
                print("Biometry locked out")
            default:
                errorMessage = "Authentication failed: \(error.localizedDescription)"
            }
        } catch {
            isLoading = false
            errorMessage = error.localizedDescription
            print("❌ General error: \(error)")
        }
    }
    
    private func performSignIn(email: String, password: String) async {
        do {
            let result = try await FirebaseAuthService.shared.signIn(email: email, password: password)
            try await fetchUser(uid: result.uid)
            isLoggedIn = true
            isLoading = false
            errorMessage = ""
            print("✅ Sign in successful for: \(email)")
        } catch {
            isLoading = false
            errorMessage = error.localizedDescription
            print("❌ Sign in failed: \(error)")
        }
    }

    func signIn(email: String, password: String, saveCredentials: Bool = true) async {
        isLoading = true
        errorMessage = ""
        do {
            let result = try await FirebaseAuthService.shared.signIn(email: email, password: password)
            
            if saveCredentials {
                KeychainService.shared.save(key: keychainEmailKey, value: email)
                KeychainService.shared.save(key: keychainPasswordKey, value: password)
                hasSavedCredentials = true
                UserDefaults.standard.set(true, forKey: "faceIDEnabled")
                print("✅ Credentials saved and Face ID enabled")
            }
            try await fetchUser(uid: result.uid)
            isLoggedIn = true
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func createAccount(password: String) async {
        isLoading = true
        errorMessage = ""
        do {
            let authUser = try await FirebaseAuthService.shared.createAccount(
                email: basicInfo.email,
                password: password
            )
            
            let profile = UserModel(
                id: authUser.uid,
                brideName: basicInfo.brideName,
                groomName: basicInfo.groomName,
                email: basicInfo.email,
                phone: basicInfo.phone,
                weddingDate: basicInfo.weddingDate,
                totalBudget: basicInfo.totalBudget,
                venueLocation: basicInfo.venueLocation,
                weddingStyle: selectedStyle,
                createdAt: Date()
            )
            
            try await FirestoreService.shared.saveUserProfile(profile)
            
            // Strip non-numeric characters (except decimal point) before conversion
            let cleanedBudget = basicInfo.totalBudget.filter { "0123456789.".contains($0) }
            let budgetValue = Double(cleanedBudget) ?? 500000
            let wedding = WeddingModel(
                id: UUID().uuidString,
                userId: authUser.uid,
                brideName: basicInfo.brideName,
                groomName: basicInfo.groomName,
                weddingDate: basicInfo.weddingDate,
                totalBudget: budgetValue,
                spentBudget: 0,
                venueLocation: basicInfo.venueLocation,
                weddingStyle: selectedStyle,
                guestCount: 0,
                vendors: [],
                tasks: createDefaultTasks(weddingDate: basicInfo.weddingDate),
                createdAt: Date(),
                updatedAt: Date()
            )
            
            try await FirestoreService.shared.saveWedding(wedding)
            
            KeychainService.shared.save(key: keychainEmailKey, value: basicInfo.email)
            KeychainService.shared.save(key: keychainPasswordKey, value: password)
            hasSavedCredentials = true
            
            // Save Face ID preference
            UserDefaults.standard.set(enableFaceIDOnRegistration, forKey: "faceIDEnabled")
            
            currentUser = profile
            isLoggedIn = true
            
            print("✅ Account created successfully with wedding plan")
            
        } catch {
            errorMessage = error.localizedDescription
            print("❌ Account creation error: \(error)")
        }
        isLoading = false
    }
    
    private func createDefaultTasks(weddingDate: Date) -> [WeddingTask] {
        let calendar = Calendar.current
        
        func dateBefore(months: Int) -> Date {
            return calendar.date(byAdding: .month, value: -months, to: weddingDate) ?? weddingDate
        }
        
        return [
            WeddingTask(id: UUID().uuidString, title: "Finalize Wedding Budget", category: .other, dueDate: dateBefore(months: 11), isCompleted: false, priority: .high, notes: "Determine total spend and contributions"),
            WeddingTask(id: UUID().uuidString, title: "Book Wedding Venue", category: .venue, dueDate: dateBefore(months: 10), isCompleted: false, priority: .high, notes: "Secure the ceremony and reception locations"),
            WeddingTask(id: UUID().uuidString, title: "Hire Wedding Planner", category: .other, dueDate: dateBefore(months: 10), isCompleted: false, priority: .medium, notes: "If desired, to help with coordination"),
            WeddingTask(id: UUID().uuidString, title: "Start Guest List", category: .other, dueDate: dateBefore(months: 9), isCompleted: false, priority: .medium, notes: "Collect addresses and contact info"),
            WeddingTask(id: UUID().uuidString, title: "Choose Wedding Dress/Attire", category: .attire, dueDate: dateBefore(months: 8), isCompleted: false, priority: .high, notes: "Allow time for fittings and alterations"),
            WeddingTask(id: UUID().uuidString, title: "Book Photographer & Videographer", category: .photography, dueDate: dateBefore(months: 8), isCompleted: false, priority: .high, notes: "Popular vendors book up quickly"),
            WeddingTask(id: UUID().uuidString, title: "Hire Caterer", category: .catering, dueDate: dateBefore(months: 7), isCompleted: false, priority: .high, notes: "Sample menus and finalize food style"),
            WeddingTask(id: UUID().uuidString, title: "Send Save the Dates", category: .other, dueDate: dateBefore(months: 6), isCompleted: false, priority: .medium, notes: "Especially important for destination weddings"),
            WeddingTask(id: UUID().uuidString, title: "Book Entertainment/Music", category: .music, dueDate: dateBefore(months: 5), isCompleted: false, priority: .medium, notes: "DJ, band, or ceremony musicians"),
            WeddingTask(id: UUID().uuidString, title: "Order Wedding Cake", category: .catering, dueDate: dateBefore(months: 4), isCompleted: false, priority: .low, notes: "Schedule tastings first"),
            WeddingTask(id: UUID().uuidString, title: "Book Florist", category: .flowers, dueDate: dateBefore(months: 4), isCompleted: false, priority: .medium, notes: "Discuss bouquets and venue decor"),
            WeddingTask(id: UUID().uuidString, title: "Plan Honeymoon", category: .honeymoon, dueDate: dateBefore(months: 3), isCompleted: false, priority: .low, notes: "Book flights and accommodations"),
            WeddingTask(id: UUID().uuidString, title: "Apply for Marriage License", category: .legal, dueDate: dateBefore(months: 1), isCompleted: false, priority: .high, notes: "Check local requirements and deadlines")
        ]
    }

    func sendPasswordReset(email: String) async throws {
        isLoading = true
        errorMessage = ""
        do {
            try await FirebaseAuthService.shared.sendPasswordReset(email: email)
            isLoading = false
        } catch {
            isLoading = false
            throw error
        }
    }

    func signOut() {
        try? FirebaseAuthService.shared.signOut()
        currentUser = nil
        isLoggedIn = false
        // Keep credentials saved for next Face ID login
    }

    private func fetchCurrentUser() async {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        try? await fetchUser(uid: uid)
    }

    private func fetchUser(uid: String) async throws {
        currentUser = try await FirestoreService.shared.fetchUserProfile(uid: uid)
    }

    func updateUserProfile(brideName: String, groomName: String, phone: String, venueLocation: String) async {
        guard var user = currentUser else { return }
        
        isLoading = true
        errorMessage = ""
        
        user.brideName = brideName
        user.groomName = groomName
        user.phone = phone
        user.venueLocation = venueLocation
        
        do {
            try await FirestoreService.shared.saveUserProfile(user)
            self.currentUser = user
            print("✅ Profile updated successfully")
        } catch {
            errorMessage = error.localizedDescription
            print("❌ Profile update error: \(error)")
        }
        isLoading = false
    }

    var biometricLabel: String {
        switch biometricType {
        case .faceID:  return "Face ID"
        case .touchID: return "Touch ID"
        default:       return "Biometrics"
        }
    }

    var biometricIcon: String {
        switch biometricType {
        case .faceID:  return "faceid"
        case .touchID: return "touchid"
        default:       return "lock.fill"
        }
    }
}

struct BasicInfoData {
    var brideName: String = ""
    var groomName: String = ""
    var email: String = ""
    var phone: String = ""
    var weddingDate: Date = Date()
    var totalBudget: String = ""
    var venueLocation: String = ""
}
