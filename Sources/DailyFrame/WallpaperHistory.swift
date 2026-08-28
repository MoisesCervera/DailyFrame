/// Keeps the in-memory navigation list useful without allowing an unusually
/// long-running session to accumulate provider metadata forever.
enum WallpaperHistory {
    static let maximumItemCount = 100

    /// Remove entries farthest behind the selected item first, then trim the
    /// tail only if necessary. The selected wallpaper is always retained.
    static func trim(
        _ items: inout [WallpaperItem],
        keepingSelectedIndex selectedIndex: inout Int,
        maximumItemCount: Int = WallpaperHistory.maximumItemCount
    ) {
        guard maximumItemCount > 0, items.count > maximumItemCount else { return }

        var excess = items.count - maximumItemCount
        let removableBeforeSelection = min(selectedIndex, excess)
        if removableBeforeSelection > 0 {
            items.removeFirst(removableBeforeSelection)
            selectedIndex -= removableBeforeSelection
            excess -= removableBeforeSelection
        }

        if excess > 0 {
            items.removeLast(excess)
        }
    }
}
