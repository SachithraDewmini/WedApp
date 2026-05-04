//
//  HomeView.swift
//  WedPlan
//

import SwiftUI

struct HomeView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @StateObject private var weddingVM = WeddingViewModel()
    @StateObject private var vendorVM = VendorViewModel()
    @State private var selectedTab: Int = 0
    @StateObject private var guestVM = GuestViewModel()
    @StateObject private var calendarVM = CalendarViewModel()
    @StateObject private var budgetVM = BudgetViewModel()
    @State private var showNotifications = false
    @StateObject private var notificationService = NotificationService.shared
    
    var unreadCount: Int {
        notificationService.notifications.filter { !$0.isRead }.count
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            // Home Tab
            HomeContentView(
                guestVM: guestVM,
                vendorVM: vendorVM,
                calendarVM: calendarVM,
                budgetVM: budgetVM,
                showNotifications: $showNotifications,
                unreadCount: unreadCount
            )
                .environmentObject(authVM)
                .environmentObject(weddingVM)
                .environmentObject(guestVM)
                .environmentObject(vendorVM)
                .environmentObject(calendarVM)
                .environmentObject(budgetVM)
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }
                .tag(0)

            BudgetView()
                .environmentObject(weddingVM)
                .environmentObject(budgetVM)
                .tabItem {
                    Label("Budget", systemImage: "creditcard.fill")
                }
                .tag(1)

            GuestsView()
                .environmentObject(weddingVM)
                .environmentObject(guestVM)
                .tabItem {
                    Label("Guests", systemImage: "person.2.fill")
                }
                .tag(2)

            TasksView()
                .environmentObject(weddingVM)
                .tabItem {
                    Label("Tasks", systemImage: "checklist")
                }
                .tag(3)

            MoreView()
                .environmentObject(authVM)
                .environmentObject(weddingVM)
                .environmentObject(budgetVM)
                .environmentObject(guestVM)
                .environmentObject(vendorVM)
                .environmentObject(calendarVM)
                .tabItem {
                    Label("More", systemImage: "ellipsis.circle.fill")
                }
                .tag(4)
        }
        .accentColor(AppColors.primary)
        .task {
            await weddingVM.loadWedding()
            weddingVM.syncToWidget(guestCount: guestVM.confirmedCount)
            if let wedding = weddingVM.wedding {
                await guestVM.loadGuests(weddingId: wedding.id)
                await vendorVM.loadVendors(weddingId: wedding.id)
                await calendarVM.loadEvents(weddingId: wedding.id)
                await budgetVM.loadExpenses(weddingId: wedding.id)
                WeddingNotificationService.shared.scheduleBudgetAlerts(wedding: wedding, expenses: budgetVM.expenses)
                WeddingNotificationService.shared.scheduleReengagementNudge(weddingDate: wedding.weddingDate)
            }
        }
        .onAppear {
            weddingVM.startListening()
            notificationService.startListening()
            if let wedding = weddingVM.wedding {
                Task {
                    await guestVM.loadGuests(weddingId: wedding.id)
                    await vendorVM.loadVendors(weddingId: wedding.id)
                    await calendarVM.loadEvents(weddingId: wedding.id)
                    await budgetVM.loadExpenses(weddingId: wedding.id)
                    WeddingNotificationService.shared.scheduleBudgetAlerts(wedding: wedding, expenses: budgetVM.expenses)
                    WeddingNotificationService.shared.scheduleReengagementNudge(weddingDate: wedding.weddingDate)
                    weddingVM.syncToWidget(guestCount: guestVM.confirmedCount)
                    _ = calendarVM.checkCalendarAuthorization()
                }
            }
        }
    }
}

