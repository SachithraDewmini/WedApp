//
//  ExportPlanView.swift
//  WedPlan
//

import SwiftUI
import PDFKit
import UniformTypeIdentifiers

struct ExportPlanView: View {
    @EnvironmentObject var weddingVM: WeddingViewModel
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var budgetVM: BudgetViewModel
    @EnvironmentObject var guestVM: GuestViewModel
    @EnvironmentObject var vendorVM: VendorViewModel
    @EnvironmentObject var calendarVM: CalendarViewModel
    
    @State private var isExporting = false
    @State private var showShareSheet = false
    @State private var pdfData: Data?
    @State private var exportMessage = ""
    @State private var showAlert = false
    
    // Export Selections
    @State private var exportSummary = true
    @State private var exportBudget = true
    @State private var exportGuests = true
    @State private var exportVendors = true
    @State private var exportTimeline = true
    @State private var exportTasks = true
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header Section
                VStack(spacing: 16) {
                    Image(systemName: "doc.text.fill")
                        .font(.system(size: 60))
                        .foregroundColor(AppColors.primary)
                    
                    Text("Export Your Wedding Plan")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(AppColors.textPrimary)
                    
                    Text("Select the sections you want to include in your PDF")
                        .font(.system(size: 14))
                        .foregroundColor(AppColors.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 20)
                
                // Wedding Details Card
                if let wedding = weddingVM.wedding, let user = authVM.currentUser {
                    VStack(spacing: 20) {
                        // Couple Names
                        VStack(spacing: 8) {
                            Text("\(user.brideName) & \(user.groomName)")
                                .font(.system(size: 22, weight: .bold))
                                .foregroundColor(AppColors.textPrimary)
                            
                            Text("\(formatDate(wedding.weddingDate))")
                                .font(.system(size: 14))
                                .foregroundColor(AppColors.primary)
                        }
                        
                        Divider()
                        
                        // Selection Section
                        VStack(alignment: .leading, spacing: 16) {
                            Text("INCLUDE IN PDF")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(AppColors.textSecondary)
                            
                            VStack(spacing: 12) {
                                Toggle("General Summary", isOn: $exportSummary)
                                Toggle("Budget Breakdown", isOn: $exportBudget)
                                Toggle("Guest List", isOn: $exportGuests)
                                Toggle("Vendor Details", isOn: $exportVendors)
                                Toggle("Wedding Timeline", isOn: $exportTimeline)
                                Toggle("Task Checklist", isOn: $exportTasks)
                            }
                            .tint(AppColors.primary)
                        }
                    }
                    .padding(20)
                    .background(Color.white)
                    .cornerRadius(20)
                    .shadow(color: Color.black.opacity(0.05), radius: 10)
                }
                
                // Export Button
                Button(action: generateAndExportPDF) {
                    HStack {
                        if isExporting {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Image(systemName: "square.and.arrow.up.fill")
                            Text("Export Selected Sections")
                        }
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(isExporting ? AppColors.primary.opacity(0.7) : AppColors.primary)
                    .cornerRadius(16)
                }
                .disabled(isExporting || (!exportSummary && !exportBudget && !exportGuests && !exportVendors && !exportTimeline && !exportTasks))
                .padding(.top, 20)
                
                // Empty space for layout
                Spacer(minLength: 40)
            }
            .padding(24)
        }
        .background(AppColors.background.ignoresSafeArea())
        .navigationTitle("Export Plan")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showShareSheet) {
            if let pdfData = pdfData {
                ShareSheet(activityItems: [pdfData])
            }
        }
        .alert("Export Error", isPresented: $showAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(exportMessage)
        }
    }
    
    private func generateAndExportPDF() {
        guard let wedding = weddingVM.wedding, let user = authVM.currentUser else {
            exportMessage = "No wedding data available"
            showAlert = true
            return
        }
        
        isExporting = true
        
        DispatchQueue.global(qos: .userInitiated).async {
            let pdfData = generatePDFData(wedding: wedding, user: user)
            
            DispatchQueue.main.async {
                self.pdfData = pdfData
                self.isExporting = false
                
                if pdfData != nil {
                    self.showShareSheet = true
                } else {
                    self.exportMessage = "Failed to generate PDF"
                    self.showAlert = true
                }
            }
        }
    }
    
    private func generatePDFData(wedding: WeddingModel, user: UserModel) -> Data? {
        let pdfMetaData = [
            kCGPDFContextCreator: "WedPlan App",
            kCGPDFContextAuthor: "\(user.brideName) & \(user.groomName)",
            kCGPDFContextTitle: "Wedding Plan"
        ] as [CFString: Any]
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = pdfMetaData as [String: Any]
        
        let pageWidth = 595.2
        let pageHeight = 841.8
        let pageRect = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)
        
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: format)
        
        let data = renderer.pdfData { context in
            context.beginPage()
            
            var yOffset: CGFloat = 50
            
            // Title (Always show at top)
            let title = "\(user.brideName) & \(user.groomName)'s Wedding Plan"
            let titleAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 22),
                .foregroundColor: UIColor(hex: "#B5002A")
            ]
            title.draw(at: CGPoint(x: 50, y: yOffset), withAttributes: titleAttributes)
            yOffset += 40
            
            // General Summary
            if exportSummary {
                yOffset = drawSection(title: "General Summary", yOffset: yOffset, pageRect: pageRect)
                yOffset = drawLine(label: "Wedding Date:", value: formatDate(wedding.weddingDate), yOffset: yOffset)
                yOffset = drawLine(label: "Location:", value: wedding.venueLocation, yOffset: yOffset)
                yOffset = drawLine(label: "Total Budget:", value: "LKR \(Int(wedding.totalBudget).formatted())", yOffset: yOffset)
                yOffset = drawLine(label: "Target Guest Count:", value: "\(wedding.guestCount)", yOffset: yOffset)
                yOffset += 30
            }
            
            // Budget Section
            if exportBudget {
                if yOffset > pageHeight - 150 { context.beginPage(); yOffset = 50 }
                yOffset = drawSection(title: "Budget Breakdown", yOffset: yOffset, pageRect: pageRect)
                for expense in budgetVM.expenses {
                    let label = expense.vendorName != nil && !expense.vendorName!.isEmpty ? "\(expense.category.rawValue) (\(expense.vendorName!))" : expense.category.rawValue
                    yOffset = drawLine(label: label, value: "LKR \(Int(expense.amount).formatted()) (\(expense.status.rawValue))", yOffset: yOffset)
                    if yOffset > pageHeight - 100 { context.beginPage(); yOffset = 50 }
                }
                yOffset += 30
            }
            
            // Guests Section
            if exportGuests {
                if yOffset > pageHeight - 150 { context.beginPage(); yOffset = 50 }
                yOffset = drawSection(title: "Guest List", yOffset: yOffset, pageRect: pageRect)
                for guest in guestVM.guests {
                    yOffset = drawLine(label: guest.fullName, value: "\(guest.side.rawValue) Side - \(guest.status.rawValue)", yOffset: yOffset)
                    if yOffset > pageHeight - 100 { context.beginPage(); yOffset = 50 }
                }
                yOffset += 30
            }
            
            // Vendors Section
            if exportVendors {
                if yOffset > pageHeight - 150 { context.beginPage(); yOffset = 50 }
                yOffset = drawSection(title: "Vendor Details", yOffset: yOffset, pageRect: pageRect)
                for vendor in vendorVM.vendors {
                    yOffset = drawLine(label: vendor.businessName, value: "LKR \(Int(vendor.price).formatted()) - \(vendor.status.rawValue)", yOffset: yOffset)
                    if yOffset > pageHeight - 100 { context.beginPage(); yOffset = 50 }
                }
                yOffset += 30
            }
            
            // Timeline Section
            if exportTimeline {
                if yOffset > pageHeight - 150 { context.beginPage(); yOffset = 50 }
                yOffset = drawSection(title: "Wedding Day Timeline", yOffset: yOffset, pageRect: pageRect)
                let sortedEvents = calendarVM.events.sorted { $0.date < $1.date }
                for event in sortedEvents {
                    let time = formatTime(event.date)
                    yOffset = drawLine(label: "\(time) - \(event.title)", value: event.category.rawValue, yOffset: yOffset)
                    if yOffset > pageHeight - 100 { context.beginPage(); yOffset = 50 }
                }
                yOffset += 30
            }
            
            // Tasks Section
            if exportTasks {
                if yOffset > pageHeight - 150 { context.beginPage(); yOffset = 50 }
                yOffset = drawSection(title: "Wedding Checklist", yOffset: yOffset, pageRect: pageRect)
                for task in wedding.tasks {
                    let status = task.isCompleted ? "✓ Done" : "☐ Pending"
                    yOffset = drawLine(label: task.title, value: status, yOffset: yOffset)
                    if yOffset > pageHeight - 100 { context.beginPage(); yOffset = 50 }
                }
            }
            
            // Footer
            let footer = "Generated by WedPlan App"
            let footerAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 10),
                .foregroundColor: UIColor.lightGray
            ]
            footer.draw(at: CGPoint(x: pageWidth - 150, y: pageHeight - 30), withAttributes: footerAttributes)
        }
        
        return data
    }
    
    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: date)
    }
    
    private func drawSection(title: String, yOffset: CGFloat, pageRect: CGRect) -> CGFloat {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.boldSystemFont(ofSize: 18),
            .foregroundColor: UIColor(hex: "#B5002A")
        ]
        title.draw(at: CGPoint(x: 50, y: yOffset), withAttributes: attributes)
        return yOffset + 25
    }
    
    private func drawLine(label: String, value: String, yOffset: CGFloat) -> CGFloat {
        let labelAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 12)
        ]
        let valueAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.boldSystemFont(ofSize: 12)
        ]
        
        label.draw(at: CGPoint(x: 50, y: yOffset), withAttributes: labelAttributes)
        value.draw(at: CGPoint(x: 200, y: yOffset), withAttributes: valueAttributes)
        
        return yOffset + 20
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMM d, yyyy"
        return formatter.string(from: date)
    }
}

// MARK: - Export Stat Card
struct ExportStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(color)
            
            Text(value)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(AppColors.textPrimary)
            
            Text(title)
                .font(.system(size: 11))
                .foregroundColor(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(AppColors.inputFill)
        .cornerRadius(12)
    }
}

// MARK: - Share Sheet
struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
