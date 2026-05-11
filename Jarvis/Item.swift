import Foundation
import SwiftData

// MARK: - Life Admin (Tasks & Subscriptions)
@Model
final class LifeAdminTask {
    var title: String
    var dueDate: Date
    var isCompleted: Bool
    var category: String // e.g., "University", "Personal", "Subscription"
    
    init(title: String, dueDate: Date, category: String = "General") {
        self.title = title
        self.dueDate = dueDate
        self.isCompleted = false
        self.category = category
    }
}

// MARK: - Content Manager (Redline Visuals)
@Model
final class ContentProject {
    var title: String
    var status: String // "Concept", "Filming", "DaVinci Edit", "After Effects", "Published"
    var targetDate: Date
    
    init(title: String, status: String, targetDate: Date) {
        self.title = title
        self.status = status
        self.targetDate = targetDate
    }
}

// MARK: - Finance Manager
@Model
final class FinanceLog {
    var amount: Double
    var merchant: String
    var dateLogged: Date
    var category: String
    
    init(amount: Double, merchant: String, category: String) {
        self.amount = amount
        self.merchant = merchant
        self.dateLogged = Date()
        self.category = category
    }
}
