# Screen Time Test App

A comprehensive iOS Screen Time application with Device Activity Monitor Extension for monitoring and blocking app usage based on time thresholds.

## Features

- **Family Controls Integration**: Request and manage Screen Time permissions
- **App/Category Selection**: Choose which apps and categories to monitor
- **Device Activity Monitoring**: Track usage with configurable time thresholds
- **Automatic Blocking**: Apply shields when usage limits are exceeded
- **App Groups Communication**: Share data between main app and extension
- **Comprehensive Logging**: Debug-friendly logs with emoji indicators

## Architecture

### Main App (`screentime test app`)
- SwiftUI-based interface for user interaction
- Family Controls authorization handling
- App/category selection via `FamilyActivityPicker`
- Device Activity monitoring setup and management
- App Groups integration for data persistence

### Device Activity Monitor Extension (`DeviceActivityMonitor`)
- Background monitoring of device activity
- Automatic shield application when thresholds are reached
- App Groups communication for configuration data
- Comprehensive logging for debugging

## Key Components

### 1. Authorization & Selection
```swift
// Request Screen Time permissions
AuthorizationCenter.shared.requestAuthorization(for: .individual)

// Present app/category picker
FamilyActivityPicker(selection: $selection)
```

### 2. Device Activity Monitoring
```swift
// Create monitoring schedule
let schedule = DeviceActivitySchedule(
    intervalStart: DateComponents(hour: currentHour, minute: currentMinute),
    intervalEnd: DateComponents(hour: 23, minute: 59),
    repeats: true
)

// Define usage threshold
let event = DeviceActivityEvent(
    applications: selection.applicationTokens,
    categories: selection.categoryTokens,
    webDomains: selection.webDomainTokens,
    threshold: DateComponents(second: 6) // 6 seconds for testing
)
```

### 3. Extension Implementation
```swift
final class MyDeviceActivityMonitor: DeviceActivityMonitor {
    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        // Apply shields when threshold is reached
        let store = ManagedSettingsStore()
        store.shield.applications = selection.applicationTokens
        store.shield.applicationCategories = .specific(selection.categoryTokens)
        store.shield.webDomains = selection.webDomainTokens
    }
}
```

## Setup Requirements

### Xcode Configuration
1. **Target Dependencies**: Add `DeviceActivityMonitor` to main app's dependencies
2. **Copy Files Build Phase**: Embed extension in `PlugIns` folder
3. **Code Signing**: Ensure both targets use the same signing certificate
4. **Deployment Target**: iOS 16.4+ for both main app and extension

### Entitlements
- **Main App**: `com.apple.developer.family-controls`
- **Extension**: `com.apple.developer.family-controls`
- **App Groups**: `group.com.yourcompany.screentime-test-app`

### Critical Configuration
- **NSExtensionPrincipalClass**: Must match actual class name (`MyDeviceActivityMonitor`)
- **App Group ID**: Consistent across main app and extension
- **Bundle Identifiers**: Properly configured for both targets

## Debugging

### Extension Logs
Look for these logs in Xcode Device Console:
- `🔧 MyDeviceActivityMonitor initialized` - Extension loaded
- `🚀 EXTENSION: intervalDidStart called` - Monitoring started
- `⏰ EXTENSION: eventDidReachThreshold called` - Threshold reached
- `🛡️ EXTENSION: Applied shields` - Apps blocked

### Common Issues
1. **Extension not loading**: Check `NSExtensionPrincipalClass` in Info.plist
2. **No logs appearing**: Verify extension is properly embedded
3. **Signing issues**: Ensure both targets use same certificate
4. **iOS 16.7 compatibility**: Some Screen Time APIs may have limitations

## Usage

1. **Launch the app** and grant Screen Time permissions
2. **Select apps/categories** to monitor using the picker
3. **Start monitoring** with a 6-second test threshold
4. **Use selected apps** for more than 6 seconds
5. **Observe shields** being applied automatically

## Technical Notes

- **App Groups**: Used for sharing `FamilyActivitySelection` data between processes
- **JSON Encoding**: `FamilyActivitySelection` objects are serialized for storage
- **Session Management**: Proper cleanup of monitoring sessions to prevent conflicts
- **Logging**: Both structured (`os.Logger`) and print-based logging for debugging

## Repository Structure

```
screentime test app/
├── screentime test app/           # Main app source
│   ├── ContentView.swift          # Main UI and logic
│   ├── screentime_test_appApp.swift # App entry point
│   └── Assets.xcassets/          # App resources
├── DeviceActivityMonitor/         # Extension source
│   ├── DeviceActivityMonitorExtension.swift # Extension logic
│   ├── Info.plist                # Extension configuration
│   └── DeviceActivityMonitor.entitlements # Extension permissions
└── screentime test app.xcodeproj/ # Xcode project
```

## License

This project is for educational and testing purposes. Screen Time APIs require proper Apple Developer Program membership and device provisioning.