// MARK: - Home Content View
struct HomeContentView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var weddingVM: WeddingViewModel
    @ObservedObject var guestVM: GuestViewModel
    @ObservedObject var vendorVM: VendorViewModel
    @ObservedObject var calendarVM: CalendarViewModel
    @ObservedObject var budgetVM: BudgetViewModel
    @Binding var showNotifications: Bool
    let unreadCount: Int
    
    init(guestVM: GuestViewModel, vendorVM: VendorViewModel, calendarVM: CalendarViewModel, budgetVM: BudgetViewModel, showNotifications: Binding<Bool>, unreadCount: Int) {
        self.guestVM = guestVM
        self.vendorVM = vendorVM
        self.calendarVM = calendarVM
        self.budgetVM = budgetVM
        self._showNotifications = showNotifications
        self.unreadCount = unreadCount
    }
    
    // Combined upcoming items from tasks, budget payments, and calendar events
    private var upcomingItems: [(date: Date, title: String, type: UpcomingType, icon: String, color: Color)] {
        var items: [(date: Date, title: String, type: UpcomingType, icon: String, color: Color)] = []
        
        // Add tasks
        if let wedding = weddingVM.wedding {
            for task in wedding.tasks where !task.isCompleted {
                items.append((
                    date: task.dueDate,
                    title: task.title,
                    type: .task,
                    icon: taskCategoryIcon(task.category),
                    color: Color(hex: task.priority.color)
                ))
            }
        }
        
        // Add calendar events
        for event in calendarVM.events where event.date > Date() {
            items.append((
                date: event.date,
                title: event.title,
                type: .event,
                icon: event.category.icon,
                color: event.category.color
            ))
        }
        
        // Add budget payment due dates (expenses with pending or partial status)
        for expense in budgetVM.expenses where expense.status != .paid {
            items.append((
                date: expense.date,
                title: "Payment: \(expense.category.rawValue)",
                type: .payment,
                icon: "creditcard.fill",
                color: .orange
            ))
        }
        
        // Sort by date
        return items.sorted { $0.date < $1.date }.prefix(5).map { $0 }
    }
    
    enum UpcomingType {
        case task
        case event
        case payment
        
        var label: String {
            switch self {
            case .task: return "Task"
            case .event: return "Event"
            case .payment: return "Payment"
            }
        }
    }
    
    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    
                    // MARK: - Header with Greeting and Notification Bell
                    HStack {
                        if let user = authVM.currentUser {
                            HomeHeaderView(
                                brideName: user.brideName,
                                groomName: user.groomName
                            )
                        }
                        
                        Spacer()
                        
                        // Notification Bell Button
                        Button(action: {
                            showNotifications = true
                        }) {
                            ZStack {
                                Circle()
                                    .fill(Color.white)
                                    .frame(width: 40, height: 40)
                                    .shadow(color: Color.black.opacity(0.1), radius: 4, x: 0, y: 2)
                                
                                Image(systemName: "bell.fill")
                                    .font(.system(size: 18))
                                    .foregroundColor(AppColors.primary)
                                
                                if unreadCount > 0 {
                                    Circle()
                                        .fill(Color.red)
                                        .frame(width: 10, height: 10)
                                        .offset(x: 10, y: -10)
                                }
                            }
                        }
                        .scaleButtonEffect()
                        .accessibilityLabel("Notifications")
                        .accessibilityValue(unreadCount > 0 ? "\(unreadCount) unread notifications" : "No unread notifications")
                        .accessibilityHint("Tap to see your wedding alerts and updates")
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    .sheet(isPresented: $showNotifications) {
                        NotificationsView()
                            .environmentObject(NotificationService.shared)
                    }
                    
                    if let wedding = weddingVM.wedding {
                        
                        HomeDaysCountCard(
                            daysUntilWedding: max(0, wedding.daysUntilWedding),
                            weddingDate: wedding.weddingDate,
                            progress: wedding.taskProgress
                        )
                        
                        // MARK: - Stats Grid (2x2)
                        LazyVGrid(columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible())
                        ], spacing: 16) {
                            // Budget Used Card
                            HomeStatsCard(
                                title: "Budget used",
                                value: formatCurrency(wedding.spentBudget),
                                subtitle: "of \(formatCurrency(wedding.totalBudget))",
                                icon: "creditcard.fill",
                                color: AppColors.primary
                            )
                            
                            // Guests Confirmed Card
                            HomeStatsCard(
                                title: "Guests Confirmed",
                                value: "\(guestVM.confirmedCount)",
                                subtitle: getGuestSubtitle(count: guestVM.confirmedCount),
                                icon: "person.2.fill",
                                color: .blue
                            )
                            
                            // Vendor Booked Card
                            HomeStatsCard(
                                title: "Vendor booked",
                                value: "\(vendorVM.bookedCount)",
                                subtitle: "\(vendorVM.depositCount + vendorVM.enquiredCount) pending",
                                icon: "storefront.fill",
                                color: .orange
                            )
                            
                            // Tasks Done Card
                            HomeStatsCard(
                                title: "Tasks done",
                                value: "\(wedding.completedTasksCount)/\(wedding.tasks.count)",
                                subtitle: "\(Int(wedding.taskProgress * 100))% complete",
                                icon: "checklist",
                                color: .green
                            )
                        }
                        .padding(.horizontal, 20)


                        
                        // MARK: - Upcoming Section (Combined)
                        HomeUpcomingCombinedSection(upcomingItems: upcomingItems)
                            .padding(.horizontal, 20)
                        
                    } else {
                        if weddingVM.isLoading {
                            ProgressView("Loading your wedding plan...")
                                .padding(.top, 100)
                        } else {
                            HomeEmptyStateView()
                        }
                    }
                    
                    Spacer(minLength: 30)
                }
                .padding(.top, 16)
                .padding(.bottom, 30)
            }
            .background(AppColors.background.ignoresSafeArea())
            .navigationBarHidden(true)
        }
        .onAppear {
            if let wedding = weddingVM.wedding {
                Task {
                    // Fetch data in parallel to improve performance
                    async let loadGuests: () = guestVM.loadGuests(weddingId: wedding.id)
                    async let loadVendors: () = vendorVM.loadVendors(weddingId: wedding.id)
                    async let loadExpenses: () = budgetVM.loadExpenses(weddingId: wedding.id)
                    
                    _ = await [loadGuests, loadVendors, loadExpenses]
                    
                    _ = calendarVM.checkCalendarAuthorization()
                    weddingVM.syncToWidget(guestCount: guestVM.confirmedCount)
                }
            }
        }
        .onChange(of: weddingVM.wedding?.taskProgress) { _, _ in weddingVM.syncToWidget(guestCount: guestVM.confirmedCount) }
        .onChange(of: weddingVM.wedding?.id) { _, _ in weddingVM.syncToWidget(guestCount: guestVM.confirmedCount) }
        .onChange(of: guestVM.confirmedCount) { _, _ in weddingVM.syncToWidget(guestCount: guestVM.confirmedCount) }
        .onChange(of: budgetVM.expenses.count) { _, _ in weddingVM.syncToWidget(guestCount: guestVM.confirmedCount) }
    }
    
    private func formatCurrency(_ amount: Double) -> String {
        if amount >= 1000 {
            let thousands = amount / 1000
            return String(format: "LKR %.0fk", thousands)
        }
        return String(format: "LKR %.0f", amount)
    }
    
    private func getGuestSubtitle(count: Int) -> String {
        if count > 0 {
            let weeklyGrowth = max(1, Int(Double(count) * 0.15))
            return "+\(weeklyGrowth) this week"
        }
        return "Add guests"
    }
    
    private func taskCategoryIcon(_ category: WeddingTask.TaskCategory) -> String {
        switch category {
        case .venue: return "building.2.fill"
        case .catering: return "fork.knife"
        case .attire: return "tshirt.fill"
        case .photography: return "camera.fill"
        case .music: return "music.note"
        case .flowers: return "leaf.fill"
        case .legal: return "doc.fill"
        case .honeymoon: return "airplane"
        case .other: return "bell.fill"
        }
    }
}

