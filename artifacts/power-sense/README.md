# PowerSense — Advanced Battery & Power Monitor

Cross-platform Apple application for real-time battery monitoring and power analytics.
Supports **iOS 17+** (iPhone 16) and **macOS 14+** (MacBook Air M4).

---

## Project Structure

```
PowerSense/
├── PowerSense.xcodeproj/          ← Xcode project file (open this in Xcode)
│   └── project.pbxproj
└── PowerSense/
    ├── PowerSenseApp.swift         ← @main entry point (cross-platform)
    ├── AppDelegate.swift           ← iOS UIApplicationDelegate + macOS NSApplicationDelegate
    ├── Models/
    │   └── BatterySnapshot.swift   ← Data models: BatteryDataPoint, PowerMetrics, ChargeState
    ├── ViewModels/
    │   ├── BatteryViewModel.swift  ← Battery state, rates, predictions (shared)
    │   └── PowerViewModel.swift    ← Power consumption tracking (shared)
    ├── Views/
    │   ├── Shared/
    │   │   ├── BatteryGaugeView.swift        ← Circular arc gauge + MetricCardView + AlertBannerView
    │   │   └── BatteryHistoryChartView.swift  ← SwiftUI Charts line charts + AlertThresholdSettingsView
    │   ├── iOS/
    │   │   └── iOSContentView.swift          ← TabView navigation + Dashboard + History + Settings
    │   └── macOS/
    │       └── macOSRootView.swift           ← NavigationSplitView + Dashboard + History + Power + Settings
    ├── Services/
    │   ├── Shared/
    │   │   ├── BatteryServiceProtocol.swift   ← Protocol definitions
    │   │   └── AlertService.swift             ← UNUserNotificationCenter wrapper
    │   ├── iOS/
    │   │   └── iOSBatteryService.swift        ← UIDevice battery + power estimation + BGAppRefreshTask
    │   └── macOS/
    │       └── macOSBatteryService.swift      ← IOKit real data + powermetrics + CPU load estimation
    ├── Persistence/
    │   ├── PersistenceController.swift        ← CoreData stack
    │   └── PowerSense.xcdatamodeld/           ← CoreData model (BatterySnapshot, AppSession)
    └── Resources/
        ├── Info.plist
        ├── PowerSense.entitlements
        └── Assets.xcassets/
```

---

## How to Open and Build

### Requirements

| Tool | Version |
|------|---------|
| Xcode | 16.0+ |
| Swift | 5.10+ |
| iOS Deployment Target | 17.0+ |
| macOS Deployment Target | 14.0+ |
| Apple Developer Account | Free (for simulator) or Paid (for real device) |

### Steps

1. **Download or clone** this repository.
2. **Open** `PowerSense.xcodeproj` in Xcode 16.
3. **Set your Team**: In Xcode → Project → Signing & Capabilities → Team → select your Apple ID.
4. **Select a target**:
   - For **iPhone 16**: Choose `PowerSense` scheme → select "iPhone 16" from the device/simulator dropdown in the Xcode toolbar.
   - For **macOS**: Choose `PowerSense` scheme → select "My Mac" from the device dropdown. The project targets macOS natively (`SUPPORTS_MACCATALYST = NO`), so select the native Mac destination — not "Mac (Designed for iPad)".
5. Press **⌘R** to build and run.

### Important Build Settings to Check

After opening, verify these settings in the target's Build Settings:

| Setting | Value |
|---------|-------|
| `SUPPORTED_PLATFORMS` | `iphoneos iphonesimulator macosx` |
| `IPHONEOS_DEPLOYMENT_TARGET` | `17.0` |
| `MACOSX_DEPLOYMENT_TARGET` | `14.0` |
| `SWIFT_VERSION` | `5.10` |
| `INFOPLIST_FILE` | `PowerSense/Resources/Info.plist` |

### Entitlements (Platform-Specific)

The project uses **two separate entitlements files** — one per platform. These are referenced via
SDK-conditional build settings (`CODE_SIGN_ENTITLEMENTS[sdk=iphoneos*]`, etc.) so each platform gets
exactly what it needs, with no cross-contamination:

| Platform | File | Key capabilities |
|----------|------|-----------------|
| iOS / Simulator | `PowerSense/Resources/PowerSense-iOS.entitlements` | Background task refresh, time-sensitive notifications |
| macOS (native) | `PowerSense/Resources/PowerSense-macOS.entitlements` | App Sandbox (Mac App Store), time-sensitive notifications |

> **macOS `powermetrics` note:** `powermetrics` is a privileged system tool that requires `sudo` and
> cannot run inside the App Sandbox. If you distribute outside the Mac App Store (Direct Distribution),
> remove `com.apple.security.app-sandbox` from `PowerSense-macOS.entitlements` to enable the real
> power-metrics path. Inside the sandbox, the app automatically falls back to a CPU-load estimate.

---

## Architecture

PowerSense uses **MVVM** with a clean platform separation:

```
UI Layer (SwiftUI Views)
    ↓ @EnvironmentObject
ViewModel Layer (BatteryViewModel, PowerViewModel) — shared, @MainActor
    ↓ Combine Publishers
Service Layer (Platform-specific via #if os(iOS) / #if os(macOS))
    ↓
Persistence (CoreData)  +  Notifications (UNUserNotificationCenter)
```

**Key design principles:**
- ViewModels are `@MainActor` and platform-agnostic — they consume `BatteryServiceProtocol` and `PowerServiceProtocol`.
- All platform-specific code is inside `#if os(iOS)` / `#if os(macOS)` guards.
- Services communicate via Combine `PassthroughSubject` publishers.
- CoreData persists snapshots in the background context, reads on the main context.

