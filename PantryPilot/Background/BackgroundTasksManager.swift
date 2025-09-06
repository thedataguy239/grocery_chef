import Foundation
import BackgroundTasks

final class BackgroundTasksManager {
    static let shared = BackgroundTasksManager()
    private init() {}

    func registerTasks() {
        // Register identifiers in Info.plist in a real app
        // BGTaskScheduler.shared.register(forTaskWithIdentifier: "com.example.PantryPilot.refresh", using: nil) { task in
        //     self.handleRefresh(task: task as! BGAppRefreshTask)
        // }
        // Optionally schedule a seed refresh on app launch (non-BG fallback)
        Task { await self.refreshDealsNow() }
    }

    private func handleRefresh(task: BGAppRefreshTask) {
        task.setTaskCompleted(success: true)
    }

    func refreshDealsNow() async {
        let provider = DealsProviderManager.shared.selected
        let services: DealsService = {
            switch provider { case .mock: return MockDealsService(); case .email: return EmailDealsService(); case .flipp: return FlippDealsService(); case .kroger: return KrogerDealsService() }
        }()
        let interval = DateInterval(start: Date().startOfWeek, end: Date().startOfWeek.addingTimeInterval(7*24*3600))
        _ = try? await services.fetchDeals(for: interval)
    }
}