// MARK: - Home Upcoming Combined Section
struct HomeUpcomingCombinedSection: View {
    let upcomingItems: [(date: Date, title: String, type: HomeContentView.UpcomingType, icon: String, color: Color)]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("UPCOMING")
                .font(AppFonts.subheading(16))
                .foregroundColor(AppColors.textPrimary)
                .padding(.horizontal, 4)
            
            if upcomingItems.isEmpty {
                HStack {
                    Spacer()
                    VStack(spacing: 12) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 40))
                            .foregroundColor(AppColors.success)
                        Text("All caught up!")
                            .font(AppFonts.body(14))
                            .foregroundColor(AppColors.textSecondary)
                        Text("No upcoming tasks or events")
                            .font(AppFonts.caption(12))
                            .foregroundColor(AppColors.textLight)
                    }
                    .padding(30)
                    Spacer()
                }
                .background(Color.white)
                .cornerRadius(16)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(upcomingItems.enumerated()), id: \.offset) { index, item in
                        HomeUpcomingCombinedRow(
                            date: item.date,
                            title: item.title,
                            type: item.type,
                            icon: item.icon,
                            color: item.color
                        )
                        
                        if index < upcomingItems.count - 1 {
                            Divider()
                                .padding(.leading, 60)
                        }
                    }
                }
                .background(Color.white)
                .cornerRadius(16)
                .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
            }
        }
    }
}

// MARK: - Home Upcoming Combined Row
struct HomeUpcomingCombinedRow: View {
    let date: Date
    let title: String
    let type: HomeContentView.UpcomingType
    let icon: String
    let color: Color
    
