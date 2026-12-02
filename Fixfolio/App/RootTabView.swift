import SwiftUI

/// Three tabs. Each tab has its own NavigationStack, so going back
/// in one tab never affects another.
struct RootTabView: View {
    var body: some View {
        TabView {
            DeviceListView()
                .tabItem { Label("Devices", systemImage: "laptopcomputer.and.iphone") }

            WarrantyOverviewView()
                .tabItem { Label("Warranties", systemImage: "checkmark.shield") }

            DashboardView()
                .tabItem { Label("Dashboard", systemImage: "chart.bar.xaxis") }
        }
    }
}

#Preview {
    RootTabView()
        .modelContainer(PreviewData().container)
}
