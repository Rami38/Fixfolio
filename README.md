# Fixfolio

**Fixfolio** is an offline iOS app that keeps track of your electronic devices, their warranties and receipts, and their repair and maintenance history, all in one place.

> Final project for 420-N52-LA (iOS Development), Champlain College Saint-Lambert, December 2026.

## Team

| Member | Main area |
|---|---|
| Yacoub Bakayoko | Devices, app shell (tabs, dashboard), receipt scanning, design |
| Elias Ibaliden | Warranties and receipts |
| Yanis Achamou | Repair and maintenance history, shared previews and input handling |
| Lookmane Bessam | Testing |

## Purpose

People lose receipts, forget when a warranty ends, and can't remember when a laptop was last repaired or how much it cost. Fixfolio keeps the device, its proof of purchase, its warranty dates and its service history together. The app warns you before a warranty expires, so you don't pay for a repair that should have been free.

## Main features

- **Device management:** add, edit, search and delete devices with a category, brand, model, serial number, purchase date, price, notes and an optional photo.
- **Warranties and receipts:** each device can have several warranties, each with an attached receipt photo. A status badge shows whether a warranty is active, expiring within 30 days, or expired.
- **Repair and maintenance history:** log every repair or maintenance with its date, provider and cost, with a running total per device.
- **Dashboard:** shows devices under warranty, money spent on devices and on service, and the next warranty to expire, with a spending-by-category chart.
- **Warranties tab:** every warranty across all devices, grouped by status.
- **Smart receipt scan (AI):** pick a receipt photo and the app reads it on the device. It fills in the product, brand, price, purchase date, store and receipt number. **Quick add from receipt** creates the device and a 1-year warranty in one step.
- **Warranty reminders:** a local notification arrives before a warranty ends.
- **Sample data:** one tap loads 7 realistic devices, so the app can be demonstrated immediately.

## Technologies

| Requirement | How Fixfolio uses it |
|---|---|
| SwiftUI | Every screen, built with native components |
| MVVM | One `@Observable` ViewModel per form and tab; views contain no business logic |
| SwiftData | 3 related `@Model` types: `Device` → many `Warranty` and many `ServiceRecord` (cascade delete) |
| CRUD | Create, read, update and delete for devices, warranties and service records |
| NavigationStack | 3 tabs (Devices, Warranties, Dashboard), each with its own stack |
| Sheets | All add/edit forms and the receipt viewer |
| Persistence | All data is stored on the device with SwiftData and survives app restarts |

Optional native frameworks:
- **Vision** (on-device text recognition) for the receipt scan
- **UserNotifications** for warranty reminders
- **Swift Charts** for the dashboard chart
- **PhotosUI** (`PhotosPicker`) for device and receipt photos

GitHub Actions builds every pull request on macOS and runs the unit tests.

There is no backend, no account or login, no cloud sync and no third-party package.

## Project structure

```
Fixfolio/
├── App/          FixfolioApp (model container) and RootTabView
├── Models/       SwiftData models: Device, Warranty, ServiceRecord, enums
├── ViewModels/   One ViewModel per form and per tab
├── Views/        Devices/, Warranties/, Service/, Overview/, Shared/
├── Data/         SampleData (demo devices) and PreviewData (in-memory store for previews)
├── Services/     ReceiptScanner (Vision OCR), ReceiptParser, WarrantyReminders (notifications)
└── Utilities/    Small helpers: ImageResizer, CurrencyAmountInput, ModelContext+SaveOrRollback
Tests/            Unit tests for ReceiptParser and CurrencyAmountInput
docs/             ARCHITECTURE.md (design details), TASKS.md (task split)
```

More detail is in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## How to run

**Requirements:** a Mac with **Xcode 16 or later**. The app targets **iOS 17+**.

1. Clone the repository:
   ```
   git clone https://github.com/Rami38/Fixfolio.git
   ```
2. Open `Fixfolio.xcodeproj` in Xcode.
3. Select the **Fixfolio** scheme and any iPhone simulator, for example iPhone 16.
4. Press **⌘R**.
5. In the app, tap **Load Sample Data**: on the empty Devices screen, or in the **⋯** menu.

No API key, account or configuration is needed.

### Trying the receipt scan in the simulator

1. Drag a receipt image (JPG or PNG) from Finder onto the simulator window. It is saved to the Photos app.
2. In Fixfolio, tap **+** to add a device. In the **Quick add from receipt** section, tap **Scan a Receipt**. You can also open a warranty form and tap **Scan Receipt (on-device AI)**.
3. Pick the image. The form fills itself in. Keep **Also add a 1-year warranty with this receipt** on to create the warranty at the same time.

### Warranty reminders

Allow notifications when the app asks. Reminders are scheduled for warranties that have an end date.

## AI feature and API setup

The receipt scan uses Apple's **Vision** framework, which runs **entirely on the device**. Receipts never leave the phone, the feature works offline, and **no API key or secret is needed**. The repository contains no keys or credentials.

We first considered a cloud API (Gemini free tier), but chose on-device Vision for three reasons: no secrets in the repository, a reliable offline demo, and privacy.

## Tests

The unit tests in `Tests/` are standalone Swift files that run in CI (`.github/workflows/ios-build.yml`). To run one on a Mac:

```
swiftc -o /tmp/parser-tests Fixfolio/Services/ReceiptParser.swift Tests/ReceiptParserTests.swift && /tmp/parser-tests
```