    var daysUntilDue: Int {
        Calendar.current.dateComponents([.day], from: Date(), to: date).day ?? 0
    }
    
    var dueDateText: String {
        if daysUntilDue < 0 {
            return "Overdue"
        } else if daysUntilDue == 0 {
            return "Today"
        } else if daysUntilDue == 1 {
            return "Tomorrow"
        } else {
            return "\(daysUntilDue) days left"
        }
    }
    
    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, h:mm a"
        return formatter.string(from: date)
    }
    
    var typeColor: Color {
        switch type {
        case .task:
            return AppColors.primary
        case .event:
            return .purple
        case .payment:
            return .orange
        }
    }
    
    var typeLabel: String {
        switch type {
        case .task:
            return "Task"
        case .event:
            return "Event"
        case .payment:
            return "Payment"
        }
    }
    
    var body: some View {
        HStack(spacing: 16) {
            // Icon
            ZStack {
                Circle()
                    .fill(color.opacity(0.1))
                    .frame(width: 40, height: 40)
                
                Image(systemName: icon)
                    .font(.system(size: 18))
                    .foregroundColor(color)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(AppFonts.subheading(15))
                    .foregroundColor(AppColors.textPrimary)
                
                HStack(spacing: 8) {
                    Text(typeLabel)
                        .font(AppFonts.caption(11))
                        .foregroundColor(typeColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(typeColor.opacity(0.1))
                        .cornerRadius(4)
                    
                    Text(dueDateText)
                        .font(AppFonts.caption(12))
                        .foregroundColor(daysUntilDue < 0 ? AppColors.error : AppColors.textSecondary)
                    
                    if daysUntilDue >= 0 && daysUntilDue <= 7 {
                        Text(formattedDate)
                            .font(AppFonts.caption(11))
                            .foregroundColor(AppColors.textLight)
                    }
                }
            }
            
            Spacer()
            
            if daysUntilDue >= 0 && daysUntilDue <= 3 {
                Circle()
                    .fill(color)
                    .frame(width: 8, height: 8)
            } else if daysUntilDue < 0 {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 14))
                    .foregroundColor(AppColors.error)
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .speakable("\(title). \(typeLabel). \(dueDateText).")
    }
}

// MARK: - Home Header View
struct HomeHeaderView: View {
    let brideName: String
    let groomName: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(greetingText())
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(AppColors.textSecondary)
            
            Text("\(brideName) & \(groomName)")
                .font(.system(size: 28, weight: .bold, design: .serif))
                .foregroundColor(AppColors.textPrimary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(greetingText()) \(brideName) and \(groomName)")
        .speakable("\(greetingText()) \(brideName) and \(groomName)")
    }
    
    private func greetingText() -> String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 0..<12: return "Good morning,"
        case 12..<17: return "Good afternoon,"
        default: return "Good evening,"
        }
    }
}

// MARK: - Home Days Count Card with Dark Text for Light Background
struct HomeDaysCountCard: View {
    let daysUntilWedding: Int
    let weddingDate: Date
    let progress: Double
    
    var body: some View {
        ZStack {
            // Background Image with Very Light Gradient Overlay
            Group {
                if let _ = UIImage(named: "wedding_background") {
                    Image("wedding_background")
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(height: 200)
                        .clipped()
                        .overlay(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.4),
                                    Color.white.opacity(0.2)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                } else {
                    AppColors.splashGradient
                }
            }
            .frame(height: 200)
            .cornerRadius(24)
            .shadow(color: Color.black.opacity(0.1), radius: 15, x: 0, y: 10)
            
            // Content with BLACK/DARK TEXT for light background
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Days until your wedding")
                        .font(AppFonts.body(14))
                        .foregroundColor(Color(hex: "#1A1A1A"))
                    
                    Text("\(daysUntilWedding)")
                        .font(.system(size: 48, weight: .bold, design: .rounded))
                        .foregroundColor(Color(hex: "#1A1A1A"))
                }
                
                HStack {
                    Image(systemName: "calendar")
                        .font(.system(size: 14))
                        .foregroundColor(Color(hex: "#1A1A1A"))
                    Text(formatWeddingDate(weddingDate))
                        .font(AppFonts.body(14))
                        .foregroundColor(Color(hex: "#1A1A1A"))
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Planning complete")
                            .font(AppFonts.caption(12))
                            .foregroundColor(Color(hex: "#1A1A1A"))
                        Spacer()
                        Text("\(Int(progress * 100))%")
                            .font(AppFonts.subheading(14))
                            .foregroundColor(AppColors.primary) 
                    }
                    
                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            Rectangle()
                                .fill(Color.gray.opacity(0.2))
                                .frame(height: 8)
                                .cornerRadius(4)
                            
                            Rectangle()
                                .fill(AppColors.primary)
                                .frame(width: geometry.size.width * progress, height: 8)
                                .cornerRadius(4)
                        }
                    }
                    .frame(height: 8)
                }
            }
            .padding(20)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Wedding Countdown")
        .accessibilityValue("\(daysUntilWedding) days until your wedding on \(formatWeddingDate(weddingDate)). Planning is \(Int(progress * 100)) percent complete.")
        .speakable("\(daysUntilWedding) days until your wedding on \(formatWeddingDate(weddingDate)). Planning is \(Int(progress * 100)) percent complete.")
        .frame(height: 200)
        .padding(.horizontal, 20)
    }
    
    private func formatWeddingDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE - d MMMM yyyy"
        return formatter.string(from: date)
    }
}

