import Foundation

/// A provider that returns a list of recent wallpapers (newest first) for a
/// given target pixel size.
protocol WallpaperSource: Sendable {
    /// Display name of the source.
    var name: String { get }

    /// Fetch recent wallpapers sized for `width` × `height` pixels.
    func fetch(width: Int, height: Int) async throws -> [WallpaperItem]
}

enum WallpaperSourceError: LocalizedError {
    case badResponse
    case emptyList

    var errorDescription: String? {
        switch self {
        case .badResponse: return "The wallpaper service returned an unexpected response."
        case .emptyList: return "No wallpapers were returned by the service."
        }
    }
}
