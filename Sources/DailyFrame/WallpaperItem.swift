import Foundation

/// One wallpaper plus everything needed to display and attribute it,
/// independent of which source it came from.
struct WallpaperItem: Identifiable, Codable, Equatable, Sendable {
    /// Stable identity (e.g. the Bing start date or the Unsplash photo id).
    let id: String
    /// Full-resolution image to download and set as the desktop picture.
    let imageURL: URL
    /// Short title, when the source provides one (Bing does; Unsplash usually doesn't).
    let title: String
    /// Human-readable attribution line, e.g. "Photo by Jane Doe on Unsplash"
    /// or the Bing copyright caption.
    let credit: String
    /// Where the credit links to (photographer page or Bing copyright search).
    let creditURL: URL?
    /// Display name of the source, e.g. "Bing" or "Unsplash".
    let sourceName: String
}

/// The wallpaper providers the user can choose between.
enum SourceKind: String, CaseIterable, Identifiable, Sendable {
    case bing
    case unsplash

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .bing: return "Bing Image of the Day"
        case .unsplash: return "Unsplash (Daylight)"
        }
    }
}
