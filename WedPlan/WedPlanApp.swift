//
//  WedPlanApp.swift
//  WedPlan
//

import SwiftUI
import FirebaseCore
import UserNotifications

@main
struct WedPlanApp: App {
    @StateObject private var authVM = AuthViewModel()
    
    init() {
        FirebaseApp.configure()
        NotificationManager.shared.requestPermission()
    }
    
    var body: some Scene {
        WindowGroup {
            MainAppView()
                .environmentObject(authVM)
        }
    }
    
    }


struct MainAppView: View {
    @EnvironmentObject var authVM: AuthViewModel
    
    var body: some View {
        Group {
            if authVM.isLoggedIn {
                HomeView()
                    .environmentObject(authVM)
            } else {
                SplashView()
                    .environmentObject(authVM)
            }
        }
    }
}
