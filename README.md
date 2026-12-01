# Fixfolio

Offline iOS app for managing your electronic devices, their warranties and receipts, and their repair and maintenance history.
SwiftUI · SwiftData · MVVM · iOS 17+ · no third-party dependencies.

- Architecture, models, navigation, pitfalls: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
- Who does what: [docs/TASKS.md](docs/TASKS.md)

## Build

- **On a Mac (Xcode 16+):** open `Fixfolio.xcodeproj`, select an iPhone simulator, press ⌘R.
- **From Windows:** push a branch and open a PR. The **iOS Build** GitHub Action compiles it on macOS.

New `.swift` files only need to be placed somewhere under `Fixfolio/`. The Xcode project picks them up automatically, so never edit `project.pbxproj` by hand.
