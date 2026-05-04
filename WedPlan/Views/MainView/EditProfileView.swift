import SwiftUI

struct EditProfileView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var brideName: String = ""
    @State private var groomName: String = ""
    @State private var phone: String = ""
    @State private var venueLocation: String = ""
    @State private var isLoading: Bool = false
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("COUPLE INFORMATION")) {
                    TextField("Bride's Name", text: $brideName)
                    TextField("Groom's Name", text: $groomName)
                }
                
                Section(header: Text("CONTACT DETAILS")) {
                    TextField("Phone", text: $phone)
                        .keyboardType(.phonePad)
                }
                
                Section(header: Text("WEDDING DETAILS")) {
                    TextField("Venue Location", text: $venueLocation)
                }
            }
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveProfile()
                    }
                    .fontWeight(.bold)
                    .disabled(isLoading)
                }
            }
            .onAppear {
                if let user = authVM.currentUser {
                    brideName = user.brideName
                    groomName = user.groomName
                    phone = user.phone
                    venueLocation = user.venueLocation
                }
            }
            .overlay {
                if isLoading {
                    ZStack {
                        Color.black.opacity(0.1)
                            .ignoresSafeArea()
                        ProgressView()
                    }
                }
            }
        }
    }
    
    private func saveProfile() {
        isLoading = true
        Task {
            await authVM.updateUserProfile(
                brideName: brideName,
                groomName: groomName,
                phone: phone,
                venueLocation: venueLocation
            )
            isLoading = false
            dismiss()
        }
    }
}
