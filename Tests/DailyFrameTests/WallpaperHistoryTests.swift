import XCTest
@testable import DailyFrame

final class WallpaperHistoryTests: XCTestCase {
    func testTrimmingAtStartKeepsSelectedAndNewestEntries() {
        var items = makeItems(count: 6)
        var selectedIndex = 0

        WallpaperHistory.trim(
            &items,
            keepingSelectedIndex: &selectedIndex,
            maximumItemCount: 4
        )

        XCTAssertEqual(items.map(\.id), ["0", "1", "2", "3"])
        XCTAssertEqual(selectedIndex, 0)
    }

    func testTrimmingAfterAppendPreservesSelectionAndNewEntries() {
        var items = makeItems(count: 6)
        var selectedIndex = 3

        WallpaperHistory.trim(
            &items,
            keepingSelectedIndex: &selectedIndex,
            maximumItemCount: 4
        )

        XCTAssertEqual(items.map(\.id), ["2", "3", "4", "5"])
        XCTAssertEqual(selectedIndex, 1)
        XCTAssertEqual(items[selectedIndex].id, "3")
    }

    private func makeItems(count: Int) -> [WallpaperItem] {
        (0..<count).map { value in
            WallpaperItem(
                id: String(value),
                imageURL: URL(string: "https://example.com/\(value).jpg")!,
                title: "",
                credit: "",
                creditURL: nil,
                sourceName: "Test"
            )
        }
    }
}
