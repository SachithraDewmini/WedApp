//
//  AddGuestView.swift
//  WedPlan
//
//  Created by COBSCCOMP242P-057 on 2026-04-04.
//

import SwiftUI
import FirebaseAuth
import FirebaseStorage

struct AddGuestView: View {
    let weddingId: String
    @ObservedObject var guestVM: GuestViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var fullName = ""
    @State private var selectedSide: GuestModel.GuestSide = .bride
    @State private var phoneNumber = ""
    @State private var email = ""
    @State private var partySize = 1
    @State private var selectedStatus: GuestModel.RSVPStatus = .pending
    @State private var isVIP = false
    @State private var notes = ""
    @State private var showImagePicker = false
    @State private var selectedImage: UIImage?
    @State private var isUploadingImage = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Profile Image Section
                    VStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(AppColors.inputFill)
                                .frame(width: 100, height: 100)
                            
                            if let image = selectedImage {
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 100, height: 100)
                                    .clipShape(Circle())
                            } else {
                                Image(systemName: "person.circle.fill")
                                    .font(.system(size: 70))
                                    .foregroundColor(AppColors.primary.opacity(0.5))
                            }
                            
                            // Camera Button
                            Button(action: { showImagePicker = true }) {
                                ZStack {
                                    Circle()
                                        .fill(AppColors.primary)
                                        .frame(width: 32, height: 32)
                                    Image(systemName: "camera.fill")
                                        .font(.system(size: 14))
                                        .foregroundColor(.white)
                                }
                            }
                            .offset(x: 35, y: 35)
                        }
                        
                        Text("Upload Photo")
                            .font(.system(size: 13))
                            .foregroundColor(AppColors.primary)
                    }
                    .padding(.top, 20)
                    
                    // Form Fields
                    VStack(spacing: 20) {
                        // Full Name Field
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Full Name")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(AppColors.textSecondary)
                            
                            TextField("Enter guest name", text: $fullName)
                                .font(.system(size: 16))
                                .padding(14)
                                .background(AppColors.inputFill)
                                .cornerRadius(12)
                        }
                        
                        // Side Selection
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Side")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(AppColors.textSecondary)
                            
                            HStack(spacing: 12) {
                                ForEach(GuestModel.GuestSide.allCases, id: \.self) { side in
                                    SideButton(
                                        side: side,
                                        isSelected: selectedSide == side,
                                        action: { selectedSide = side }
                                    )
                                }
                            }
                        }
                        
                        // Phone Field
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Phone")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(AppColors.textSecondary)
                            
                            TextField("+94 771234567", text: $phoneNumber)
                                .keyboardType(.phonePad)
                                .font(.system(size: 16))
                                .padding(14)
                                .background(AppColors.inputFill)
                                .cornerRadius(12)
                        }
                        
                        // Email Field (Optional)
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Email (Optional)")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(AppColors.textSecondary)
                            
                            TextField("guest@example.com", text: $email)
                                .keyboardType(.emailAddress)
                                .autocapitalization(.none)
                                .font(.system(size: 16))
                                .padding(14)
                                .background(AppColors.inputFill)
                                .cornerRadius(12)
                        }
                        
                        // Party Size
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Party size")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(AppColors.textSecondary)
                            
                            HStack {
                                Button(action: { if partySize > 1 { partySize -= 1 } }) {
                                    Image(systemName: "minus.circle.fill")
                                        .font(.system(size: 28))
                                        .foregroundColor(partySize > 1 ? AppColors.primary : AppColors.textLight)
                                }
                                .disabled(partySize <= 1)
                                
                                Spacer()
                                
                                Text("\(partySize)")
                                    .font(.system(size: 24, weight: .semibold))
                                    .foregroundColor(AppColors.textPrimary)
                                    .frame(minWidth: 40)
                                
                                Spacer()
                                
                                Button(action: { if partySize < 20 { partySize += 1 } }) {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.system(size: 28))
                                        .foregroundColor(partySize < 20 ? AppColors.primary : AppColors.textLight)
                                }
                                .disabled(partySize >= 20)
                            }
                            .padding(.horizontal, 20)
                            .padding(.vertical, 12)
                            .background(AppColors.inputFill)
                            .cornerRadius(12)
                        }
                        
                        // RSVP Status
                        VStack(alignment: .leading, spacing: 8) {
                            Text("RSVP status")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(AppColors.textSecondary)
                            
                            HStack(spacing: 12) {
                                ForEach(GuestModel.RSVPStatus.allCases, id: \.self) { status in
                                    StatusButton(
                                        status: status,
                                        isSelected: selectedStatus == status,
                                        action: { selectedStatus = status }
                                    )
                                }
                            }
                        }
                        
                        // VIP Guest Toggle
                        Toggle(isOn: $isVIP) {
                            HStack {
                                Image(systemName: "star.fill")
                                    .foregroundColor(.yellow)
                                Text("VIP Guest")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(AppColors.textPrimary)
                            }
                        }
                        .toggleStyle(SwitchToggleStyle(tint: AppColors.primary))
                        .padding(.vertical, 8)
                    }
                    .padding(.horizontal, 20)
                    
                    // Add Guest Button
                    Button(action: saveGuest) {
                        HStack {
                            if isUploadingImage {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            } else {
                                Text("Add Guest")
                                    .font(.system(size: 16, weight: .semibold))
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background((fullName.isEmpty || phoneNumber.isEmpty) ? AppColors.textLight : AppColors.primary)
                        .foregroundColor(.white)
                        .cornerRadius(16)
                    }
                    .disabled(fullName.isEmpty || phoneNumber.isEmpty || isUploadingImage)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)
                }
            }
            .background(AppColors.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(AppColors.primary)
                }
                
                ToolbarItem(placement: .principal) {
                    Text("Add Guest")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(AppColors.textPrimary)
                }
            }
            .sheet(isPresented: $showImagePicker) {
                ImagePicker(selectedImage: $selectedImage)
            }
        }
    }
    
    private func saveGuest() {
        guard let userId = Auth.auth().currentUser?.uid else { return }
        
        isUploadingImage = true
        
        Task {
            var photoURL: String? = nil
            
            // Upload image if selected
            if let image = selectedImage {
                do {
                    let imageService = ImageUploadService.shared
                    photoURL = try await imageService.uploadGuestImage(image, guestId: UUID().uuidString)
                } catch {
                    print("Failed to upload image: \(error)")
                }
            }
            
            let guest = GuestModel(
                id: UUID().uuidString,
                userId: userId,
                weddingId: weddingId,
                fullName: fullName,
                photoURL: photoURL,
                side: selectedSide,
                phoneNumber: phoneNumber,
                email: email.isEmpty ? nil : email,
                partySize: partySize,
                status: selectedStatus,
                isVIP: isVIP,
                dietaryRestrictions: nil,
                tableNumber: nil,
                notes: notes.isEmpty ? nil : notes,
                createdAt: Date(),
                updatedAt: Date()
            )
            
            await guestVM.addGuest(guest)
            isUploadingImage = false
            dismiss()
        }
    }
}

