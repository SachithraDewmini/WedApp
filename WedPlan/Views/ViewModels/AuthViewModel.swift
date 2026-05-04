//
//  AuthViewModel.swift
//  WedPlan
//
//  Created by COBSCCOMP242P-057 on 2026-04-04.
//

import Foundation
import FirebaseAuth
internal import LocalAuthentication
internal import Combine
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
            
            let budgetValue = Double(basicInfo.totalBudget.replacingOccurrences(of: ",", with: "")) ?? 500000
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
        // Your existing createDefaultTasks implementation
        return []
    }

    func sendPasswordReset(email: String) async {
        isLoading = true
        errorMessage = ""
        do {
            try await FirebaseAuthService.shared.sendPasswordReset(email: email)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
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

    var biometricLabel: String {
        switch biometricType {
        case .faceID:  return "Sign in with Face ID"
        case .touchID: return "Sign in with Touch ID"
        default:       return "Sign in with Biometrics"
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
