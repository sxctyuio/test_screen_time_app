import SwiftUI
import FamilyControls
import DeviceActivity

private let appGroupID = "group.com.yourcompany.screentime-test-app"
private let selectionKey = "familySelection"

extension DeviceActivityName {
    static let daily = Self("daily")
}

extension DeviceActivityEvent.Name {
    static let twoMinutes = Self("twoMinutes")
}

struct ContentView: View {
    @State private var isAuthorized = false
    @State private var showPicker = false
    @State private var selection = FamilyActivitySelection()
    @State private var isMonitoring = false
    private let center = DeviceActivityCenter()

    var body: some View {
        VStack(spacing: 16) {
            Text(isAuthorized ? "Authorized ✅" : "Not authorized ❌")

            Button("Request Screen Time Permission") {
                Task { await requestAuth() }
            }

            Button("Pick apps to manage") {
                showPicker = true
            }
            .disabled(!isAuthorized)

            Button(isMonitoring ? "Stop monitoring" : "Start monitoring (6 sec test)") {
                if isMonitoring {
                    stopMonitoring()
                } else {
                    Task {
                        do {
                            print("🚀 Starting monitoring process...")
                            try saveSelectionToAppGroup(selection)
                            print("✅ Selection saved to App Group")
                            try await startMonitoring(with: selection)
                            print("✅ Monitoring started successfully")
                            isMonitoring = true
                        } catch {
                            print("❌ Start monitoring failed: \(error)")
                        }
                    }
                }
            }
            
            Button("Test Extension Directly") {
                // Test if we can trigger the extension manually
                print("🧪 Testing extension directly...")
                if let userDefaults = UserDefaults(suiteName: "group.com.yourcompany.screentime-test-app") {
                    userDefaults.set(true, forKey: "testExtension")
                    print("✅ Set test flag in App Group")
                } else {
                    print("❌ Failed to access App Group")
                }
            }
            .disabled(!isAuthorized)
        }
        .padding()
        .familyActivityPicker(isPresented: $showPicker, selection: $selection)
        .task {
            print("🔧 App starting up...")
            // restore selection if you have a saved one
            if let restored = loadSelectionFromAppGroup() {
                selection = restored
                print("📱 Restored previous selection")
            }
            // check current auth state
            isAuthorized = (AuthorizationCenter.shared.authorizationStatus == .approved)
            print("🔐 Authorization status: \(isAuthorized ? "Approved" : "Not approved")")
            
            // Check if monitoring is already active and clean up if needed
            let activeActivities = center.activities
            if !activeActivities.isEmpty {
                print("📊 Found existing monitoring sessions: \(activeActivities.map { $0.rawValue })")
                // Clean up any existing sessions to prevent conflicts
                center.stopMonitoring(activeActivities)
                print("🧹 Cleaned up existing monitoring sessions")
                isMonitoring = false
            } else {
                print("📊 No existing monitoring sessions found")
                isMonitoring = false
            }
            print("🏁 App startup complete")
        }
        .onChange(of: showPicker) { presented in
            if !presented {
                // picker dismissed -> persist latest selection
                try? saveSelectionToAppGroup(selection)
            }
        }
    }

    public enum Shared {
    // TODO: Replace with your real App Group id (must match Signing & Capabilities on both targets)
    public static let appGroupID = "group.com.yourcompany.screentime-test-app"
    public static let selectionKey = "familySelection"

    public static func appGroupDefaults() -> UserDefaults {
        guard let ud = UserDefaults(suiteName: appGroupID) else {
            assertionFailure("App Group not found. Verify Capabilities on BOTH targets and provisioning.")
            return .standard
        }
        return ud
    }
}
    // MARK: - Permissions
    private func requestAuth() async {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            isAuthorized = (AuthorizationCenter.shared.authorizationStatus == .approved)
        } catch {
            isAuthorized = false
            print("Auth error: \(error)")
        }
    }

    // MARK: - Persistence (App Group)
    private func saveSelectionToAppGroup(_ sel: FamilyActivitySelection) throws {
        let data = try JSONEncoder().encode(sel)
        UserDefaults(suiteName: appGroupID)?.set(data, forKey: selectionKey)
    }

    private func loadSelectionFromAppGroup() -> FamilyActivitySelection? {
        guard
            let data = UserDefaults(suiteName: appGroupID)?.data(forKey: selectionKey),
            let sel = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data)
        else { return nil }
        return sel
    }

    // MARK: - Monitoring (≥ 15 min interval)
    private func startMonitoring(with selection: FamilyActivitySelection) async throws {
        print("🛠️ Starting monitoring setup...")
        
        // Stop any existing monitoring first to prevent conflicts
        stopMonitoring()
        
        // Add a small delay to ensure cleanup is complete
        print("⏳ Waiting for cleanup to complete...")
        try await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
        
        // Create a schedule that starts now and runs for the rest of the day
        let now = Date()
        let calendar = Calendar.current
        let currentHour = calendar.component(.hour, from: now)
        let currentMinute = calendar.component(.minute, from: now)
        
        let schedule = DeviceActivitySchedule(
            intervalStart: DateComponents(hour: currentHour, minute: currentMinute),
            intervalEnd:   DateComponents(hour: 23, minute: 59),
            repeats: true
        )
        print("📅 Created schedule: 00:00 - 23:59")
        
        // 0.1 minutes threshold (6 seconds) for testing
        let twoMin = DateComponents(second: 6) // event threshold, OK below 15 min.
        print("⏰ Set threshold: 6 seconds (for testing)")

        // Check if we have any selection
        let hasApps = !selection.applicationTokens.isEmpty
        let hasCategories = !selection.categoryTokens.isEmpty
        let hasWebDomains = !selection.webDomainTokens.isEmpty
        
        if !hasApps && !hasCategories && !hasWebDomains {
            print("❌ No apps, categories, or web domains selected!")
            print("Please select some apps or categories to monitor")
            return
        }
        
        let event = DeviceActivityEvent(
            applications: selection.applicationTokens,
            categories: selection.categoryTokens,
            webDomains: selection.webDomainTokens,
            threshold: twoMin
        )
        print("🎯 Created event with \(selection.applicationTokens.count) apps, \(selection.categoryTokens.count) categories, \(selection.webDomainTokens.count) domains")

        // Dictionary keyed by event name
        print("🚀 Starting device activity monitoring...")
        print("Schedule: \(schedule)")
        print("Event: \(event)")
        print("Event name: twoMinutes")
        print("Activity name: daily")
        
        do {
            try await center.startMonitoring(.daily, during: schedule, events: [.twoMinutes: event])
            print("✅ Device activity monitoring started successfully")
            
            // Check if monitoring is actually active
            let activeActivities = center.activities
            print("📊 Active monitoring activities: \(activeActivities.map { $0.rawValue })")
            
        } catch {
            print("❌ Failed to start device activity monitoring: \(error)")
        }
    }
    
    private func stopMonitoring() {
        // Stop all monitoring activities to clear any conflicts
        let allActivities = center.activities
        if !allActivities.isEmpty {
            center.stopMonitoring(allActivities)
            print("🛑 Stopped all monitoring activities: \(allActivities.map { $0.rawValue })")
        }
        isMonitoring = false
        print("🛑 Device activity monitoring stopped")
    }
}
