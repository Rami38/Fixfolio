# Fixfolio — Architecture

Fixfolio is an offline iOS app for keeping track of your electronic devices, their warranties and receipts, and their repair and maintenance history.
It uses only SwiftUI and SwiftData, iOS 17+, with no third-party dependencies.

## 1. Data model

```mermaid
erDiagram
    Device ||--o{ Warranty : "warranties (cascade)"
    Device ||--o{ ServiceRecord : "serviceRecords (cascade)"
    Device {
        String name
        String brand
        String modelName
        String serialNumber
        String categoryRaw
        Date purchaseDate
        Double purchasePrice "optional"
        String notes
        Date createdAt
    }
    Warranty {
        String provider
        Date startDate
        Date endDate
        String coverageNotes
        String storeName
        String receiptNumber
        Data receiptImageData "optional, externalStorage"
    }
    ServiceRecord {
        Date date
        String kindRaw "repair | maintenance"
        String title
        String details
        String serviceProvider
        Double cost "optional"
    }
```

| Decision | Why |
|---|---|
| 3 entities, each child has one parent | Covers "related @Model entities" twice with the simplest relationship (1-to-many). No many-to-many, which is where SwiftData is most fragile. |
| The receipt lives on `Warranty` | A warranty claim needs the proof of purchase, and it keeps the whole "warranty + receipt" feature inside one entity and one developer's folder. |
| `.cascade` delete on `Device` | Deleting a device must not leave orphaned warranties or records. |
| `inverse:` declared on the parent side only | Declaring it on both sides is a common compile/runtime error. |
| Enums stored as a raw `String` (`categoryRaw`, `kindRaw`) plus a computed property | Storing enums directly works, but `#Predicate` can't filter on them, and a renamed case crashes on load. Raw strings avoid both problems. |
| Every stored property has a default value | Makes adding a field later a lightweight migration (no crash on the school Mac with old data). |
| `@Attribute(.externalStorage)` for the photo | Keeps image blobs out of the SQLite rows. |
| Property names `modelName` and `details` | `model` reads confusingly next to `@Model`, and `description` clashes with `CustomStringConvertible`. |

**The models are a shared contract.** Change them only through a PR that all three of you review.
Adding an optional field or one with a default value is safe. Renaming or deleting a field means everyone deletes the app from the simulator (old store).

## 2. MVVM with SwiftData (the pragmatic split)

SwiftData's `@Query` only works inside a `View`, so the team rule is:

| Layer | Responsibility | Tools |
|---|---|---|
| **Model** (`Models/`) | Persistent data plus tiny computed helpers (`isActive`, `daysRemaining`) | `@Model` |
| **View** (`Views/`) | Layout, reading lists with `@Query`, presenting sheets, navigation | `@Query`, `@State`, `NavigationStack`, `.sheet` |
| **ViewModel** (`ViewModels/`) | Form state, validation, create/update/delete, formatting | `@Observable` class that receives a `ModelContext` |

Views never call `modelContext.insert/delete` directly; they call the view model.
Lists use `@Query` directly in the view because that's how SwiftData stays reactive, and wrapping it in a view model adds code with no benefit. Explain it that way in your presentation.

### Reference pattern: one form handles both Create and Update

Each developer copies this pattern for their entity:

```swift
import Foundation
import SwiftData

@Observable
final class DeviceFormViewModel {
    // Draft fields, edited by the form. Nothing touches the database until save().
    var name = ""
    var brand = ""
    var category: DeviceCategory = .other
    var purchaseDate = Date.now

    private let device: Device?            // nil = create, non-nil = edit
    var isEditing: Bool { device != nil }
    var canSave: Bool { !name.trimmingCharacters(in: .whitespaces).isEmpty }

    init(device: Device? = nil) {
        self.device = device
        if let device {
            name = device.name
            brand = device.brand
            category = device.category
            purchaseDate = device.purchaseDate
        }
    }

    func save(in context: ModelContext) {
        let target = device ?? Device(name: name)
        target.name = name
        target.brand = brand
        target.category = category
        target.purchaseDate = purchaseDate
        if device == nil { context.insert(target) }
        // Autosave is on; no explicit context.save() needed.
    }
}
```

```swift
struct DeviceFormView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: DeviceFormViewModel

    init(device: Device?) {
        _viewModel = State(initialValue: DeviceFormViewModel(device: device))
    }

    var body: some View {
        NavigationStack {                 // gives the sheet its own toolbar
            Form { TextField("Name", text: $viewModel.name) /* … */ }
                .navigationTitle(viewModel.isEditing ? "Edit Device" : "New Device")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") { viewModel.save(in: context); dismiss() }
                            .disabled(!viewModel.canSave)
                    }
                }
        }
    }
}
```