// MARK: - Home Stats Card
struct HomeStatsCard: View {
    let title: String
    let value: String
    let subtitle: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .foregroundColor(color)
                Spacer()
                Text(title)
                    .font(AppFonts.caption(11))
                    .foregroundColor(AppColors.textSecondary)
            }
            
            Text(value)
                .font(AppFonts.heading(20))
                .foregroundColor(AppColors.textPrimary)
            
            Text(subtitle)
                .font(AppFonts.caption(11))
                .foregroundColor(AppColors.textLight)
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(value)")
        .accessibilityHint(subtitle)
        .speakable("\(title): \(value). \(subtitle)")
    }
}

// MARK: - Home Empty State View
struct HomeEmptyStateView: View {
    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "heart.circle")
                .font(.system(size: 70))
                .foregroundColor(AppColors.primary.opacity(0.5))
            Text("No wedding plan yet")
                .font(AppFonts.heading(20))
                .foregroundColor(AppColors.textPrimary)
            Text("Complete your profile to create\nyour wedding plan")
                .font(AppFonts.body(14))
                .foregroundColor(AppColors.textSecondary)
                .multilineTextAlignment(.center)
            Spacer()
        }
        .padding(40)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("No wedding plan yet")
        .accessibilityHint("You need to complete your profile first")
    }
}

// MARK: - Notifications View
struct NotificationsView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var notificationService: NotificationService
    
    var body: some View {
        NavigationView {
            List {
                if notificationService.notifications.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "bell.slash")
                            .font(.system(size: 40))
                            .foregroundColor(AppColors.textLight)
                        Text("No notifications yet")
                            .font(.system(size: 16))
                            .foregroundColor(AppColors.textSecondary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 200)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                } else {
                    ForEach(notificationService.notifications) { notification in
                        NotificationRow(notification: notification)
                    }
                    .onDelete(perform: deleteNotifications)
                }
            }
            .navigationTitle("Notifications")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(AppColors.primary)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    if !notificationService.notifications.isEmpty {
                        Button("Mark All Read") {
                            notificationService.markAllAsRead()
                        }
                        .foregroundColor(AppColors.primary)
                    }
                }
            }
        }
    }
    
    private func deleteNotifications(at offsets: IndexSet) {
        for index in offsets {
            let id = notificationService.notifications[index].id
            notificationService.deleteNotification(id: id)
        }
    }
}

// MARK: - Notification Row
struct NotificationRow: View {
    let notification: NotificationModel
    @EnvironmentObject var notificationService: NotificationService
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Notification Icon
            Circle()
                .fill(notification.isRead ? Color.gray.opacity(0.3) : AppColors.primary)
                .frame(width: 10, height: 10)
                .padding(.top, 8)
            
            // Content
            VStack(alignment: .leading, spacing: 4) {
                Text(notification.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(notification.isRead ? AppColors.textSecondary : AppColors.textPrimary)
                
                Text(notification.message)
                    .font(.system(size: 14))
                    .foregroundColor(AppColors.textSecondary)
                    .lineLimit(2)
                
                Text(formatTime(notification.timestamp))
                    .font(.system(size: 11))
                    .foregroundColor(AppColors.textLight)
            }
            
            Spacer()
            
            if !notification.isRead {
                Button(action: {
                    notificationService.markAsRead(id: notification.id)
                }) {
                    Text("Mark Read")
                        .font(.system(size: 12))
                        .foregroundColor(AppColors.primary)
                }
            }
        }
        .padding(.vertical, 8)
    }
    
    private func formatTime(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}


