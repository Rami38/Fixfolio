import SwiftUI
import UIKit

/// One color per category, used for icon tiles, badges and the dashboard.
extension DeviceCategory {
    var color: Color {
        switch self {
        case .phone: .blue
        case .laptop: .indigo
        case .tablet: .purple
        case .desktop: .teal
        case .audio: .pink
        case .wearable: .orange
        case .appliance: .green
        case .other: .gray
        }
    }
}

/// The device's picture: its photo if it has one, otherwise a colored
/// tile with the category's symbol. Used everywhere a device is shown.
struct DeviceIconView: View {
    let photoData: Data?
    let category: DeviceCategory
    var size: CGFloat = 44

    init(device: Device, size: CGFloat = 44) {
        self.init(photoData: device.photoData, category: device.category, size: size)
    }

    /// Used by the form, before the device exists.
    init(photoData: Data?, category: DeviceCategory, size: CGFloat = 44) {
        self.photoData = photoData
        self.category = category
        self.size = size
    }

    var body: some View {
        Group {
            if let data = photoData, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    LinearGradient(
                        colors: [category.color.opacity(0.75), category.color],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    Image(systemName: category.systemImage)
                        .font(.system(size: size * 0.45, weight: .semibold))
                        .foregroundStyle(.white)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.24, style: .continuous))
        .accessibilityLabel(category.displayName)
    }
}

/// Small rounded label, e.g. "Under warranty" or "Expired".
struct StatusBadge: View {
    let text: String
    let systemImage: String
    let color: Color

    var body: some View {
        Label(text, systemImage: systemImage)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .foregroundStyle(color)
            .background(color.opacity(0.15), in: Capsule())
    }
}