Because `@Observable` is used, `$viewModel.name` works directly from `@State`. No `@Bindable` is needed in that case.

### Adding a child (Warranty or ServiceRecord)

```swift
let warranty = Warranty(provider: provider, endDate: endDate)
warranty.device = device       // device is already in the store → warranty is inserted too
```

Set the relationship **once**, on one side, after the parent exists in the context.
Don't `append` and also set `.device`.

## 3. Navigation

```
NavigationStack (DeviceListView)              ← the only NavigationStack in the push flow
│  .navigationDestination(for: Device.self)
│
├─ [+] sheet → DeviceFormView(device: nil)                 Create
│
└─ push → DeviceDetailView(device)
          ├─ [Edit] sheet → DeviceFormView(device:)         Update
          ├─ WarrantySection (Dev B)
          │    ├─ [Add] sheet → WarrantyFormView(device:, warranty: nil)
          │    ├─ row tap  sheet → WarrantyFormView(device:, warranty:)   (+ receipt photo)
          │    └─ swipe → delete
          └─ ServiceSection (Dev C)
               ├─ [Add] sheet → ServiceRecordFormView(device:, record: nil)
               ├─ row tap  sheet → ServiceRecordFormView(device:, record:)
               └─ swipe → delete
DeviceListView swipe → delete device (cascades)
```

Navigation rules:
- Use `NavigationLink(value:)` plus one `.navigationDestination` on the root. Don't nest a second `NavigationStack` inside a pushed screen.
- Each sheet *does* wrap its own content in a `NavigationStack`. That's only so the sheet gets a title and toolbar.
- Use `.sheet(item: $selectedWarranty)` for edit sheets (`@Model` types are already `Identifiable`) and `.sheet(isPresented:)` for add sheets.

### Tabs and reminders

```
RootTabView (TabView)
├─ Devices     → DeviceListView (flow above)
├─ Warranties  → WarrantyOverviewView: all warranties grouped Expiring soon / Active / Expired → push DeviceDetailView
└─ Dashboard   → DashboardView: totals, coverage, next expiry, Swift Charts spending chart → push DeviceDetailView
```

- Each tab owns its own `NavigationStack` and its own `.navigationDestination(for: Device.self)`.
- `WarrantyReminders` (Services) schedules a local notification 30 days before a warranty ends, after each warranty save, and cancels it on delete.
  If that date has already passed but the warranty is still active, the reminder fires 5 seconds after saving; that's the demo path.
- `NotificationPresenter` lets the banner show while the app is open.

### Receipt scanner (on-device AI)

```
WarrantyFormView ── "Scan Receipt" ──► WarrantyFormViewModel.scanReceipt()
                                         │
                                         ▼
                 ReceiptScanner (Vision VNRecognizeTextRequest: ML text recognition, runs on the device)
                                         │  lines of text, top to bottom
                                         ▼
                 ReceiptParser (plain Swift rules: store, date, total, receipt #) ── tested in CI
                                         │
                                         ▼
                 apply(result): fills empty fields, sets the purchase date, end date = +1 year
```

- No API key, no internet, no cost, works in the simulator.
- Vision does the "AI" part (reading text from a photo); the parser is ordinary, explainable code.
- We chose this over a cloud model (e.g. Gemini) because it needs no key in the repo, works offline during the demo, and keeps receipts private.

## 4. Folder structure

```
Fixfolio/                         repo root
├─ Fixfolio.xcodeproj/            hand-written, Xcode 16 format (objectVersion 77)
│  └─ xcshareddata/xcschemes/Fixfolio.xcscheme   shared scheme, used by CI
├─ Fixfolio/                      SYNCHRONIZED FOLDER: every file here is in the app target
│  ├─ App/FixfolioApp.swift       @main, modelContainer
│  ├─ Models/                     SHARED: Device, Warranty, ServiceRecord, Enums
│  ├─ ViewModels/                 one form VM per entity (+ DeviceListViewModel)
│  ├─ Views/
│  │  ├─ Devices/                 Dev A
│  │  ├─ Warranties/              Dev B
│  │  ├─ Service/                 Dev C
│  │  └─ Shared/                  small reusable views (e.g. CurrencyField) — announce before adding
│  ├─ Data/                       SampleData, PreviewData
│  ├─ Services/                   ReceiptScanner, ReceiptParser, WarrantyReminders
│  ├─ Utilities/                  small helpers (image resizing, currency input, save/rollback)
│  └─ Assets.xcassets
├─ docs/                          ARCHITECTURE.md, TASKS.md
└─ .github/workflows/ios-build.yml
```

