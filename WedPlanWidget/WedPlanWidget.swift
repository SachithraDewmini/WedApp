//
//  WedPlanWidget.swift
//  WedPlanWidget
//

import WidgetKit
import SwiftUI

// MARK: - Color Extension for Widget
extension Color {
    init(hex: String) {
        let scanner = Scanner(string: hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted))
        var rgbValue: UInt64 = 0
        scanner.scanHexInt64(&rgbValue)
        let r = Double((rgbValue & 0xFF0000) >> 16) / 255
        let g = Double((rgbValue & 0x00FF00) >> 8) / 255
        let b = Double(rgbValue & 0x0000FF) / 255
        self.init(red: r, green: g, blue: b)
    }
}

// MARK: - Widget Data Model
struct WedPlanWidgetEntry: TimelineEntry {
    let date: Date
    let daysRemaining: Int
    let plannedPercentage: Int
    let guestCount: Int
    let budgetLeft: String
}

// MARK: - Timeline Provider
struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> WedPlanWidgetEntry {
        WedPlanWidgetEntry(date: Date(), daysRemaining: 120, plannedPercentage: 45, guestCount: 150, budgetLeft: "LKR 500K")
    }

    func getSnapshot(in context: Context, completion: @escaping (WedPlanWidgetEntry) -> ()) {
        let entry = getEntryFromUserDefaults()
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WedPlanWidgetEntry>) -> ()) {
        let entry = getEntryFromUserDefaults()
        // Update widget every hour or when data changes
        let nextUpdate = Calendar.current.date(byAdding: .hour, value: 1, to: Date())!
        let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
        completion(timeline)
    }
    
    private func getEntryFromUserDefaults() -> WedPlanWidgetEntry {
        let userDefaults = UserDefaults(suiteName: "group.COBSCCOMP242P-057.WedPlan") ?? UserDefaults.standard
        let days = userDefaults.integer(forKey: "widget_daysRemaining")
        let progress = userDefaults.integer(forKey: "widget_plannedPercentage")
        let guests = userDefaults.integer(forKey: "widget_guestCount")
        let budget = userDefaults.string(forKey: "widget_budgetLeft") ?? "LKR 0"
        
        return WedPlanWidgetEntry(
            date: Date(),
            daysRemaining: days,
            plannedPercentage: progress,
            guestCount: guests,
            budgetLeft: budget
        )
    }
}

// MARK: - Widget View
struct WedPlanWidgetEntryView : View {
    var entry: Provider.Entry
    
    // WedPlan Colors
    let primary = Color(hex: "#B5002A")
    let background = Color(hex: "#FAFAFA")
    let textPrimary = Color(hex: "#1A1A1A")
    let textSecondary = Color(hex: "#6B6B6B")

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Header: Days Left
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("DAYS LEFT")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(textSecondary)
                    Text("\(entry.daysRemaining)")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundColor(primary)
                }
                
                Spacer()
                
                Image(systemName: "heart.fill")
                    .foregroundColor(primary)
                    .font(.system(size: 20))
            }
            
            Divider()
                .background(Color.gray.opacity(0.3))
            
            // Stats Grid
            HStack(spacing: 0) {
                // Guests & Budget
                VStack(alignment: .leading, spacing: 6) {
                    StatRow(icon: "person.2.fill", label: "Guests", value: "\(entry.guestCount)")
                    StatRow(icon: "creditcard.fill", label: "Budget", value: entry.budgetLeft)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                
                // Progress Circle
                VStack(spacing: 2) {
                    ZStack {
                        Circle()
                            .stroke(Color.gray.opacity(0.15), lineWidth: 3)
                            .frame(width: 38, height: 38)
                        
                        Circle()
                            .trim(from: 0, to: CGFloat(entry.plannedPercentage) / 100)
                            .stroke(primary, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                            .frame(width: 38, height: 38)
                            .rotationEffect(.degrees(-90))
                        
                        Text("\(entry.plannedPercentage)%")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(textPrimary)
                    }
                    Text("Done")
                        .font(.system(size: 8, weight: .medium))
                        .foregroundColor(textSecondary)
                }
            }
        }
        .padding()
        .containerBackground(for: .widget) {
            background
        }
    }
}

struct StatRow: View {
    let icon: String
    let label: String
    let value: String
    let primary = Color(hex: "#B5002A")
    let textPrimary = Color(hex: "#1A1A1A")
    let textSecondary = Color(hex: "#6B6B6B")
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 8))
                .foregroundColor(primary)
                .frame(width: 12)
            VStack(alignment: .leading, spacing: -1) {
                Text(label)
                    .font(.system(size: 8))
                    .foregroundColor(textSecondary)
                Text(value)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
    }
}

// MARK: - Widget Configuration
@main
struct WedPlanWidget: Widget {
    let kind: String = "WedPlanWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            WedPlanWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("WedPlan Dashboard")
        .description("Track your wedding countdown, budget, and progress.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
