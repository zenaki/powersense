# ⚡ PowerSense

> **Bahasa Indonesia** | **English**

Aplikasi pemantau baterai & daya lintas platform Apple — tersedia sebagai proyek Xcode native (iOS + macOS) dan aplikasi mobile Expo (iOS + Android).

A cross-platform Apple battery & power monitoring app — available as a native Xcode project (iOS + macOS) and an Expo mobile app (iOS + Android).

---

## 📋 Daftar Isi / Table of Contents

- [Tentang Proyek / About the Project](#-tentang-proyek--about-the-project)
- [Deliverable](#-deliverable)
- [Fitur Utama / Key Features](#-fitur-utama--key-features)
- [Data Real vs Estimasi / Real vs Estimated Data](#-data-real-vs-estimasi--real-vs-estimated-data)
- [Arsitektur / Architecture](#-arsitektur--architecture)
- [Struktur Proyek / Project Structure](#-struktur-proyek--project-structure)
- [Cara Memulai / Getting Started](#-cara-memulai--getting-started)
  - [Xcode Project (iOS & macOS)](#xcode-project-ios--macos)
  - [Expo Mobile App (iOS & Android)](#expo-mobile-app-ios--android)
- [Deploy ke iPhone 16 — Step by Step](#-deploy-ke-iphone-16--step-by-step)
  - [A — Persiapan Akun & Xcode](#bagian-a--persiapan-akun--xcode--account--xcode-setup)
  - [B — Buka & Konfigurasi Proyek](#bagian-b--buka--konfigurasi-proyek--open--configure-project)
  - [C — Hubungkan iPhone 16](#bagian-c--hubungkan-iphone-16--connect-iphone-16)
  - [D — Build & Install ke iPhone 16](#bagian-d--build--install-ke-iphone-16--build--install-to-iphone-16)
  - [E — Distribusi TestFlight (Opsional)](#bagian-e--distribusi-testflight--testflight-distribution-opsional)
- [Deploy ke MacBook Air M4 — Step by Step](#-deploy-ke-macbook-air-m4--step-by-step)
  - [A — Persiapan](#bagian-a--persiapan--preparation)
  - [B — Buka & Konfigurasi](#bagian-b--buka--konfigurasi-proyek--open--configure)
  - [C — Build & Jalankan di Mac](#bagian-c--build--jalankan-di-mac--build--run-on-mac)
  - [D — Ringkasan Perbandingan Deploy](#bagian-d--ringkasan-perbandingan-deploy--deploy-comparison-summary)
- [Konfigurasi / Configuration](#-konfigurasi--configuration)
- [Keterbatasan / Limitations](#-keterbatasan--limitations)
- [Teknologi / Tech Stack](#-teknologi--tech-stack)
- [Lisensi / License](#-lisensi--license)

---

## 🔍 Tentang Proyek / About the Project

### Bahasa Indonesia

**PowerSense** adalah aplikasi pemantau baterai dan konsumsi daya yang dirancang untuk platform Apple. Proyek ini hadir dalam dua bentuk:

1. **Proyek Xcode Native** — dibangun dengan Swift + SwiftUI, menargetkan iOS 17+ (iPhone 16) dan macOS 14+ (MacBook Air M4). Menggunakan arsitektur MVVM dengan CoreData untuk persistensi data.
2. **Aplikasi Mobile Expo** — dibangun dengan React Native + Expo, dapat dijalankan di iOS dan Android menggunakan Expo Go tanpa perlu build native.

Tujuan utama aplikasi ini adalah memberikan visibilitas mendalam tentang kondisi baterai perangkat, termasuk persentase pengisian, status pengisian, estimasi konsumsi daya (dalam watt), dan riwayat penggunaan baterai dari waktu ke waktu.

### English

**PowerSense** is a battery and power consumption monitoring app designed for Apple platforms. The project comes in two forms:

1. **Native Xcode Project** — built with Swift + SwiftUI, targeting iOS 17+ (iPhone 16) and macOS 14+ (MacBook Air M4). Uses MVVM architecture with CoreData for data persistence.
2. **Expo Mobile App** — built with React Native + Expo, runnable on iOS and Android using Expo Go without needing a native build.

The primary goal of this app is to provide deep visibility into device battery health, including charge percentage, charging status, estimated power consumption (in watts), and battery usage history over time.

---

## 📦 Deliverable

| Deliverable | Lokasi / Location | Target Platform |
|---|---|---|
| Xcode Project (Swift/SwiftUI) | `artifacts/power-sense/` | iOS 17+ & macOS 14+ |
| Expo Mobile App (React Native) | `artifacts/power-sense-mobile/` | iOS & Android |

---

## ✨ Fitur Utama / Key Features

### Bahasa Indonesia

**Kedua Platform:**
- Pemantauan level baterai secara real-time
- Deteksi status pengisian daya (Charging, Discharging, Full, Unknown)
- Estimasi konsumsi daya dalam watt menggunakan metode *drain-rate inference*
- Riwayat baterai dengan grafik visual
- Notifikasi peringatan baterai rendah dan konsumsi daya tinggi
- Dukungan mode gelap (Dark Mode)

**Xcode Native (iOS):**
- Pemantauan baterai via `UIDevice.currentDevice`
- Estimasi daya berbasis delta level baterai × kapasitas 13,2 Wh (iPhone 16)
- Background refresh via `BGAppRefreshTask`
- Navigasi tab: Dashboard, Riwayat, Pengaturan

**Xcode Native (macOS):**
- Data baterai **nyata** via IOKit (tegangan, arus, suhu)
- Pemantauan daya via `powermetrics` (memerlukan distribusi di luar App Store)
- Estimasi daya per-proses menggunakan `ps` CPU% × total watt sistem
- Background service dengan Timer 60 detik
- NavigationSplitView: Dashboard, Riwayat, Power Detail, Pengaturan

**Expo Mobile App:**
- Data baterai real via `expo-battery` API
- Sampel baterai setiap 30 detik, disimpan ke AsyncStorage
- Grafik riwayat berbasis bar chart dengan kode warna (hijau/kuning/merah)
- Pengaturan ambang batas baterai rendah dan konsumsi daya tinggi

### English

**Both Platforms:**
- Real-time battery level monitoring
- Charging state detection (Charging, Discharging, Full, Unknown)
- Power consumption estimation in watts using *drain-rate inference*
- Battery history with visual charts
- Alerts for low battery and high power drain
- Dark Mode support

**Xcode Native (iOS):**
- Battery monitoring via `UIDevice.currentDevice`
- Power estimation based on battery level delta × 13.2 Wh capacity (iPhone 16)
- Background refresh via `BGAppRefreshTask`
- Tab navigation: Dashboard, History, Settings

**Xcode Native (macOS):**
- **Real** battery data via IOKit (voltage, amperage, temperature)
- Power monitoring via `powermetrics` (requires non-App Store distribution)
- Per-process power estimation using `ps` CPU% × total system watts
- Background service with 60-second Timer
- NavigationSplitView: Dashboard, History, Power Detail, Settings

**Expo Mobile App:**
- Real battery data via `expo-battery` API
- Battery sampled every 30 seconds, stored in AsyncStorage
- History bar chart with color coding (green/amber/red)
- Configurable low-battery and high-drain thresholds

---

## 📊 Data Real vs Estimasi / Real vs Estimated Data

### Bahasa Indonesia

iOS **tidak mengizinkan** akses ke data daya nyata (watt) melalui API publik. Semua nilai watt di iOS adalah **estimasi**.

### English

iOS **does not allow** access to real power data (watts) via public APIs. All watt values on iOS are **estimates**.

| Metrik / Metric | iOS | macOS |
|---|---|---|
| Persentase baterai / Battery percentage | **Real** — `UIDevice.batteryLevel` / `expo-battery` | **Real** — IOKit `IOPSCopyPowerSourcesInfo` |
| Status pengisian / Charging state | **Real** — `UIDevice.batteryState` | **Real** — IOKit `IsCharging` |
| Tegangan / Voltage | **Tidak tersedia** / Not available | **Real** — IOKit `Voltage` (mV) |
| Arus / Amperage | **Tidak tersedia** / Not available | **Real** — IOKit `Amperage` (mA) |
| Suhu baterai / Battery temperature | **Tidak tersedia** / Not available | **Real** — IOKit `Temperature` |
| Konsumsi daya / Power draw (W) | **Estimasi** — drain rate × 13,2 Wh | **Real** (powermetrics) / **Estimasi** fallback |
| Daya CPU / CPU power | **Estimasi** — ±40% dari total | **Real** (powermetrics) / **Estimasi** (CPU load × TDP) |
| Daya GPU / GPU power | **Estimasi** — ±15% dari total | **Real** (powermetrics) / **Estimasi** |
| Daya per-aplikasi / Per-app power | **Tidak tersedia** / Not available | **Estimasi** — ps CPU% × watt sistem |
| Mode hemat daya / Low power mode | **Real** — `ProcessInfo.isLowPowerModeEnabled` / `expo-battery` | **Real** — IOKit |

---

## 🏗 Arsitektur / Architecture

### Xcode Project — MVVM

```
Lapisan UI / UI Layer (SwiftUI Views)
    ↓  @EnvironmentObject
Lapisan ViewModel / ViewModel Layer (BatteryViewModel, PowerViewModel)
    ↓  Combine Publishers (PassthroughSubject)
Lapisan Layanan / Service Layer (#if os(iOS) / #if os(macOS))
    ↓
Persistensi / Persistence (CoreData) + Notifikasi / Notifications (UNUserNotificationCenter)
```

**Prinsip desain / Design principles:**
- ViewModel bersifat `@MainActor` dan platform-agnostic
- Semua kode platform-spesifik berada di dalam `#if os(iOS)` / `#if os(macOS)`
- Layanan berkomunikasi via Combine `PassthroughSubject` publisher
- CoreData menyimpan snapshot di background context, membaca di main context

### Expo Mobile App — React Context + Hooks

```
Lapisan UI / UI Layer (React Native + Expo Router)
    ↓  useContext / custom hooks
Context Layer (BatteryContext — state global)
    ↓  expo-battery API
Platform APIs (expo-battery, AsyncStorage)
```

---

## 📁 Struktur Proyek / Project Structure

```
powersense/
├── artifacts/
│   ├── power-sense/                    # Xcode Project
│   │   ├── PowerSense.xcodeproj/
│   │   │   └── project.pbxproj
│   │   └── PowerSense/
│   │       ├── PowerSenseApp.swift         # Entry point
│   │       ├── AppDelegate.swift
│   │       ├── Models/
│   │       │   └── BatterySnapshot.swift   # CoreData + in-memory models
│   │       ├── ViewModels/
│   │       │   ├── BatteryViewModel.swift  # @MainActor, platform-agnostic
│   │       │   └── PowerViewModel.swift
│   │       ├── Views/
│   │       │   ├── Shared/
│   │       │   │   ├── BatteryGaugeView.swift
│   │       │   │   ├── BatteryHistoryChartView.swift
│   │       │   │   └── MetricCardView.swift
│   │       │   ├── iOS/
│   │       │   │   └── iOSContentView.swift
│   │       │   └── macOS/
│   │       │       └── macOSRootView.swift
│   │       ├── Services/
│   │       │   ├── Shared/
│   │       │   │   ├── BatteryServiceProtocol.swift
│   │       │   │   └── AlertService.swift
│   │       │   ├── iOS/
│   │       │   │   └── iOSBatteryService.swift  # NSObject + drain-rate inference
│   │       │   └── macOS/
│   │       │       ├── macOSBatteryService.swift
│   │       │       ├── macOSPowerMetricsService.swift
│   │       │       ├── macOSProcessPowerService.swift
│   │       │       └── macOSBackgroundService.swift
│   │       ├── Persistence/
│   │       │   ├── PersistenceController.swift
│   │       │   └── PowerSense.xcdatamodeld
│   │       └── Resources/
│   │           ├── Info.plist
│   │           ├── Assets.xcassets
│   │           ├── PowerSense-iOS.entitlements
│   │           └── PowerSense-macOS.entitlements
│   │
│   └── power-sense-mobile/             # Expo Mobile App
│       ├── app/
│       │   ├── _layout.tsx             # Root layout + providers
│       │   └── (tabs)/
│       │       ├── _layout.tsx         # Tab bar (NativeTabs / Classic)
│       │       ├── index.tsx           # Dashboard screen
│       │       ├── history.tsx         # History screen
│       │       └── settings.tsx        # Settings screen
│       ├── components/
│       │   ├── BatteryGauge.tsx        # Animated circular gauge
│       │   ├── MetricCard.tsx          # Stat card
│       │   ├── HistoryChart.tsx        # Bar chart
│       │   └── ErrorBoundary.tsx
│       ├── context/
│       │   └── BatteryContext.tsx      # Global battery state + AsyncStorage
│       ├── constants/
│       │   └── colors.ts              # Design tokens (light + dark)
│       ├── hooks/
│       │   └── useColors.ts
│       └── app.json
└── README.md                           # File ini / This file
```

---

## 🚀 Cara Memulai / Getting Started

### Xcode Project (iOS & macOS)

#### Prasyarat / Prerequisites

| Kebutuhan / Requirement | Versi Minimum / Minimum Version |
|---|---|
| Xcode | 16.0+ |
| iOS Deployment Target | 17.0+ |
| macOS Deployment Target | 14.0+ (Sonoma) |
| Swift | 5.10+ |
| Apple Developer Account | Diperlukan untuk perangkat fisik / Required for physical device |

#### Langkah-langkah / Steps

**Bahasa Indonesia:**

1. **Unduh atau clone** repositori ini.
2. **Buka** file `artifacts/power-sense/PowerSense.xcodeproj` di Xcode 16.
3. **Atur tim pengembang**: Buka tab *Signing & Capabilities* → pilih Apple ID Anda di kolom *Team*.
4. **Pilih target:**
   - **iPhone 16**: Pilih skema `PowerSense` → pilih "iPhone 16" dari dropdown perangkat di toolbar Xcode.
   - **macOS**: Pilih skema `PowerSense` → pilih "My Mac" dari dropdown. Proyek ini menggunakan target macOS native (`SUPPORTS_MACCATALYST = NO`) — **bukan** "Mac (Designed for iPad)".
5. Tekan **⌘R** untuk build dan jalankan.

**English:**

1. **Download or clone** this repository.
2. **Open** `artifacts/power-sense/PowerSense.xcodeproj` in Xcode 16.
3. **Set your Team**: Go to *Signing & Capabilities* tab → select your Apple ID under *Team*.
4. **Select a target:**
   - **iPhone 16**: Choose the `PowerSense` scheme → select "iPhone 16" from the device dropdown in the Xcode toolbar.
   - **macOS**: Choose the `PowerSense` scheme → select "My Mac". The project uses a native macOS target (`SUPPORTS_MACCATALYST = NO`) — **not** "Mac (Designed for iPad)".
5. Press **⌘R** to build and run.

#### Pengaturan Build Penting / Important Build Settings

| Setting | Nilai / Value |
|---|---|
| `SUPPORTED_PLATFORMS` | `iphoneos iphonesimulator macosx` |
| `IPHONEOS_DEPLOYMENT_TARGET` | `17.0` |
| `MACOSX_DEPLOYMENT_TARGET` | `14.0` |
| `SWIFT_VERSION` | `5.10` |
| `SUPPORTS_MACCATALYST` | `NO` |
| `CODE_SIGN_ENTITLEMENTS[sdk=iphoneos*]` | `PowerSense/Resources/PowerSense-iOS.entitlements` |
| `CODE_SIGN_ENTITLEMENTS[sdk=macosx*]` | `PowerSense/Resources/PowerSense-macOS.entitlements` |

#### Catatan powermetrics (macOS) / powermetrics Note (macOS)

**Bahasa Indonesia:**
`powermetrics` adalah alat sistem yang memerlukan hak istimewa `sudo` dan **tidak dapat berjalan** di dalam App Sandbox. Jika mendistribusikan di luar Mac App Store (Direct Distribution), hapus kunci `com.apple.security.app-sandbox` dari `PowerSense-macOS.entitlements` untuk mengaktifkan jalur data daya nyata. Di dalam sandbox, aplikasi otomatis beralih ke estimasi berbasis CPU load.

**English:**
`powermetrics` is a privileged system tool requiring `sudo` that **cannot run** inside the App Sandbox. If distributing outside the Mac App Store (Direct Distribution), remove `com.apple.security.app-sandbox` from `PowerSense-macOS.entitlements` to enable the real power-metrics path. Inside the sandbox, the app automatically falls back to CPU-load estimation.

---

### Expo Mobile App (iOS & Android)

#### Prasyarat / Prerequisites

| Kebutuhan / Requirement | Keterangan / Notes |
|---|---|
| Node.js | 18+ |
| pnpm | 8+ |
| Expo Go | Tersedia di App Store & Google Play |
| iOS / Android device | Diperlukan untuk data baterai nyata |

#### Langkah-langkah / Steps

**Bahasa Indonesia:**

1. **Install dependensi** dari root monorepo:
   ```bash
   pnpm install
   ```
2. **Jalankan dev server** Expo:
   ```bash
   pnpm --filter @workspace/power-sense-mobile run dev
   ```
3. **Pindai QR code** yang muncul di terminal menggunakan:
   - **iOS**: Aplikasi Camera bawaan → ketuk banner "Open in Expo Go"
   - **Android**: Aplikasi Expo Go → ketuk "Scan QR Code"
4. Aplikasi akan terbuka di Expo Go dengan **data baterai nyata** dari perangkat Anda.

**English:**

1. **Install dependencies** from the monorepo root:
   ```bash
   pnpm install
   ```
2. **Start the Expo dev server**:
   ```bash
   pnpm --filter @workspace/power-sense-mobile run dev
   ```
3. **Scan the QR code** that appears in the terminal using:
   - **iOS**: Built-in Camera app → tap the "Open in Expo Go" banner
   - **Android**: Expo Go app → tap "Scan QR Code"
4. The app will open in Expo Go with **real battery data** from your device.

> **Catatan / Note:** Pratinjau web (`/power-sense-mobile/`) menampilkan layar "Open on Device" — ini **perilaku yang benar**. API baterai (`expo-battery`) tidak tersedia di browser. / The web preview (`/power-sense-mobile/`) shows an "Open on Device" screen — this is **expected behavior**. The battery API (`expo-battery`) is not available in a browser.

---

## 📲 Deploy ke iPhone 16 — Step by Step

> **Bahasa Indonesia** | **English**

---

### BAGIAN A — Persiapan Akun & Xcode / Account & Xcode Setup

#### Langkah 1 — Daftar Apple Developer Program
**Bahasa Indonesia:**
1. Buka [developer.apple.com/programs](https://developer.apple.com/programs) di browser.
2. Klik **Enroll** → masuk dengan Apple ID Anda.
3. Pilih tipe akun: **Individual** (USD 99/tahun) atau **Organization**.
4. Isi formulir, setujui perjanjian lisensi, bayar biaya tahunan.
5. Tunggu email konfirmasi dari Apple (biasanya 1–2 hari kerja).

> **Catatan:** Untuk sekadar testing di iPhone Anda sendiri (**tidak** perlu distribusi ke App Store), Apple ID gratis sudah cukup — aplikasi bisa diinstall langsung dari Xcode dengan masa aktif 7 hari sebelum perlu di-refresh.

**English:**
1. Open [developer.apple.com/programs](https://developer.apple.com/programs) in a browser.
2. Click **Enroll** → sign in with your Apple ID.
3. Choose account type: **Individual** (USD 99/year) or **Organization**.
4. Complete the form, accept the license agreement, and pay the annual fee.
5. Wait for the confirmation email from Apple (typically 1–2 business days).

> **Note:** For testing on your own iPhone only (**no** App Store distribution needed), a free Apple ID is sufficient — apps can be sideloaded directly from Xcode with a 7-day validity before needing a refresh.

---

#### Langkah 2 — Install Xcode 16
**Bahasa Indonesia:**
1. Buka **Mac App Store** di MacBook Air M4 Anda.
2. Cari **Xcode** → klik **Get** / **Update**.
3. Setelah selesai download (±10 GB), buka Xcode dari Launchpad.
4. Saat pertama kali membuka, Xcode akan meminta install **Command Line Tools** — klik **Install**.
5. Tunggu instalasi selesai (±5 menit).
6. Verifikasi versi: Buka **Xcode → About Xcode** — pastikan versi **16.0** atau lebih baru.

**English:**
1. Open the **Mac App Store** on your MacBook Air M4.
2. Search for **Xcode** → click **Get** / **Update**.
3. After download completes (±10 GB), open Xcode from Launchpad.
4. On first launch, Xcode will prompt to install **Command Line Tools** — click **Install**.
5. Wait for installation to finish (±5 minutes).
6. Verify the version: Open **Xcode → About Xcode** — confirm version **16.0** or newer.

---

#### Langkah 3 — Tambahkan Apple ID ke Xcode
**Bahasa Indonesia:**
1. Di Xcode: **Xcode menu → Settings** (⌘,).
2. Klik tab **Accounts**.
3. Klik tombol **+** (pojok kiri bawah) → pilih **Apple ID** → klik **Continue**.
4. Masukkan Apple ID dan password Anda → klik **Sign In**.
5. Pastikan akun muncul di daftar dengan status **Apple Developer Program** (berbayar) atau **Personal Team** (gratis).

**English:**
1. In Xcode: **Xcode menu → Settings** (⌘,).
2. Click the **Accounts** tab.
3. Click the **+** button (bottom-left) → choose **Apple ID** → click **Continue**.
4. Enter your Apple ID and password → click **Sign In**.
5. Confirm the account appears in the list with status **Apple Developer Program** (paid) or **Personal Team** (free).

---

### BAGIAN B — Buka & Konfigurasi Proyek / Open & Configure Project

#### Langkah 4 — Buka Proyek di Xcode
**Bahasa Indonesia:**
1. Clone atau copy folder proyek ke MacBook Air M4.
2. Di Finder, navigasi ke folder `artifacts/power-sense/`.
3. **Double-click** file `PowerSense.xcodeproj` — Xcode akan membuka proyek.
4. Tunggu Xcode selesai melakukan indeksasi (progress bar di bagian atas — bisa 1–3 menit).

**English:**
1. Clone or copy the project folder to your MacBook Air M4.
2. In Finder, navigate to the `artifacts/power-sense/` folder.
3. **Double-click** `PowerSense.xcodeproj` — Xcode opens the project.
4. Wait for Xcode to finish indexing (progress bar at the top — may take 1–3 minutes).

---

#### Langkah 5 — Konfigurasi Signing & Capabilities
**Bahasa Indonesia:**
1. Di sidebar kiri Xcode, klik file **PowerSense** (baris paling atas, ikon biru).
2. Di panel tengah, pilih **target PowerSense** dari daftar target.
3. Klik tab **Signing & Capabilities**.
4. Pastikan **Automatically manage signing** ✅ dicentang.
5. Di dropdown **Team**, pilih akun Apple ID yang baru ditambahkan.
6. Xcode akan otomatis membuat **Provisioning Profile** dan **Certificate** — tunggu hingga tanda seru merah (❗) hilang.
7. Ubah **Bundle Identifier** jika diminta: format `com.NAMAKAMU.powersense` (harus unik).

**English:**
1. In the left sidebar of Xcode, click the **PowerSense** file (top row, blue icon).
2. In the center panel, select the **PowerSense** target from the target list.
3. Click the **Signing & Capabilities** tab.
4. Ensure **Automatically manage signing** ✅ is checked.
5. In the **Team** dropdown, select the Apple ID account you just added.
6. Xcode will automatically create a **Provisioning Profile** and **Certificate** — wait until the red exclamation (❗) disappears.
7. Change the **Bundle Identifier** if prompted: use format `com.YOURNAME.powersense` (must be unique).

---

### BAGIAN C — Hubungkan iPhone 16 / Connect iPhone 16

#### Langkah 6 — Aktifkan Developer Mode di iPhone 16
**Bahasa Indonesia:**
1. Hubungkan iPhone 16 ke MacBook Air M4 menggunakan kabel **USB-C to USB-C** (atau USB-C to Lightning jika diperlukan).
2. Di iPhone, buka **Pengaturan → Privasi & Keamanan → Mode Pengembang**.
3. Aktifkan toggle **Developer Mode** → ketuk **Restart** saat diminta.
4. Setelah restart, buka kembali pengaturan dan konfirmasi aktifkan Developer Mode.
5. Kembali ke Mac — sebuah dialog akan muncul di Xcode: **"Trust this device?"** — klik **Trust**.
6. Di iPhone, muncul dialog **"Trust This Computer?"** → ketuk **Trust** → masukkan passcode iPhone.

**English:**
1. Connect your iPhone 16 to the MacBook Air M4 using a **USB-C to USB-C** cable.
2. On iPhone, open **Settings → Privacy & Security → Developer Mode**.
3. Toggle **Developer Mode** on → tap **Restart** when prompted.
4. After restart, open settings again and confirm enabling Developer Mode.
5. Back on Mac — a dialog appears in Xcode: **"Trust this device?"** — click **Trust**.
6. On iPhone, a dialog appears: **"Trust This Computer?"** → tap **Trust** → enter iPhone passcode.

---

#### Langkah 7 — Pilih iPhone 16 sebagai Target Perangkat
**Bahasa Indonesia:**
1. Di toolbar Xcode (bagian atas tengah), klik dropdown **skema dan perangkat**.
2. Di bagian kiri dropdown, pastikan skema **PowerSense** terpilih.
3. Di bagian kanan, pilih **iPhone 16** dari daftar (iPhone Anda harus muncul di bawah section "Devices").
4. Jika iPhone belum muncul, tunggu beberapa detik atau cabut-pasang kembali kabel USB-C.

**English:**
1. In the Xcode toolbar (top center), click the **scheme and device** dropdown.
2. On the left side of the dropdown, ensure the **PowerSense** scheme is selected.
3. On the right side, select **iPhone 16** from the list (your iPhone should appear under the "Devices" section).
4. If iPhone doesn't appear, wait a few seconds or unplug and re-plug the USB-C cable.

---

### BAGIAN D — Build & Install ke iPhone 16 / Build & Install to iPhone 16

#### Langkah 8 — Build dan Run
**Bahasa Indonesia:**
1. Pastikan iPhone 16 sudah terpilih sebagai target di toolbar Xcode.
2. Tekan **⌘R** atau klik tombol **▶ Run** di toolbar Xcode.
3. Xcode akan melakukan proses:
   - **Compiling** — mengkompilasi seluruh source code Swift (pertama kali ±2–4 menit)
   - **Linking** — menghubungkan semua library
   - **Packaging** — membungkus ke dalam file `.ipa`
   - **Installing** — menginstall ke iPhone via USB
   - **Launching** — membuka aplikasi di iPhone
4. Aplikasi PowerSense akan otomatis terbuka di iPhone 16 Anda.

**English:**
1. Confirm iPhone 16 is selected as the target in the Xcode toolbar.
2. Press **⌘R** or click the **▶ Run** button in the Xcode toolbar.
3. Xcode will proceed through:
   - **Compiling** — compiles all Swift source code (first time ±2–4 minutes)
   - **Linking** — links all libraries
   - **Packaging** — bundles into a `.ipa` file
   - **Installing** — installs to iPhone via USB
   - **Launching** — opens the app on iPhone
4. PowerSense will automatically launch on your iPhone 16.

---

#### Langkah 9 — Izinkan Developer App di iPhone (Jika Akun Gratis)
**Bahasa Indonesia:**

Jika menggunakan Apple ID gratis (bukan Apple Developer Program berbayar), muncul pesan **"Untrusted Developer"** di iPhone:

1. Di iPhone: **Pengaturan → Umum → VPN & Manajemen Perangkat**.
2. Di bawah "Developer App", ketuk nama Apple ID Anda.
3. Ketuk **"Trust [Apple ID Anda]"** → konfirmasi dengan ketuk **Trust**.
4. Kembali ke aplikasi PowerSense — sekarang bisa dibuka.

> **Catatan:** Aplikasi yang dipasang dengan akun gratis berlaku **7 hari**. Setelah itu, ulangi proses build dari Xcode untuk memperbarui.

**English:**

If using a free Apple ID (not a paid Apple Developer Program), an **"Untrusted Developer"** message may appear on iPhone:

1. On iPhone: **Settings → General → VPN & Device Management**.
2. Under "Developer App", tap your Apple ID name.
3. Tap **"Trust [Your Apple ID]"** → confirm by tapping **Trust**.
4. Return to PowerSense — it can now be opened.

> **Note:** Apps installed with a free account are valid for **7 days**. After that, rebuild from Xcode to refresh.

---

#### Langkah 10 — Izinkan Notifikasi (Opsional)
**Bahasa Indonesia:**
1. Saat PowerSense pertama kali dibuka, muncul dialog **"PowerSense Would Like to Send You Notifications"**.
2. Ketuk **Allow** untuk mengaktifkan peringatan baterai rendah dan konsumsi daya tinggi.
3. Notifikasi dapat dikelola kapan saja di **Pengaturan iPhone → Notifikasi → PowerSense**.

**English:**
1. When PowerSense opens for the first time, a dialog appears: **"PowerSense Would Like to Send You Notifications"**.
2. Tap **Allow** to enable low battery and high-drain alerts.
3. Notifications can be managed at any time in **iPhone Settings → Notifications → PowerSense**.

---

### BAGIAN E — Distribusi TestFlight / TestFlight Distribution (Opsional)

#### Langkah 11 — Archive untuk Distribusi
**Bahasa Indonesia:**

Untuk mendistribusikan ke tester melalui TestFlight (memerlukan Apple Developer Program berbayar):

1. Di Xcode, pastikan iPhone **nyata** terpilih sebagai target (bukan Simulator).
2. Di menu bar: **Product → Archive**.
3. Tunggu proses archive selesai (±3–5 menit).
4. Jendela **Organizer** akan terbuka otomatis, menampilkan archive baru.
5. Klik **Distribute App** → pilih **TestFlight & App Store** → klik **Next**.
6. Pilih opsi distribusi: **App Store Connect** → klik **Next** → **Next** → **Upload**.
7. Tunggu upload selesai (±2–5 menit tergantung kecepatan internet).

**English:**

To distribute to testers via TestFlight (requires paid Apple Developer Program):

1. In Xcode, ensure a **real** iPhone is selected as the target (not Simulator).
2. In the menu bar: **Product → Archive**.
3. Wait for the archive process to complete (±3–5 minutes).
4. The **Organizer** window opens automatically, showing the new archive.
5. Click **Distribute App** → select **TestFlight & App Store** → click **Next**.
6. Choose distribution option: **App Store Connect** → click **Next** → **Next** → **Upload**.
7. Wait for upload to complete (±2–5 minutes depending on internet speed).

---

#### Langkah 12 — Aktifkan di App Store Connect
**Bahasa Indonesia:**
1. Buka [appstoreconnect.apple.com](https://appstoreconnect.apple.com) → **My Apps**.
2. Klik aplikasi **PowerSense** → tab **TestFlight**.
3. Di bagian **iOS Builds**, tunggu build yang baru diupload muncul (±10–15 menit untuk pemrosesan Apple).
4. Klik **Manage** di samping build → isi kuesioner kepatuhan ekspor → simpan.
5. Di bagian **Internal Testing**, klik **+** → tambahkan tester via email Apple ID mereka.
6. Tester akan menerima email undangan; mereka harus install **aplikasi TestFlight** dari App Store lalu menerima undangan.

**English:**
1. Open [appstoreconnect.apple.com](https://appstoreconnect.apple.com) → **My Apps**.
2. Click the **PowerSense** app → **TestFlight** tab.
3. Under **iOS Builds**, wait for the newly uploaded build to appear (±10–15 minutes for Apple processing).
4. Click **Manage** next to the build → complete the export compliance questionnaire → save.
5. Under **Internal Testing**, click **+** → add testers via their Apple ID emails.
6. Testers receive an invitation email; they must install the **TestFlight app** from the App Store and accept the invitation.

---

## 💻 Deploy ke MacBook Air M4 — Step by Step

> **Bahasa Indonesia** | **English**

---

### BAGIAN A — Persiapan / Preparation

#### Langkah 1 — Verifikasi Spesifikasi MacBook Air M4
**Bahasa Indonesia:**

Pastikan MacBook Air M4 Anda memenuhi syarat:

| Komponen | Spesifikasi Target |
|---|---|
| Chip | Apple M4 |
| macOS | Sonoma 14.0+ (rekomendasi: **Sequoia 15+**) |
| RAM | 8 GB+ |
| Storage kosong | Minimal 15 GB (untuk Xcode + build artifacts) |
| Xcode | 16.0+ |

**Cek versi macOS:**
1. Klik menu **Apple** (pojok kiri atas) → **About This Mac**.
2. Pastikan versi **14.0 (Sonoma)** atau lebih baru.
3. Jika belum, buka **System Settings → General → Software Update** → update ke versi terbaru.

**English:**

Verify your MacBook Air M4 meets the requirements:

| Component | Target Spec |
|---|---|
| Chip | Apple M4 |
| macOS | Sonoma 14.0+ (recommended: **Sequoia 15+**) |
| RAM | 8 GB+ |
| Free storage | At least 15 GB (for Xcode + build artifacts) |
| Xcode | 16.0+ |

**Check macOS version:**
1. Click the **Apple** menu (top-left) → **About This Mac**.
2. Confirm version **14.0 (Sonoma)** or newer.
3. If not, open **System Settings → General → Software Update** → update to the latest version.

---

#### Langkah 2 — Install Xcode 16 & Command Line Tools
**Bahasa Indonesia:**
1. Buka **Mac App Store** → cari **Xcode** → klik **Get**.
2. Download selesai ±10 GB — bisa 15–30 menit tergantung internet.
3. Setelah install, buka Xcode dari `/Applications/Xcode.app`.
4. Xcode akan meminta install **Additional Components** → klik **Install** → masukkan password Mac.
5. Setelah selesai, verifikasi via Terminal:
   ```bash
   xcode-select --print-path
   # Output: /Applications/Xcode.app/Contents/Developer
   
   swift --version
   # Output: swift-driver version: ... Apple Swift version 5.10 ...
   ```

**English:**
1. Open the **Mac App Store** → search for **Xcode** → click **Get**.
2. Download is ±10 GB — may take 15–30 minutes depending on internet speed.
3. After install, open Xcode from `/Applications/Xcode.app`.
4. Xcode will request **Additional Components** installation → click **Install** → enter Mac password.
5. After completion, verify via Terminal:
   ```bash
   xcode-select --print-path
   # Output: /Applications/Xcode.app/Contents/Developer
   
   swift --version
   # Output: swift-driver version: ... Apple Swift version 5.10 ...
   ```

---

### BAGIAN B — Buka & Konfigurasi Proyek / Open & Configure

#### Langkah 3 — Buka Proyek
**Bahasa Indonesia:**
1. Salin folder proyek ke MacBook Air M4 (via AirDrop, USB, Git, atau iCloud Drive).
2. Buka Terminal → navigasi ke folder proyek:
   ```bash
   cd /path/ke/proyek/artifacts/power-sense
   open PowerSense.xcodeproj
   ```
   Atau langsung double-click `PowerSense.xcodeproj` di Finder.
3. Tunggu Xcode selesai indeksasi (±1–3 menit).

**English:**
1. Copy the project folder to MacBook Air M4 (via AirDrop, USB, Git, or iCloud Drive).
2. Open Terminal → navigate to the project folder:
   ```bash
   cd /path/to/project/artifacts/power-sense
   open PowerSense.xcodeproj
   ```
   Or simply double-click `PowerSense.xcodeproj` in Finder.
3. Wait for Xcode to finish indexing (±1–3 minutes).

---

#### Langkah 4 — Tambahkan Apple ID & Atur Signing
**Bahasa Indonesia:**
1. **Xcode → Settings** (⌘,) → tab **Accounts** → klik **+** → **Apple ID** → masukkan kredensial.
2. Di sidebar kiri, klik file **PowerSense** (root project).
3. Di panel tengah, pilih target **PowerSense**.
4. Tab **Signing & Capabilities**:
   - Centang **Automatically manage signing** ✅
   - **Team**: Pilih Apple ID / Developer Program Anda
   - **Bundle Identifier**: Ubah menjadi `com.NAMAKAMU.powersense`
5. Jika muncul error **"No signing certificate"**: klik **Manage Certificates** → klik **+** → pilih **Apple Development** → klik **Done**.

**English:**
1. **Xcode → Settings** (⌘,) → **Accounts** tab → click **+** → **Apple ID** → enter credentials.
2. In the left sidebar, click the **PowerSense** file (root project).
3. In the center panel, select the **PowerSense** target.
4. **Signing & Capabilities** tab:
   - Check **Automatically manage signing** ✅
   - **Team**: Select your Apple ID / Developer Program
   - **Bundle Identifier**: Change to `com.YOURNAME.powersense`
5. If **"No signing certificate"** error appears: click **Manage Certificates** → click **+** → select **Apple Development** → click **Done**.

---

#### Langkah 5 — Konfigurasi Target macOS
**Bahasa Indonesia:**
1. Di panel target, klik tab **General**.
2. Di bagian **Deployment Info**, pastikan:
   - **macOS Deployment Target**: `14.0`
   - Tidak ada tanda ceklis **Mac Catalyst** (ini adalah target macOS native, bukan Catalyst)
3. Klik tab **Build Settings** → cari `SUPPORTS_MACCATALYST` → pastikan nilainya **No**.
4. Cari `CODE_SIGN_ENTITLEMENTS` → pastikan ada dua baris:
   - `[sdk=iphoneos*]` → `PowerSense/Resources/PowerSense-iOS.entitlements`
   - `[sdk=macosx*]` → `PowerSense/Resources/PowerSense-macOS.entitlements`

**English:**
1. In the target panel, click the **General** tab.
2. Under **Deployment Info**, confirm:
   - **macOS Deployment Target**: `14.0`
   - No **Mac Catalyst** checkbox is checked (this is a native macOS target, not Catalyst)
3. Click the **Build Settings** tab → search `SUPPORTS_MACCATALYST` → confirm it is **No**.
4. Search `CODE_SIGN_ENTITLEMENTS` → verify two rows exist:
   - `[sdk=iphoneos*]` → `PowerSense/Resources/PowerSense-iOS.entitlements`
   - `[sdk=macosx*]` → `PowerSense/Resources/PowerSense-macOS.entitlements`

---

### BAGIAN C — Build & Jalankan di Mac / Build & Run on Mac

#### Langkah 6 — Pilih "My Mac" sebagai Target
**Bahasa Indonesia:**
1. Di toolbar Xcode (atas tengah), klik dropdown skema/perangkat.
2. Di bagian **Device**, pilih **My Mac** (bukan "My Mac (Rosetta)" — M4 sudah ARM native).
3. Pastikan skema yang dipilih adalah **PowerSense**.

**English:**
1. In the Xcode toolbar (top center), click the scheme/device dropdown.
2. Under **Device**, select **My Mac** (not "My Mac (Rosetta)" — M4 is ARM native).
3. Confirm the selected scheme is **PowerSense**.

---

#### Langkah 7 — Build & Run (⌘R)
**Bahasa Indonesia:**
1. Tekan **⌘R** untuk memulai build.
2. Xcode akan:
   - Compile source Swift untuk target `arm64-apple-macos14.0`
   - Link dengan IOKit, Combine, SwiftUI, CoreData frameworks
   - Generate `.app` bundle di `~/Library/Developer/Xcode/DerivedData/`
   - Launch aplikasi di Mac Anda
3. Jika muncul dialog **"Do you want to allow PowerSense to use battery information?"** → klik **Allow**.
4. Aplikasi PowerSense akan terbuka — Anda akan melihat data baterai MacBook Air M4 secara real-time.

**English:**
1. Press **⌘R** to start the build.
2. Xcode will:
   - Compile Swift source for target `arm64-apple-macos14.0`
   - Link with IOKit, Combine, SwiftUI, CoreData frameworks
   - Generate a `.app` bundle in `~/Library/Developer/Xcode/DerivedData/`
   - Launch the app on your Mac
3. If a dialog appears: **"Do you want to allow PowerSense to use battery information?"** → click **Allow**.
4. PowerSense opens — you will see real-time battery data for your MacBook Air M4.

---

#### Langkah 8 — Aktifkan powermetrics (Data Daya Nyata)
**Bahasa Indonesia:**

Untuk mengaktifkan pembacaan daya nyata (bukan estimasi) di macOS, `powermetrics` harus dijalankan di luar App Sandbox:

1. Buka file `artifacts/power-sense/PowerSense/Resources/PowerSense-macOS.entitlements` di Xcode.
2. Hapus baris:
   ```xml
   <key>com.apple.security.app-sandbox</key>
   <true/>
   ```
3. Simpan file → rebuild dengan **⌘R**.
4. Saat pertama kali PowerSense mencoba menjalankan `powermetrics`, macOS akan meminta **password administrator** — masukkan password Mac Anda.
5. Setelah otentikasi berhasil, PowerSense akan menampilkan:
   - Daya total sistem dalam watt (real)
   - Daya CPU & GPU terpisah (real)
   - Estimasi konsumsi daya per proses

> ⚠️ **Peringatan:** Menonaktifkan App Sandbox berarti aplikasi **tidak dapat** didistribusikan melalui Mac App Store. Ini hanya untuk distribusi langsung (Developer ID / Direct Install).

**English:**

To enable real power readings (not estimates) on macOS, `powermetrics` must run outside the App Sandbox:

1. Open `artifacts/power-sense/PowerSense/Resources/PowerSense-macOS.entitlements` in Xcode.
2. Delete the lines:
   ```xml
   <key>com.apple.security.app-sandbox</key>
   <true/>
   ```
3. Save the file → rebuild with **⌘R**.
4. The first time PowerSense tries to run `powermetrics`, macOS will ask for an **administrator password** — enter your Mac password.
5. After successful authentication, PowerSense displays:
   - Total system power draw in watts (real)
   - CPU & GPU power separately (real)
   - Per-process power consumption estimates

> ⚠️ **Warning:** Disabling the App Sandbox means the app **cannot** be distributed via the Mac App Store. This is for direct distribution only (Developer ID / Direct Install).

---

#### Langkah 9 — Jalankan sebagai Aplikasi Standalone (Tanpa Xcode)
**Bahasa Indonesia:**

Setelah build berhasil, Anda bisa menjalankan PowerSense tanpa Xcode:

1. Di menu bar Xcode: **Product → Show Build Folder in Finder**.
2. Navigasi ke: `Build/Products/Debug/PowerSense.app`
3. Drag file `PowerSense.app` ke folder `/Applications`.
4. Klik dua kali dari Launchpad atau Spotlight (`⌘Space` → ketik "PowerSense").
5. macOS mungkin meminta konfirmasi: **"PowerSense is an app downloaded from the internet..."** → klik **Open**.

**English:**

After a successful build, you can run PowerSense without Xcode:

1. In the Xcode menu bar: **Product → Show Build Folder in Finder**.
2. Navigate to: `Build/Products/Debug/PowerSense.app`
3. Drag `PowerSense.app` to the `/Applications` folder.
4. Launch from Launchpad or Spotlight (`⌘Space` → type "PowerSense").
5. macOS may prompt: **"PowerSense is an app downloaded from the internet..."** → click **Open**.

---

#### Langkah 10 — Export untuk Distribusi Developer ID (Opsional)
**Bahasa Indonesia:**

Untuk mendistribusikan ke pengguna lain tanpa App Store (memerlukan Apple Developer Program berbayar):

1. Di Xcode: **Product → Archive**.
2. Jendela Organizer terbuka → klik **Distribute App**.
3. Pilih **Direct Distribution** → klik **Next**.
4. Pilih metode signing: **Automatically manage signing** → klik **Next**.
5. Pilih opsi export: **Export** (simpan ke disk) → klik **Export**.
6. Xcode membuat folder `PowerSense.app` yang sudah ditandatangani dengan **Developer ID**.
7. Kompres menjadi `.zip` atau buat **DMG** menggunakan Disk Utility untuk distribusi.
8. Pengguna lain dapat membuka aplikasi dengan klik kanan → **Open** untuk melewati Gatekeeper pertama kali.

**English:**

To distribute to other users without the App Store (requires paid Apple Developer Program):

1. In Xcode: **Product → Archive**.
2. The Organizer window opens → click **Distribute App**.
3. Select **Direct Distribution** → click **Next**.
4. Choose signing method: **Automatically manage signing** → click **Next**.
5. Select export option: **Export** (save to disk) → click **Export**.
6. Xcode creates a `PowerSense.app` folder signed with a **Developer ID**.
7. Compress into a `.zip` or create a **DMG** using Disk Utility for distribution.
8. Other users can open the app by right-clicking → **Open** to bypass Gatekeeper on first launch.

---

### BAGIAN D — Ringkasan Perbandingan Deploy / Deploy Comparison Summary

| Skenario | iPhone 16 | MacBook Air M4 |
|---|---|---|
| **Testing pribadi / Personal testing** | Apple ID gratis + USB + Xcode | Apple ID gratis + Xcode "My Mac" |
| **Share ke teman / Share to friends** | TestFlight (bayar $99/th) | ZIP/DMG dengan Developer ID signing |
| **Distribusi publik / Public distribution** | App Store (bayar $99/th) | Mac App Store (bayar $99/th) |
| **Data daya nyata / Real power data** | Tidak tersedia (estimasi only) | Ya, dengan menonaktifkan Sandbox |
| **Masa aktif tanpa Developer Account** | 7 hari | Tidak ada batasan waktu |
| **Perlu kabel USB** | Ya (untuk install pertama) | Tidak |
| **Waktu build pertama / First build time** | ±3–5 menit | ±2–4 menit |

---

## ⚙️ Konfigurasi / Configuration

**Bahasa Indonesia:**

Kedua versi mendukung konfigurasi ambang batas peringatan:

| Pengaturan | Default | Deskripsi |
|---|---|---|
| Baterai Rendah | 20% | Peringatan saat baterai jatuh di bawah nilai ini |
| Konsumsi Daya Tinggi | 2,0 W | Peringatan saat estimasi daya melebihi nilai ini |

Di **Xcode**, pengaturan disimpan di `UserDefaults`.
Di **Expo**, pengaturan disimpan di `AsyncStorage`.

**English:**

Both versions support configurable alert thresholds:

| Setting | Default | Description |
|---|---|---|
| Low Battery | 20% | Alert when battery falls below this level |
| High Drain | 2.0 W | Alert when estimated power exceeds this rate |

In the **Xcode** app, settings are stored in `UserDefaults`.
In the **Expo** app, settings are stored in `AsyncStorage`.

---

## ⚠️ Keterbatasan / Limitations

### Bahasa Indonesia

- **iOS tidak mengekspos data watt nyata** melalui API publik. Semua nilai watt adalah estimasi berbasis drain rate.
- **Akurasi estimasi iOS** bergantung pada interval pengambilan sampel. Dengan sampling 30 detik, variasi besar dalam penggunaan bisa terlewatkan.
- **iOS Simulator**: `UIDevice.batteryLevel` mengembalikan `-1` di Simulator — aplikasi secara otomatis menampilkan placeholder dan **tidak** memicu peringatan palsu.
- **powermetrics (macOS)** memerlukan `sudo` dan tidak dapat berjalan di dalam App Sandbox — diperlukan distribusi di luar App Store untuk jalur data nyata.
- **Expo Go** tidak mendukung beberapa API native tingkat lanjut (misalnya, data suhu dan tegangan baterai) — hanya tersedia di proyek Xcode native.
- **Background refresh (iOS)** dibatasi oleh sistem operasi dan tidak menjamin interval 15 menit yang tepat.

### English

- **iOS does not expose real watt data** via public APIs. All watt values are drain-rate-based estimates.
- **iOS estimation accuracy** depends on the sampling interval. At 30-second sampling, large spikes in usage can be missed.
- **iOS Simulator**: `UIDevice.batteryLevel` returns `-1` in the Simulator — the app automatically displays a placeholder and does **not** trigger false alerts.
- **powermetrics (macOS)** requires `sudo` and cannot run in the App Sandbox — non-App Store distribution is required for the real data path.
- **Expo Go** does not support some advanced native APIs (e.g., battery temperature and voltage data) — only available in the native Xcode project.
- **Background refresh (iOS)** is throttled by the OS and does not guarantee an exact 15-minute interval.

---

## 🛠 Teknologi / Tech Stack

### Xcode Project

| Teknologi | Kegunaan / Purpose |
|---|---|
| Swift 5.10 | Bahasa utama / Primary language |
| SwiftUI | UI framework |
| Combine | Reactive data flow |
| CoreData | Persistensi lokal / Local persistence |
| IOKit | Data baterai macOS nyata / Real macOS battery data |
| UIDevice | Data baterai iOS / iOS battery data |
| UNUserNotificationCenter | Notifikasi lokal / Local notifications |
| BGTaskScheduler | Background refresh (iOS) |
| Charts (Swift Charts) | Grafik riwayat / History charts |

### Expo Mobile App

| Teknologi | Kegunaan / Purpose |
|---|---|
| React Native | Mobile UI framework |
| Expo SDK | Native APIs wrapper |
| expo-battery | Data baterai real-time |
| expo-router | File-based routing |
| AsyncStorage | Persistensi lokal / Local persistence |
| React Context | State management global |
| @expo/vector-icons | Ikon UI / UI icons |
| react-native-reanimated | Animasi / Animations |
| Inter Font | Tipografi / Typography |

---

## 📱 Screenshot

### Expo Mobile App

| Dashboard | Riwayat / History | Pengaturan / Settings |
|:---:|:---:|:---:|
| Gauge baterai animasi, estimasi watt, waktu tersisa | Grafik bar riwayat berkode warna | Ambang batas peringatan, hapus data |
| Animated battery gauge, estimated watts, time remaining | Color-coded bar history chart | Alert thresholds, clear data |

> Jalankan di Expo Go untuk melihat data baterai nyata dari perangkat Anda.
> Run in Expo Go to see real battery data from your device.

---

## 📄 Lisensi / License

### Bahasa Indonesia

Proyek ini dirilis untuk tujuan edukasi dan demonstrasi. Bebas digunakan, dimodifikasi, dan didistribusikan dengan tetap mencantumkan atribusi yang sesuai.

### English

This project is released for educational and demonstration purposes. Free to use, modify, and distribute with appropriate attribution.

---

## 👤 Kontribusi / Contributing

### Bahasa Indonesia

Kontribusi sangat disambut! Untuk melaporkan bug, meminta fitur, atau mengirimkan pull request:

1. Fork repositori ini
2. Buat branch fitur: `git checkout -b feature/nama-fitur`
3. Commit perubahan: `git commit -m 'feat: tambah fitur baru'`
4. Push ke branch: `git push origin feature/nama-fitur`
5. Buat Pull Request

### English

Contributions are welcome! To report a bug, request a feature, or submit a pull request:

1. Fork this repository
2. Create a feature branch: `git checkout -b feature/feature-name`
3. Commit your changes: `git commit -m 'feat: add new feature'`
4. Push to the branch: `git push origin feature/feature-name`
5. Open a Pull Request

---

<div align="center">

**Dibuat dengan ❤️ untuk komunitas pengembang Apple**

**Made with ❤️ for the Apple developer community**

`Swift` · `SwiftUI` · `React Native` · `Expo` · `CoreData` · `IOKit`

</div>