**Why the project is hand-written.** Xcode 16 "synchronized folders" mean `project.pbxproj` contains *no list of files*.
Whoever adds a `.swift` file under `Fixfolio/` on Windows has it compiled automatically, so there are no pbxproj merge conflicts and nobody needs a Mac to add a file.

## 5. Build and run

| Where | How |
|---|---|
| Windows (writing code) | Any editor. VS Code plus the "Swift" extension gives syntax highlighting only; it can't type-check iOS code on Windows. |
| GitHub Actions (compile check) | Open a PR → the **iOS Build** workflow runs `xcodebuild` for the iOS Simulator. Red ❌ means it didn't compile; the run summary lists the `error:` lines. |
| School Mac (run and demo) | `git clone`, double-click `Fixfolio.xcodeproj`, pick an iPhone simulator, press ⌘R. No signing is needed for the simulator. For a real iPhone: Signing & Capabilities → Team → your Personal Team, and change the bundle ID if it's taken. |

The same command CI uses, for a school Mac terminal:

```sh
xcodebuild build -project Fixfolio.xcodeproj -scheme Fixfolio \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO
```

**The school Macs need Xcode 16 or newer** because of the project format. Check `xcodebuild -version` on the first visit.
If a school Mac only has Xcode 15: in Xcode, File ▸ New ▸ Project ▸ iOS App (Storage: None) named `Fixfolio`, drag the `Fixfolio/` folder in ("Create groups"), and commit the new `.xcodeproj` instead.

## 6. Compilation pitfalls (read before your first PR)

| Symptom | Cause / fix |
|---|---|
| `Multiple commands produce …/X.stringsdata` or `X.o` | Two `.swift` files with the **same file name** in different folders. File names must be unique across the whole app. |
| `Multiple commands produce …/Info.plist` | Someone put an `Info.plist` in `Fixfolio/`. The plist is generated from build settings; add `INFOPLIST_KEY_…` settings instead. |
| Stray `README.md` or `.txt` copied into the app | Everything in `Fixfolio/` is bundled. Keep docs in `docs/`. |
| `Invalid redeclaration of 'X'` | Two people created the same helper type or extension (often a `Date` or `Double` formatting extension). Put shared helpers in `Utilities/` and announce them. |
| `Circular reference` / `@Model` macro errors | `inverse:` declared on both sides, or a relationship without a default (`= []` / `= nil`). |
| Crash on launch after pulling: "unknown model version" / migration failure | Someone renamed or removed a stored property. Delete the app from the simulator; avoid renames after Day 1. |
| `Cannot find 'DeviceFormView' in scope` in CI only | The file exists on your machine but wasn't committed, or the **case differs** (Windows ignores case, git doesn't). Check `git status`; rename with `git mv`. |
| `'ContentUnavailableView' is only available in iOS 17` | The deployment target is 17.0. Don't lower it. Anything marked iOS 18+ needs `if #available`. Avoid it. |
| Swift 6 concurrency errors (`Sendable`, `MainActor`) | The project pins `SWIFT_VERSION = 5.0`. Don't change it. |
| `#Predicate` won't compile | Filter on stored `String`/`Date` properties (`categoryRaw`), not on computed properties or enums. |
| Preview crashes (only on a Mac) | Previews need `.modelContainer(for: Device.self, inMemory: true)`. |

## 7. Integration dependencies

```
Models (Day 0, frozen) ──┬──► Dev A: list + device form + detail shell
                         ├──► Dev B: WarrantySection + WarrantyFormView + receipt
                         └──► Dev C: ServiceSection + ServiceRecordFormView + CI
DeviceDetailView (A) embeds WarrantySection (B) and ServiceSection (C) — already wired.
```

- The only shared files are `Models/*` and `DeviceDetailView.swift`. Both already exist, so B and C can start without waiting for A.
- Each section's signature, `init(device: Device)`, is the integration contract. Don't change it.
- To test B or C before A's "Add Device" form exists, use `PreviewData` / a temporary sample-device button (see TASKS.md).

## 8. Out of scope

No authentication, CloudKit or iCloud, backend, analytics, third-party packages or Core Data. Optional extras (notifications, PDF export) only after the MVP is merged and demoed once on a school Mac.
