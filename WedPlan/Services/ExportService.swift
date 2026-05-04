//
//  ExportService.swift
//  WedPlan
//

import Foundation
import UIKit

class ExportService {
    static let shared = ExportService()
    
    func generatePDFReport(wedding: WeddingModel, guests: [GuestModel], expenses: [ExpenseModel], vendors: [Vendor]) -> Data? {
        let pdfRenderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 595.2, height: 841.8)) // A4 size
        
        let data = pdfRenderer.pdfData { context in
            context.beginPage()
            
            // Title
            let titleAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 24),
                .foregroundColor: UIColor(hex: "#B5002A")
            ]
            let title = "\(wedding.brideName) & \(wedding.groomName)'s Wedding Plan"
            title.draw(at: CGPoint(x: 50, y: 50), withAttributes: titleAttributes)
            
            // Date
            let dateFormatter = DateFormatter()
            dateFormatter.dateStyle = .long
            let dateString = dateFormatter.string(from: wedding.weddingDate)
            let dateAttributes: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 14)]
            dateString.draw(at: CGPoint(x: 50, y: 90), withAttributes: dateAttributes)
            
            // Budget Section
            var yOffset: CGFloat = 140
            yOffset = drawSection(title: "Budget Overview", yOffset: yOffset, context: context)
            yOffset = drawLine(label: "Total Budget:", value: "LKR \(formatNumber(wedding.totalBudget))", yOffset: yOffset)
            yOffset = drawLine(label: "Amount Spent:", value: "LKR \(formatNumber(wedding.spentBudget))", yOffset: yOffset)
            yOffset = drawLine(label: "Remaining:", value: "LKR \(formatNumber(wedding.remainingBudget))", yOffset: yOffset)
            
            // Guests Section
            yOffset += 20
            yOffset = drawSection(title: "Guest Summary", yOffset: yOffset, context: context)
            let confirmed = guests.filter { $0.status == .confirmed }.reduce(0) { $0 + $1.partySize }
            let pending = guests.filter { $0.status == .pending }.reduce(0) { $0 + $1.partySize }
            let declined = guests.filter { $0.status == .declined }.reduce(0) { $0 + $1.partySize }
            yOffset = drawLine(label: "Confirmed Guests:", value: "\(confirmed)", yOffset: yOffset)
            yOffset = drawLine(label: "Pending:", value: "\(pending)", yOffset: yOffset)
            yOffset = drawLine(label: "Declined:", value: "\(declined)", yOffset: yOffset)
            
            // Vendors Section
            yOffset += 20
            yOffset = drawSection(title: "Vendors", yOffset: yOffset, context: context)
            for vendor in vendors {
                yOffset = drawLine(label: vendor.name, value: "LKR \(formatNumber(vendor.quotedPrice)) - \(vendor.status.rawValue)", yOffset: yOffset)
            }
            
            // Expenses Section
            yOffset += 20
            yOffset = drawSection(title: "Expense Breakdown", yOffset: yOffset, context: context)
            let categoryTotals = Dictionary(grouping: expenses, by: { $0.category })
            for (category, categoryExpenses) in categoryTotals {
                let total = categoryExpenses.reduce(0) { $0 + $1.amount }
                yOffset = drawLine(label: category.rawValue, value: "LKR \(formatNumber(total))", yOffset: yOffset)
            }
        }
        
        return data
    }
    
    private func drawSection(title: String, yOffset: CGFloat, context: UIGraphicsPDFRendererContext) -> CGFloat {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.boldSystemFont(ofSize: 18),
            .foregroundColor: UIColor(hex: "#B5002A")
        ]
        title.draw(at: CGPoint(x: 50, y: yOffset), withAttributes: attributes)
        return yOffset + 25
    }
    
    private func drawLine(label: String, value: String, yOffset: CGFloat) -> CGFloat {
        let labelAttributes: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 12)]
        let valueAttributes: [NSAttributedString.Key: Any] = [.font: UIFont.boldSystemFont(ofSize: 12)]
        
        label.draw(at: CGPoint(x: 50, y: yOffset), withAttributes: labelAttributes)
        value.draw(at: CGPoint(x: 200, y: yOffset), withAttributes: valueAttributes)
        
        return yOffset + 20
    }
    
    private func formatNumber(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = ","
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value)) ?? "\(Int(value))"
    }
}

// MARK: - UIColor Extension (Keep only ONE copy, preferably in a shared Extensions file)
// Remove this if you have a shared Extensions.swift file
extension UIColor {
    convenience init(hex: String) {
        let scanner = Scanner(string: hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted))
        var rgbValue: UInt64 = 0
        scanner.scanHexInt64(&rgbValue)
        let r = Double((rgbValue & 0xFF0000) >> 16) / 255
        let g = Double((rgbValue & 0x00FF00) >> 8) / 255
        let b = Double(rgbValue & 0x0000FF) / 255
        self.init(red: r, green: g, blue: b, alpha: 1)
    }
}
