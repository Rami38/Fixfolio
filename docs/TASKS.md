# Fixfolio — Task Breakdown

★ = MVP, required for submission. Anything without ★ is done only when every ★ item is merged and green.

Each developer owns one folder, so merge conflicts should be close to zero.
Each person also writes their own view model, using the pattern in ARCHITECTURE.md §2.

## Phase 0 — Foundation (one person, first ~1 hour)

- [ ] ★ Create the GitHub repo, push this skeleton to `main`, add the other two as collaborators
- [ ] ★ Confirm the **iOS Build** action is green on `main` (Actions tab → Run workflow)
- [ ] ★ Protect `main`: require a PR and require the "iOS Build" check
- [ ] ★ Everyone clones the repo and reads ARCHITECTURE.md §2, §3 and §6

## Dev A — Devices and app shell

Owns: `Views/Devices/`, `ViewModels/DeviceFormViewModel.swift`, `ViewModels/DeviceListViewModel.swift`, `App/`

- [ ] ★ `DeviceFormViewModel` (draft fields, `canSave` validation, `save(in:)` for create *and* edit)
- [ ] ★ `DeviceFormView` sheet: `Form`, `TextField`, `Picker` for category, `DatePicker`, optional price field
- [ ] ★ Wire the "+" button in `DeviceListView` to `DeviceFormView(device: nil)`
- [ ] ★ Swipe to delete in the list, through `DeviceListViewModel.delete(_:in:)`
- [ ] ★ `DeviceDetailView`: show every field, plus an Edit toolbar button → `DeviceFormView(device:)` sheet
- [ ] `.searchable` on the list (filter by name or brand)
- [ ] Row subtitle: brand · "Warranty active/expired" badge

## Dev B — Warranties and receipts

Owns: `Views/Warranties/`, `ViewModels/WarrantyFormViewModel.swift`

- [ ] ★ `WarrantyFormViewModel(device:, warranty:)` with validation: `endDate >= startDate` and provider not empty
- [ ] ★ `WarrantyFormView` sheet: provider, start/end `DatePicker`, store, receipt #, coverage notes
- [ ] ★ `WarrantySection`: "Add Warranty" button, tap a row → edit sheet (`.sheet(item:)`), swipe to delete
- [ ] ★ Receipt photo: native `PhotosPicker` (PhotosUI) → `loadTransferable(type: Data.self)` → `receiptImageData`; show a thumbnail with `UIImage(data:)`
- [ ] Full-screen receipt viewer (`.fullScreenCover` or a push)
- [ ] *Optional:* a local notification 30 days before `endDate` (`UNUserNotificationCenter`, no server)

## Dev C — Repair and maintenance history, plus CI owner

Owns: `Views/Service/`, `ViewModels/ServiceRecordFormViewModel.swift`, `.github/`, `Utilities/PreviewData.swift`

- [ ] ★ `Utilities/PreviewData.swift`: an in-memory `ModelContainer` with 2 sample devices, a warranty and service records, used by everyone's `#Preview` (do this **first**; B needs it)
- [ ] ★ `ServiceRecordFormViewModel(device:, record:)`: title required, cost ≥ 0
- [ ] ★ `ServiceRecordFormView` sheet: title, `Picker` repair/maintenance (segmented), date, provider, cost, details
- [ ] ★ `ServiceSection`: "Add Record" button, tap a row → edit sheet, swipe to delete, newest first
- [ ] ★ Total service cost row in the section (`serviceRecords.compactMap(\.cost).reduce(0, +)`)
- [ ] Keep CI green; when it fails, paste the `error:` lines from the run summary into the team chat
- [ ] *Optional:* PDF export of a device's history with `ImageRenderer` + `ShareLink` (native, no package)

## Shared: final integration (all three, on a school Mac)

- [ ] ★ Clone `main` fresh, run in the simulator, and walk through the demo script below
- [ ] ★ Kill the app and relaunch: data is still there (persistence requirement)
- [ ] ★ Delete a device: its warranties and records disappear (cascade)
- [ ] ★ Record a short screen capture of the demo as a backup

### Demo script (≈2 min, covers every requirement)
1. Empty state → "+" → **sheet** → create an iPhone (**Create**)
2. Tap it → **NavigationStack push** → detail screen (**multiple connected screens**)
3. Add a warranty with a receipt photo (**related @Model**)
4. Add a repair (cost) and a maintenance record
5. Edit the device name (**Update**) → the list reflects it
6. Kill and relaunch the app → everything is still there (**SwiftData persistence**)
7. Swipe-delete the device (**Delete**, cascade)

## Git workflow

- Branch names: `feature/devices-form`, `feature/warranty-receipt`, `feature/service-history`
- Small PRs (one checkbox, or two). Each PR needs CI green plus one teammate's approval, then **squash merge**.
- Before opening a PR: `git pull origin main` into your branch and push again.
- Models change only through a dedicated PR titled `models: …` that all three review.
- Never commit `xcuserdata/` or `DerivedData/` (`.gitignore` already handles them).
