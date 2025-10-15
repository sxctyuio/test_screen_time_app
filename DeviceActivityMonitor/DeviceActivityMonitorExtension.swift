import DeviceActivity
import ManagedSettings
import FamilyControls
import Foundation
import os
import SwiftUI

// Global App Group ID
let APP_GROUP_ID = "group.com.yourcompany.screentime-test-app"

private let log = Logger(subsystem: "com.yourcompany.screentime-test-app", category: "DeviceActivity")
private let appGroupID = APP_GROUP_ID
private let selectionKey = "familySelection"


public enum Shared {
    public static let appGroupID = APP_GROUP_ID
    public static let selectionKey = "familySelection"

    public static func appGroupDefaults() -> UserDefaults {
        guard let ud = UserDefaults(suiteName: appGroupID) else {
            assertionFailure("App Group not found. Verify Capabilities on BOTH targets and provisioning.")
            return .standard
        }
        return ud
    }
}

final class MyDeviceActivityMonitor: DeviceActivityMonitor {
    
    override init() {
        super.init()
        log.notice("🔧 MyDeviceActivityMonitor initialized")
        print("🔧 MyDeviceActivityMonitor initialized")
        print("📱 iOS Version: \(UIDevice.current.systemVersion)")
        print("🔧 Extension loaded successfully")
    }

    override func intervalDidStart(for activity: DeviceActivityName) {
        log.notice("intervalDidStart: \(activity.rawValue)")
        print("🚀 EXTENSION: intervalDidStart called for activity: \(activity.rawValue)")
    }

    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        log.notice("eventDidReachThreshold: \(event.rawValue) in \(activity.rawValue)")
        print("⏰ EXTENSION: eventDidReachThreshold called - Event: \(event.rawValue), Activity: \(activity.rawValue)")

        // Check if this is our "twoMinutes" event
        if event.rawValue == "twoMinutes" {
            print("🚨 EXTENSION: 2-minute threshold reached for twoMinutes event!")
            
            guard let selection = loadSelectionFromAppGroup() else {
                log.error("No saved FamilyActivitySelection found")
                print("❌ EXTENSION: No saved FamilyActivitySelection found")
                return
            }

            // Apply shields (block the chosen apps / categories / domains)
            let store = ManagedSettingsStore()
            store.shield.applications = selection.applicationTokens
            store.shield.applicationCategories = .specific(selection.categoryTokens)
            store.shield.webDomains = selection.webDomainTokens

            print("🛡️ EXTENSION: Applied shields for \(selection.applicationTokens.count) apps, \(selection.categoryTokens.count) categories, \(selection.webDomainTokens.count) domains")
        } else {
            print("ℹ️ EXTENSION: Event threshold reached but not our target event: \(event.rawValue)")
        }
    }

    // Optional warnings (e.g., a pre-block heads-up)
    override func eventWillReachThresholdWarning(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        log.notice("eventWillReachThresholdWarning: \(event.rawValue) in \(activity.rawValue)")
        print("⚠️ EXTENSION: eventWillReachThresholdWarning - Event: \(event.rawValue), Activity: \(activity.rawValue)")
    }

    // MARK: - Shared selection
    private func loadSelectionFromAppGroup() -> FamilyActivitySelection? {
        guard
            let data = UserDefaults(suiteName: appGroupID)?.data(forKey: selectionKey),
            let sel = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data)
        else { 
            print("❌ EXTENSION: Failed to load selection from App Group")
            return nil 
        }
        print("✅ EXTENSION: Successfully loaded selection from App Group")
        return sel
    }
}