// MARK: - Side Button
struct SideButton: View {
    let side: GuestModel.GuestSide
    let isSelected: Bool
    let action: () -> Void
    
    var sideColor: Color {
        switch side {
        case .bride: return Color(hex: "#FF6B6B")
        case .groom: return Color(hex: "#4ECDC4")
        case .both: return AppColors.primary
        }
    }
    
    var body: some View {
        Button(action: action) {
            Text(side.rawValue)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(isSelected ? .white : sideColor)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(isSelected ? sideColor : sideColor.opacity(0.12))
                )
        }
    }
}

// MARK: - Status Button
struct StatusButton: View {
    let status: GuestModel.RSVPStatus
    let isSelected: Bool
    let action: () -> Void
    
    var statusColor: Color {
        switch status {
        case .confirmed: return Color(hex: "#2E7D32")
        case .pending: return Color(hex: "#FF9800")
        case .declined: return Color(hex: "#C62828")
        }
    }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: status.icon)
                    .font(.system(size: 14))
                Text(status.rawValue)
                    .font(.system(size: 14, weight: .medium))
            }
            .foregroundColor(isSelected ? .white : statusColor)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? statusColor : statusColor.opacity(0.12))
            )
        }
    }
}

// MARK: - Image Picker
struct ImagePicker: UIViewControllerRepresentable {
    @Binding var selectedImage: UIImage?
    @Environment(\.dismiss) private var dismiss
    
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.allowsEditing = true
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker
        
        init(_ parent: ImagePicker) {
            self.parent = parent
        }
        
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let editedImage = info[.editedImage] as? UIImage {
                parent.selectedImage = editedImage
            } else if let originalImage = info[.originalImage] as? UIImage {
                parent.selectedImage = originalImage
            }
            parent.dismiss()
        }
        
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

// MARK: - Image Upload Service (Add this to your project)
class ImageUploadService {
    static let shared = ImageUploadService()
    private let storage = Storage.storage().reference()
    
    func uploadGuestImage(_ image: UIImage, guestId: String) async throws -> String {
        return try await withCheckedThrowingContinuation { continuation in
            guard let imageData = image.jpegData(compressionQuality: 0.5) else {
                continuation.resume(throwing: NSError(domain: "", code: -1))
                return
            }
            
            let imageRef = storage.child("guests/\(guestId).jpg")
            let metadata = StorageMetadata()
            metadata.contentType = "image/jpeg"
            
            imageRef.putData(imageData, metadata: metadata) { _, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                
                imageRef.downloadURL { url, error in
                    if let error = error {
                        continuation.resume(throwing: error)
                    } else if let url = url {
                        continuation.resume(returning: url.absoluteString)
                    }
                }
            }
        }
    }
}



