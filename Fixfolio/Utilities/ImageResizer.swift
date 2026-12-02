import UIKit

enum ImageResizer {
    /// Shrinks a picked photo to at most `maxSide` pixels and re-encodes it as JPEG.
    /// A 12-megapixel photo (~4 MB) becomes ~100 KB, so lists stay fast.
    static func deviceThumbnail(from data: Data, maxSide: CGFloat = 800) -> Data? {
        guard let image = UIImage(data: data) else { return nil }

        let scale = min(1, maxSide / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1   // size is in pixels, not points × screen scale
        let resized = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        return resized.jpegData(compressionQuality: 0.8)
    }
}
