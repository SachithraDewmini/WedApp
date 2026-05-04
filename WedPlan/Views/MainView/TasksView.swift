//
//  TasksView.swift
//  WedPlan
//
//  Created by COBSCCOMP242P-057 on 2026-04-04.
//

import SwiftUI

struct TasksView: View {
    @EnvironmentObject var weddingVM: WeddingViewModel
    @State private var showAddTask = false
    @State private var selectedCategory: WeddingTask.TaskCategory?
    
    var body: some View {
        NavigationView {
            ScrollView {
                if let wedding = weddingVM.wedding {
                    VStack(spacing: 20) {
                        // Progress Card
                        TaskProgressCard(wedding: wedding)
                        
                        // Checklist by Timeline
                        ChecklistView(wedding: wedding, onToggle: { taskId in
                            Task {
                                await weddingVM.toggleTask(id: taskId)
                            }
                        })
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                }
            }
            .background(AppColors.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Checklist")
                        .font(AppFonts.heading(18))
                        .foregroundColor(AppColors.textPrimary)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showAddTask = true }) {
                        Image(systemName: "plus.circle.fill")
                            .foregroundColor(AppColors.primary)
                            .font(.system(size: 22))
                    }
                }
            }
            .sheet(isPresented: $showAddTask) {
                if let wedding = weddingVM.wedding {
                    AddTaskSheetView(weddingId: wedding.id, weddingVM: weddingVM)
                }
            }
        }
    }
}

// MARK: - Task Progress Card
struct TaskProgressCard: View {
    let wedding: WeddingModel
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(wedding.completedTasksCount)/\(wedding.tasks.count) tasks")
                        .font(AppFonts.heading(24))
                        .foregroundColor(AppColors.textPrimary)
                    Text("\(Int(wedding.taskProgress * 100))% complete - on track!")
                        .font(AppFonts.body(13))
                        .foregroundColor(AppColors.success)
                }
                
                Spacer()
                
                ZStack {
                    Circle()
                        .stroke(AppColors.inputBorder, lineWidth: 8)
                        .frame(width: 70, height: 70)
                    
                    Circle()
                        .trim(from: 0, to: wedding.taskProgress)
                        .stroke(AppColors.primary, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .frame(width: 70, height: 70)
                        .rotationEffect(.degrees(-90))
                    
                    Text("\(Int(wedding.taskProgress * 100))%")
                        .font(AppFonts.subheading(14))
                        .foregroundColor(AppColors.primary)
                }
            }
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(AppColors.inputBorder)
                        .frame(height: 8)
                    
                    RoundedRectangle(cornerRadius: 6)
                        .fill(AppColors.primary)
                        .frame(width: geometry.size.width * wedding.taskProgress, height: 8)
                }
            }
            .frame(height: 8)
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.04), radius: 8, y: 2)
        .speakable("Task Progress. \(wedding.completedTasksCount) of \(wedding.tasks.count) tasks done. \(Int(wedding.taskProgress * 100)) percent complete.")
    }
}

// MARK: - Checklist View
struct ChecklistView: View {
    let wedding: WeddingModel
    let onToggle: (String) -> Void
    
    var tasksByTimeline: [(String, [WeddingTask])] {
        let grouped = Dictionary(grouping: wedding.tasks) { task -> String in
            let daysUntilDue = Calendar.current.dateComponents([.day], from: Date(), to: task.dueDate).day ?? 0
            
            if daysUntilDue > 180 {
                return "12 MONTHS BEFORE"
            } else if daysUntilDue > 90 {
                return "6 MONTHS BEFORE"
            } else if daysUntilDue > 30 {
                return "3 MONTHS BEFORE"
            } else if daysUntilDue > 0 {
                return "THIS MONTH"
            } else {
                return "OVERDUE"
            }
        }
        
        return grouped.sorted { first, second in
            let order = ["OVERDUE", "THIS MONTH", "3 MONTHS BEFORE", "6 MONTHS BEFORE", "12 MONTHS BEFORE"]
            return order.firstIndex(of: first.key) ?? 5 < order.firstIndex(of: second.key) ?? 5
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            ForEach(tasksByTimeline, id: \.0) { section in
                VStack(alignment: .leading, spacing: 12) {
                    Text(section.0)
                        .font(AppFonts.subheading(14))
                        .foregroundColor(AppColors.primary)
                        .padding(.horizontal, 4)
                    
                    VStack(spacing: 0) {
                        ForEach(section.1) { task in
                            ChecklistRow(task: task, onToggle: onToggle)
                            
                            if task.id != section.1.last?.id {
                                Divider()
                                    .padding(.leading, 44)
                            }
                        }
                    }
                    .background(Color.white)
                    .cornerRadius(16)
                }
            }
        }
    }
}

