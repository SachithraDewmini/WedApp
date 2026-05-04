//
//  WeddingNotificationService.swift
//  WedPlan
//

import Foundation
import UserNotifications

class WeddingNotificationService {
    static let shared = WeddingNotificationService()
    private let manager = NotificationManager.shared
    
    private init() {}
    
    // MARK: - Milestones & Countdown
    func scheduleMilestones(weddingDate: Date) {
        manager.removePendingNotifications(withPrefix: "milestone_")
        
        let calendar = Calendar.current
        let now = Date()
        
        let milestones: [(Int, Calendar.Component, String)] = [
            (-6, .month, "💍 6 Months to go! Time to finalize your main vendors."),
            (-3, .month, "💍 3 Months left! Let's start the final countdown."),
            (-1, .month, "💍 1 Month left! Have you sent out all invitations?"),
            (-7, .day, "💍 1 Week to go! Relax and double-check your checklist.")
        ]
        
        for (value, unit, message) in milestones {
            if let date = calendar.date(byAdding: unit, value: value, to: weddingDate), date > now {
                manager.scheduleDateNotification(
                    title: "Wedding Milestone",
                    body: message,
                    date: date,
                    identifier: "milestone_\(value)_\(unit)"
                )
            }
        }
        
        // Wedding Morning
        var morningComponents = calendar.dateComponents([.year, .month, .day], from: weddingDate)
        morningComponents.hour = 7
        morningComponents.minute = 0
        if let morningDate = calendar.date(from: morningComponents), morningDate > now {
            manager.scheduleDateNotification(
                title: "💍 Today is the Day!",
                body: "Wishing you a beautiful wedding day filled with love and joy!",
                date: morningDate,
                identifier: "milestone_wedding_morning"
            )
        }
    }
    
    // MARK: - Budget & Payments
    func scheduleBudgetAlerts(wedding: WeddingModel, expenses: [ExpenseModel]) {
        manager.removePendingNotifications(withPrefix: "budget_")
        
        let calendar = Calendar.current
        let now = Date()
        
        // 80% Budget Warning
        if wedding.totalBudget > 0 {
            let usedRatio = wedding.spentBudget / wedding.totalBudget
            if usedRatio >= 0.8 && usedRatio < 1.0 {
                manager.scheduleNotification(
                    title: "💰 Budget Warning",
                    body: "You've used over 80% of your wedding budget. Take a moment to review upcoming expenses.",
                    timeInterval: 1,
                    identifier: "budget_warning_80"
                )
            }
        }
        
        // Payment Reminders
        for expense in expenses where expense.status != .paid {
            // 3 Days before
            if let reminderDate = calendar.date(byAdding: .day, value: -3, to: expense.date), reminderDate > now {
                manager.scheduleDateNotification(
                    title: "💳 Payment Reminder",
                    body: "Your payment for \(expense.category.rawValue) is due in 3 days.",
                    date: reminderDate,
                    identifier: "budget_reminder_\(expense.id)"
                )
            }
            
            // Morning after overdue
            if let overdueDate = calendar.date(byAdding: .day, value: 1, to: expense.date) {
                var overdueMorning = calendar.dateComponents([.year, .month, .day], from: overdueDate)
                overdueMorning.hour = 9
                overdueMorning.minute = 0
                if let alertDate = calendar.date(from: overdueMorning), alertDate > now {
                    manager.scheduleDateNotification(
                        title: "⚠️ Overdue Payment",
                        body: "The payment for \(expense.category.rawValue) was due yesterday. Please check your budget.",
                        date: alertDate,
                        identifier: "budget_overdue_\(expense.id)"
                    )
                }
            }
        }
    }
    
    func notifyPaymentConfirmed(category: String) {
        let title = "✅ Payment Confirmed"
        let body = "Great! The payment for \(category) has been marked as paid."
        manager.scheduleNotification(title: title, body: body, timeInterval: 1)
        NotificationService.shared.saveNotification(title: title, message: body, category: "budget")
    }
    
    // MARK: - Vendors
    func notifyVendorBooked(name: String) {
        let title = "🏪 Vendor Booked!"
        let body = "\(name) is now part of your wedding team. One step closer!"
        manager.scheduleNotification(title: title, body: body, timeInterval: 1)
        NotificationService.shared.saveNotification(title: title, message: body, category: "vendor")
    }
    
