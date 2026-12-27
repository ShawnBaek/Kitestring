import SwiftUI

/// A photo that fills the space it is given. Photographers are listed in Example/PHOTOS.md.
struct Photo: View {
    let name: String

    init(_ name: String) { self.name = name }

    var body: some View {
        Color.clear
            .overlay { Image(uiImage: Self.image(name)).resizable().scaledToFill() }
            .clipped()
            .accessibilityHidden(true)
    }

    @MainActor private static var ready: [String: UIImage] = [:]

    @MainActor static func image(_ name: String) -> UIImage {
        if let image = ready[name] { return image }
        let image = UIImage(named: name) ?? UIImage()
        ready[name] = image
        return image
    }

    /// Decoding a photo takes longer than a frame, so it happens before a page needs it.
    @MainActor static func prepare() async {
        let names = (0..<6).flatMap { ["stay-\($0)", "pin-\($0)"] } + (0..<5).map { "cover-\($0)" } + (0..<3).map { "trip-\($0)" }
            + (0..<8).map { "item-\($0)" }
        for name in names {
            if let image = await UIImage(named: name)?.byPreparingForDisplay() { ready[name] = image }
        }
    }
}
