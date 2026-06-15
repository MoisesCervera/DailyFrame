import Foundation

/// Unsplash photos, fetched through the Bonjourr "backgrounds" proxy — the same
/// service used by the Bonjourr / Yako new-tab projects. The proxy holds the
/// Unsplash API credentials, so Daily Frame needs no API key.
///
/// Per the Unsplash API guidelines, each photo keeps a visible credit linking
/// back to the photographer and to Unsplash (with a UTM referral).
struct UnsplashSource: WallpaperSource {
    let name = "Unsplash"

    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    /// The proxy returns an object keyed by daylight period
    /// (e.g. "bonjourr-images-daylight-night"); each value is a list of photos.
    private struct ProxyImage: Decodable {
        let page: String?
        let username: String?
        let name: String?
        let urls: URLs

        struct URLs: Decodable { let full: String }
    }

    func fetch(width: Int, height: Int) async throws -> [WallpaperItem] {
        var components = URLComponents(
            string: "https://services.bonjourr.fr/backgrounds/bonjourr/images/daylight")!
        components.queryItems = [
            URLQueryItem(name: "h", value: String(height)),
            URLQueryItem(name: "w", value: String(width)),
        ]

        let (data, response) = try await session.data(from: components.url!)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw WallpaperSourceError.badResponse
        }

        let byPeriod = try JSONDecoder().decode([String: [ProxyImage]].self, from: data)

        var seen = Set<String>()
        var items: [WallpaperItem] = []
        // Flatten every daylight period into one list, in a stable order.
        for image in byPeriod.sorted(by: { $0.key < $1.key }).flatMap(\.value) {
            guard let url = URL(string: image.urls.full),
                  seen.insert(image.urls.full).inserted else { continue }

            let photographer = image.name ?? image.username ?? "Unsplash"
            let creditURL = image.page.flatMap {
                URL(string: $0 + "?utm_source=DailyFrame&utm_medium=referral")
            }

            items.append(WallpaperItem(
                id: "unsplash-\(image.page ?? image.urls.full)",
                imageURL: url,
                title: "",
                credit: "Photo by \(photographer) on Unsplash",
                creditURL: creditURL,
                sourceName: "Unsplash"
            ))
        }

        guard !items.isEmpty else { throw WallpaperSourceError.emptyList }
        return items
    }
}