// MARK: - Checklist Row
struct ChecklistRow: View {
    let task: WeddingTask
    let onToggle: (String) -> Void
    
    var body: some View {
        Button(action: { onToggle(task.id) }) {
            HStack(spacing: 14) {
                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundColor(task.isCompleted ? AppColors.success : AppColors.inputBorder)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(task.title)
                        .font(AppFonts.body(14))
                        .foregroundColor(task.isCompleted ? AppColors.textLight : AppColors.textPrimary)
                        .strikethrough(task.isCompleted)
                    
                    Text(task.category.rawValue)
                        .font(AppFonts.caption(11))
                        .foregroundColor(AppColors.textSecondary)
                }
                
                Spacer()
                
                if !task.isCompleted {
                    Text(formatDueDate(task.dueDate))
                        .font(AppFonts.caption(11))
                        .foregroundColor(task.priority == .high ? AppColors.error : AppColors.textLight)
                }
            }
            .padding(14)
        }
        .buttonStyle(PlainButtonStyle())
        .speakable("\(task.title). \(task.category.rawValue). \(task.isCompleted ? "Completed" : formatDueDate(task.dueDate)).")
    }
    
    private func formatDueDate(_ date: Date) -> String {
        let daysUntil = Calendar.current.dateComponents([.day], from: Date(), to: date).day ?? 0
        
        if daysUntil < 0 {
            return "Overdue"
        } else if daysUntil == 0 {
            return "Today"
        } else if daysUntil == 1 {
            return "Tomorrow"
        } else {
            return "\(daysUntil) days left"
        }
    }
}

// MARK: - Add Task Sheet View
struct AddTaskSheetView: View {
    let weddingId: String
    @ObservedObject var weddingVM: WeddingViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var title = ""
    @State private var category: WeddingTask.TaskCategory = .other
    @State private var dueDate = Date()
    @State private var priority: WeddingTask.Priority = .medium
    @State private var notes = ""
    
    var body: some View {
        NavigationView {
            Form {
                Section {
                    TextField("Task title", text: $title)
                }
                
                Section("Details") {
                    Picker("Category", selection: $category) {
                        ForEach(WeddingTask.TaskCategory.allCases, id: \.self) { cat in
                            Text(cat.rawValue).tag(cat)
                        }
                    }
                    
                    Picker("Priority", selection: $priority) {
                        Text("High").tag(WeddingTask.Priority.high)
                        Text("Medium").tag(WeddingTask.Priority.medium)
                        Text("Low").tag(WeddingTask.Priority.low)
                    }
                    
                    DatePicker("Due Date", selection: $dueDate, displayedComponents: .date)
                }
                
                Section("Notes") {
                    TextField("Optional notes", text: $notes, axis: .vertical)
                        .lineLimit(3)
                }
            }
            .navigationTitle("Add Task")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveTask()
                    }
                    .disabled(title.isEmpty)
                }
            }
        }
    }
    
    private func saveTask() {
        let task = WeddingTask(
            id: UUID().uuidString,
            title: title,
            category: category,
            dueDate: dueDate,
            isCompleted: false,
            priority: priority,
            notes: notes
        )
        
        Task {
            await weddingVM.addTask(task)
            dismiss()
        }
    }
}