    func scheduleVendorWarnings(wedding: WeddingModel) {
        manager.removePendingNotifications(withPrefix: "vendor_")
        let calendar = Calendar.current
        let now = Date()
        
        // 60 days warning for unconfirmed vendors
        if let warningDate = calendar.date(byAdding: .day, value: -60, to: wedding.weddingDate), warningDate > now {
            let unconfirmedCount = wedding.vendors.filter { !$0.isBooked }.count
            if unconfirmedCount > 0 {
                manager.scheduleDateNotification(
                    title: "🏪 Vendor Reminder",
                    body: "You still have \(unconfirmedCount) unconfirmed vendors. Only 60 days to go!",
                    date: warningDate,
                    identifier: "vendor_unconfirmed_60"
                )
            }
        }
        
        // Nudge for "Enquired" status for 14+ days (Simulated - we'd need updatedAt for vendors)
    }
    
    // MARK: - Tasks & Checklist
    func scheduleTaskReminders(tasks: [WeddingTask]) {
        manager.removePendingNotifications(withPrefix: "task_")
        let now = Date()
        
        // Daily overdue task alerts
        let overdueTasks = tasks.filter { !$0.isCompleted && $0.dueDate < now }
        if !overdueTasks.isEmpty {
            manager.scheduleNotification(
                title: "📝 Overdue Tasks",
                body: "You have \(overdueTasks.count) tasks past their due date. Let's get them back on track!",
                timeInterval: 10,
                identifier: "task_overdue_daily"
            )
        }
        
        // Weekly Summary (Monday Morning)
        manager.scheduleWeeklyNotification(
            title: "📅 Weekly Planning Summary",
            body: "A new week begins! Check your checklist to see what's coming up next.",
            weekday: 2, // Monday
            hour: 8,
            minute: 0,
            identifier: "task_weekly_summary"
        )
    }
    
    func notifyAchievement(percentage: Int) {
        let messages = [
            25: "🎉 Great start! 25% of your planning is done.",
            50: "🎉 Halfway there! 50% of your wedding planning is complete.",
            75: "🎉 Almost there! 75% done. You're doing an amazing job!",
            100: "🏆 Congratulations! Everything is planned. Time to celebrate!"
        ]
        
        if let body = messages[percentage] {
            let title = "Planning Milestone Reached"
            manager.scheduleNotification(
                title: title,
                body: body,
                timeInterval: 1,
                identifier: "achievement_\(percentage)"
            )
            NotificationService.shared.saveNotification(title: title, message: body, category: "milestone")
        }
    }
    
    func notifySectionCompleted(sectionName: String) {
        let title = "🌟 Section Complete!"
        let body = "You've finished all tasks in the \(sectionName) group. The next planning phase is now wide open!"
        manager.scheduleNotification(title: title, body: body, timeInterval: 1)
        NotificationService.shared.saveNotification(title: title, message: body, category: "milestone")
    }
    
    // MARK: - Calendar
    func scheduleCalendarReminders(events: [CalendarEventModel]) {
        manager.removePendingNotifications(withPrefix: "cal_")
        let calendar = Calendar.current
        let now = Date()
        
        for event in events {
            // 1 day before
            if let dayBefore = calendar.date(byAdding: .day, value: -1, to: event.date), dayBefore > now {
                manager.scheduleDateNotification(
                    title: "📅 Event Tomorrow",
                    body: "Reminder: \(event.title) is scheduled for tomorrow at \(formatTime(event.date))",
                    date: dayBefore,
                    identifier: "cal_day_\(event.id)"
                )
            }
            
            // 2 hours before
            if let hoursBefore = calendar.date(byAdding: .hour, value: -2, to: event.date), hoursBefore > now {
                manager.scheduleDateNotification(
                    title: "📅 Event Reminder",
                    body: "\(event.title) starts in 2 hours.",
                    date: hoursBefore,
                    identifier: "cal_hour_\(event.id)"
                )
            }
        }
    }
    
    // MARK: - Engagement & Tips
    func scheduleReengagementNudge(weddingDate: Date) {
        manager.removePendingNotifications(withPrefix: "engagement_")
        
        let now = Date()
        let daysToWedding = Calendar.current.dateComponents([.day], from: now, to: weddingDate).day ?? 0
        
        // Only nudge if wedding is within 90 days
        if daysToWedding > 0 && daysToWedding < 90 {
            // Schedule for 7 days from now
            manager.scheduleNotification(
                title: "💍 Your Big Day is Coming!",
                body: "It's been a week since you checked your wedding plan. Let's see what's next on your checklist!",
                timeInterval: 7 * 24 * 60 * 60,
                identifier: "engagement_nudge"
            )
        }
    }
    
    func scheduleSundayTip() {
        manager.scheduleWeeklyNotification(
            title: "💡 Sunday Planning Tip",
            body: "Take 10 minutes tonight to sync with your partner about next week's tasks.",
            weekday: 1, // Sunday
            hour: 19,
            minute: 0,
            identifier: "tip_sunday"
        )
    }
    
    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}
