//
//  AddTimelineEventView.swift
//  WedPlan
//

import SwiftUI
import FirebaseAuth

struct AddTimelineEventView: View {
    @ObservedObject var timelineVM: TimelineViewModel
    let weddingId: String
    @Environment(\.dismiss) var dismiss
    
    @State private var title = ""
    @State private var description = ""
    @State private var time = Date()
    @State private var location = ""
    @State private var selectedCategory: TimelineEventModel.EventCategory = .common
    @State private var selectedIcon = "bell.fill"
    @State private var isSaving = false
    @State private var errorMessage: String?
    
    private let icons = [
        "bell.fill", "star.fill", "heart.fill", "camera.fill",
        "music.note", "fork.knife", "gift.fill", "car.fill",
        "tshirt.fill", "sparkles", "crown.fill", "party.popper.fill",
        "scissors", "cake.fill", "wineglass.fill", "envelope.fill"
    ]
    
    var body: some View {
        NavigationView {
            Form {
                Section("Event Details") {
                    TextField("Event Title", text: $title)
                        .textInputAutocapitalization(.words)
                    
                    TextField("Description", text: $description, axis: .vertical)
                        .lineLimit(3...6)
                    
                    DatePicker("Time", selection: $time, displayedComponents: [.hourAndMinute])
                    
                    TextField("Location", text: $location)
                        .textInputAutocapitalization(.words)
                }
                
                Section("Category") {
                    Picker("Category", selection: $selectedCategory) {
                        ForEach(TimelineEventModel.EventCategory.allCases, id: \.self) { category in
                            Label(category.displayName, systemImage: category.icon)
                                .tag(category)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                
                Section("Icon") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
                        ForEach(icons, id: \.self) { icon in
                            Button(action: { selectedIcon = icon }) {
                                Image(systemName: icon)
                                    .font(.system(size: 22))
                                    .foregroundColor(selectedIcon == icon ? AppColors.primary : .gray)
                                    .frame(width: 44, height: 44)
                                    .background(selectedIcon == icon ? AppColors.primary.opacity(0.1) : Color.clear)
                                    .cornerRadius(8)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 8)
                }
                
                if let error = errorMessage {
                    Section {
                        Text(error)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
                
                Section {
                    Button(action: saveEvent) {
                        HStack {
                            if isSaving {
                                ProgressView()
                                    .tint(.white)
                            }
                            Text(isSaving ? "Saving..." : "Add to Timeline")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(title.isEmpty || isSaving ? Color.gray : AppColors.primary)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                    }
                    .disabled(title.isEmpty || isSaving)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }
            }
            .navigationTitle("Add Timeline Event")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
    
    private func saveEvent() {
        guard let userId = Auth.auth().currentUser?.uid else {
            errorMessage = "User not authenticated. Please sign in again."
            return
        }
        
        guard !title.isEmpty else {
            errorMessage = "Please enter an event title"
            return
        }
        
        guard !location.isEmpty else {
            errorMessage = "Please enter a location"
            return
        }
        
        isSaving = true
        errorMessage = nil
        
        let event = TimelineEventModel(
            id: nil,
            weddingId: weddingId,
            userId: userId,
            title: title,
            time: time,
            description: description.isEmpty ? title : description,
            location: location,
            category: selectedCategory,
            icon: selectedIcon,
            createdAt: Date(),
            updatedAt: Date()
        )
        
        Task {
            do {
                try await timelineVM.addEvent(event)
                await MainActor.run {
                    isSaving = false
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    isSaving = false
                }
            }
        }
    }
}