---

## Feature Table: Real vs Estimated Data

| Feature | iOS | macOS |
|---------|-----|-------|
| Battery percentage | **Real** — `UIDevice.batteryLevel` | **Real** — `IOPSCopyPowerSourcesInfo` |
| Charging state | **Real** — `UIDevice.batteryState` | **Real** — IOKit `IsCharging` |
| Voltage | **Not available** (iOS API restriction) | **Real** — IOKit `Voltage` (mV) |
| Amperage | **Not available** (iOS API restriction) | **Real** — IOKit `Amperage` (mA) |
| Battery temperature | **Not available** (iOS API restriction) | **Real** — IOKit `Temperature` |
| Watt / power draw | **Estimated** — drain rate × battery capacity | **Real** (if powermetrics available) / **Estimated** fallback |
| CPU power | **Estimated** — ~40% of total estimate | **Real** (powermetrics) / **Estimated** (CPU load × TDP) |
| GPU power | **Estimated** — ~15% of total estimate | **Real** (powermetrics) / **Estimated** |
| Per-app battery | **Not available** — iOS sandbox restriction | **Estimated** — system metrics approximation |
| Background monitoring | **Limited** — BGAppRefreshTask (~15 min) | **Unrestricted** — Timer-based |
| Charge speed (rate) | **Calculated** — % delta ÷ time | **Calculated** — % delta ÷ time |
| Time to full/empty | **Calculated** — rolling average rate | **Calculated** — rolling average rate |

---

## Limitations & Notes

### iOS Limitations

1. **No real watt data**: Apple does not expose battery wattage through any public iOS API.
   The app uses heuristic estimation based on:
   - Battery level delta over time
   - Typical iPhone 16 battery capacity (~3,561 mAh / 13.2 Wh)
   - Clamped to a realistic range (0.5W–20W)
   All power values on iOS are **labeled as "Estimated"** in the UI.

2. **No per-app battery breakdown**: iOS sandboxing prevents reading other apps' power usage.
   The app session tracking records only the PowerSense app's own session duration and estimated drain.

3. **Background monitoring is limited**: iOS BGAppRefreshTask fires approximately every 15–30 minutes
   at the OS's discretion. Continuous monitoring requires the app to be in the foreground.

4. **Simulator caveat**: `UIDevice.batteryLevel` returns `-1.0` on the iOS Simulator.
   To see real battery data, test on a physical iPhone.

5. **`UIDevice.batteryLevel` precision**: Returns values in 5% increments on iOS 17+.

### macOS Limitations

1. **powermetrics requires root**: Real CPU/GPU power data via `powermetrics` requires `sudo` or
   special entitlements. The app detects availability at runtime and falls back to CPU-load-based
   estimation if powermetrics isn't accessible.

   To enable real powermetrics data:
   ```bash
   # Option 1: Run from Terminal with sudo
   sudo ./PowerSense.app/Contents/MacOS/PowerSense

   # Option 2: Grant via entitlements (requires Apple Developer Program)
   # Add com.apple.security.cs.allow-unsigned-executable-memory entitlement
   ```

2. **IOKit availability**: IOKit battery readings require macOS with an internal battery.
   On a Mac without a battery (Mac Pro, Mac mini), all battery values will be zero.

3. **App Sandbox**: The app runs sandboxed by default, which may limit IOKit access in some
   configurations. For full IOKit access, disable app sandbox in entitlements during development.

4. **Temperature reading**: Battery temperature from IOKit is in units of 0.01°C.

### General Notes

- Battery history is retained for **7 days** (auto-pruned via CoreData batch delete).
- Alert notifications have a **5-minute cooldown** per category to prevent spam.
- The rolling rate calculation uses the last **10 samples** for smoothness.
- Charts display the last **50 data points** for performance.

---

## Running on Replit

PowerSense is a native Swift/SwiftUI project and **cannot be compiled or run directly in Replit**
(Replit runs Linux; Xcode and Apple SDKs require macOS).

**To use this project from Replit:**
1. Download the `artifacts/power-sense/` folder from Replit.
2. Open `PowerSense.xcodeproj` on a Mac with Xcode 16 installed.
3. Follow the "How to Open and Build" steps above.

The Replit workspace serves as a **code repository and editor** for the Swift project.
You can browse, edit, and manage files here, then download for compilation in Xcode.

---

## Bonus Features Implemented

- **Dark mode UI**: All views use `.preferredColorScheme(.dark)` and system materials (`ultraThinMaterial`)
- **Smart alerts**: Configurable low-battery threshold (default 20%) and fast-drain threshold (default 2%/min)
- **Local notifications**: `UNUserNotificationCenter` with 5-min cooldown dedup
- **CoreData persistence**: Snapshots survive app restarts; history loads on launch
- **Time predictions**: Rolling 10-sample average for time-to-full / time-to-empty
- **SwiftUI Charts**: Both battery history and power usage use native `Charts` framework line charts
- **Background monitoring**: BGAppRefreshTask (iOS) + unlimited Timer (macOS)

---

## Dependencies

No external Swift Package dependencies. Uses only Apple frameworks:

- `SwiftUI` — UI
- `Charts` — SwiftUI Charts (iOS 16+, macOS 13+)
- `CoreData` — Persistence
- `Combine` — Reactive data flow
- `UserNotifications` — Local alerts
- `IOKit` — macOS hardware data (macOS only)
- `BackgroundTasks` — iOS background fetch (iOS only)
