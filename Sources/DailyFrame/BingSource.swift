import Foundation

/// Microsoft Bing "Image of the Day".
///
/// Uses the long-standing (unofficial) `HPImageArchive` endpoint, which returns
/// up to ~8 days of images and requires no API key. Images are © Microsoft and
/// its content partners; the copyright caption is shown as attribution.
struct BingSource: WallpaperSource {
    let name = "Bing"

    /// Bing market code, e.g. "en-US". See `BingSource.markets`.
    let market: String
    private let session: URLSession

    init(market: String, session: URLSession = .shared) {
        self.market = market
        self.session = session
    }

    private struct Response: Decodable { let images: [Image] }
    private struct Image: Decodable {
        let startdate: String
        let urlbase: String
        let title: String
        let copyright: String
        let copyrightlink: String?
    }

    func fetch(width: Int, height: Int) async throws -> [WallpaperItem] {
        var components = URLComponents(string: "https://www.bing.com/HPImageArchive.aspx")!
        components.queryItems = [
            URLQueryItem(name: "format", value: "js"),
            URLQueryItem(name: "idx", value: "0"),
            URLQueryItem(name: "n", value: "8"),
            URLQueryItem(name: "mkt", value: market),
        ]

        let (data, response) = try await session.data(from: components.url!)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw WallpaperSourceError.badResponse
        }

        let decoded = try JSONDecoder().decode(Response.self, from: data)
        let items: [WallpaperItem] = decoded.images.compactMap { image in
            // `urlbase` looks like "/th?id=OHR.Foo_EN-US123"; append a resolution suffix.
            guard let url = URL(string: "https://www.bing.com\(image.urlbase)_UHD.jpg") else { return nil }
            return WallpaperItem(
                id: "bing-\(image.startdate)",
                imageURL: url,
                title: image.title,
                credit: image.copyright,
                creditURL: image.copyrightlink.flatMap { URL(string: $0) },
                sourceName: "Bing"
            )
        }

        guard !items.isEmpty else { throw WallpaperSourceError.emptyList }
        return items
    }

    /// A small, curated set of Bing markets for the settings picker.
    static let markets: [(code: String, name: String)] = [
        ("en-US", "United States"),
        ("en-GB", "United Kingdom"),
        ("en-CA", "Canada"),
        ("en-AU", "Australia"),
        ("en-IN", "India"),
        ("de-DE", "Germany"),
        ("fr-FR", "France"),
        ("es-ES", "Spain"),
        ("it-IT", "Italy"),
        ("ja-JP", "Japan"),
        ("zh-CN", "China"),
        ("pt-BR", "Brazil"),
    ]
}
