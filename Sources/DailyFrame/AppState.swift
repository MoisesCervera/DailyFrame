import AppKit
import Combine
import os
import SwiftUI

/// The app's single source of truth: owns settings, drives automatic refreshes,
/// and exposes the actions the menu invokes (Change / Next / Previous).
@MainActor
final class AppState: ObservableObject {
    let settings: Settings

    /// The wallpaper currently applied (newest first in `history`).
    @Published private(set) var current: WallpaperItem?
    /// Local file of the applied image, used for the menu thumbnail.
    @Published private(set) var currentFileURL: URL?
    /// True while a fetch/apply is in flight, to disable buttons.
    @Published private(set) var isWorking = false
    /// Last error message, surfaced in the menu.
    @Published var statusMessage: String?
    /// Mirror of the `SMAppService` login-item state.
    @Published var launchAtLogin: Bool

    private let manager = WallpaperManager()
    private let historyDefaults: UserDefaults
    /// Successfully applied wallpapers, newest first; `index` is displayed.
    private var history: [WallpaperItem] = []
    private var index = 0
    /// Fetched but not yet displayed; bounded by the provider fetch limit.
    private var candidates: [WallpaperItem] = []
    private var refreshTimer: Timer?
    private let log = Logger(subsystem: "ai.cloudlabs.dailyframe", category: "AppState")

    init(defaults: UserDefaults = .standard) {
        self.settings = Settings(defaults: defaults)
        self.launchAtLogin = LoginItem.isEnabled
        self.historyDefaults = defaults

        let snapshot = WallpaperHistory.load(from: defaults)
        history = snapshot.items
        index = snapshot.selectedIndex
        if let restored = history[safe: index] {
            current = restored
            let cachedURL = WallpaperManager.cachedFileURL(for: restored)
            if FileManager.default.fileExists(atPath: cachedURL.path) {
                currentFileURL = cachedURL
            }
        }
    }

    // MARK: - Lifecycle

    /// Called once at launch: wires observers and applies a wallpaper if due.
    func start() {
        // Re-apply when displays change (e.g. a monitor is connected).
        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.reapplyCurrent() }
        }

        // Check for a due wallpaper when the Mac wakes from sleep.
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in await self?.refreshIfNeeded() }
        }

        Task { await refreshIfNeeded() }
    }

    // MARK: - Actions

    /// Whether a newer image than the one shown is available.
    var canGoNewer: Bool { index > 0 }
    /// Whether an older displayed wallpaper is available in actual history.
    var canGoOlder: Bool { index + 1 < history.count }

    /// Force a fresh fetch and apply the newest image (the "Change" button).
    func changeNow() {
        Task {
            let succeeded = await run {
                let item = try await self.nextCandidate(forceRefresh: true)
                try await self.performApply(item)
                self.recordInHistory(item)
                self.recordChange()
            }
            self.scheduleRefreshCheck(retryAfterFailure: !succeeded)
        }
    }

    /// Show a newer wallpaper.
    func next() { Task { await run { try await self.shift(-1) } } }

    /// Show an older wallpaper that was previously displayed.
    func previous() { Task { await run { try await self.shift(1) } } }

    /// Fetch or consume a not-yet-displayed wallpaper for the global shortcut.
    /// The existing `run` guard swallows presses while work is in flight.
    func nextWallpaper() {
        Task {
            await run {
                let item = try await self.nextCandidate(
                    forceRefresh: self.settings.source == .bing
                )
                try await self.performApply(item)
                self.recordInHistory(item)
            }
        }
    }

    /// Re-apply the current image (after a display or settings change).
    func reapplyCurrent() {
        guard let item = current else { return }
        Task { await run { try await self.performApply(item) } }
    }

    /// Toggle "Launch at login".
    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            try LoginItem.setEnabled(enabled)
        } catch {
            statusMessage = "Couldn't update login item: \(error.localizedDescription)"
            log.error("login item: \(error.localizedDescription, privacy: .public)")
        }
        launchAtLogin = LoginItem.isEnabled
    }

    /// Switch wallpaper source and immediately load from the new one.
    func reloadForSourceChange() {
        candidates = []
        changeNow()
    }

    /// Re-evaluate immediately when the user changes the Unsplash interval.
    func refreshIntervalChanged() {
        Task { await refreshIfNeeded() }
    }

    // MARK: - Automatic refresh

    /// Apply a new wallpaper if the effective interval has elapsed.
    func refreshIfNeeded() async {
        guard isRefreshDue() else {
            scheduleRefreshCheck()
            return
        }

        let succeeded = await run {
            try await self.performAutomaticChange()
            self.recordChange()
        }
        scheduleRefreshCheck(retryAfterFailure: !succeeded)
    }

    private var effectiveChangeInterval: WallpaperChangeInterval {
        settings.source == .bing ? .daily : settings.changeInterval
    }

    private func isRefreshDue(now: Date = Date()) -> Bool {
        guard current != nil else { return true }
        if effectiveChangeInterval == .daily {
            return settings.lastChangeDay != Self.dayString(now)
        }
        return effectiveChangeInterval.isDue(
            lastChangeAt: settings.lastChangeDate,
            now: now
        )
    }

    private func recordChange(at date: Date = Date()) {
        settings.lastChangeDay = Self.dayString(date)
        settings.lastChangeDate = date
    }

    private func scheduleRefreshCheck(retryAfterFailure: Bool = false) {
        refreshTimer?.invalidate()

        let timer: Timer
        if effectiveChangeInterval == .daily {
            // Preserve the existing low-frequency calendar-day check.
            timer = Timer(timeInterval: 1800, repeats: true) { [weak self] _ in
                Task { @MainActor in await self?.refreshIfNeeded() }
            }
            timer.tolerance = 300
        } else {
            guard let timeInterval = effectiveChangeInterval.timeInterval else {
                preconditionFailure("Sub-daily intervals must define a duration")
            }
            let retryDate = Date().addingTimeInterval(1800)
            let dueDate = settings.lastChangeDate.map {
                $0.addingTimeInterval(timeInterval)
            } ?? Date()
            let fireDate = retryAfterFailure ? retryDate : max(Date(), dueDate)
            timer = Timer(fire: fireDate, interval: 0, repeats: false) { [weak self] _ in
                Task { @MainActor in await self?.refreshIfNeeded() }
            }
            timer.tolerance = 60
        }

        RunLoop.main.add(timer, forMode: .common)
        refreshTimer = timer
    }

    // MARK: - Internals

    /// Run `work`, serializing it behind `isWorking` and surfacing errors.
    @discardableResult
    private func run(_ work: @escaping () async throws -> Void) async -> Bool {
        guard !isWorking else { return false }
        isWorking = true
        statusMessage = nil
        do {
            try await work()
        } catch {
            statusMessage = error.localizedDescription
            log.error("\(error.localizedDescription, privacy: .public)")
            isWorking = false
            return false
        }
        isWorking = false
        return true
    }

    private func shift(_ delta: Int) async throws {
        guard !history.isEmpty else { return }
        let target = index + delta
        guard target >= 0, target < history.count else { return }
        try await performApply(history[target])
        index = target
        persistHistory()
    }

    /// Bing fetches its current daily archive. Unsplash consumes the bounded
    /// candidate pool before requesting another provider batch.
    private func performAutomaticChange() async throws {
        let item = try await nextCandidate(forceRefresh: settings.source == .bing)
        try await performApply(item)
        recordInHistory(item)
    }

    private func nextCandidate(forceRefresh: Bool = false) async throws -> WallpaperItem {
        if forceRefresh || candidates.isEmpty {
            candidates = newCandidates(from: try await fetchList())
        }
        return candidates.removeFirst()
    }

    private func newCandidates(from items: [WallpaperItem]) -> [WallpaperItem] {
        let seen = Set(history.map(\.id))
        let unseen = items.filter { !seen.contains($0.id) }
        if !unseen.isEmpty { return unseen }

        let alternatives = items.filter { $0.id != current?.id }
        return alternatives.isEmpty ? [items[0]] : alternatives
    }

    private func recordInHistory(_ item: WallpaperItem) {
        WallpaperHistory.record(item, in: &history, selectedIndex: &index)
        persistHistory()
    }

    private func persistHistory() {
        WallpaperHistory.save(history, selectedIndex: index, to: historyDefaults)
    }

    private func performApply(_ item: WallpaperItem) async throws {
        let fileURL = try await manager.apply(
            item,
            allDisplays: settings.applyToAllDisplays,
            saveCopy: settings.saveToFolder
        )
        current = item
        currentFileURL = fileURL
    }

    private func makeSource() -> WallpaperSource {
        switch settings.source {
        case .bing: return BingSource(market: settings.bingMarket)
        case .unsplash: return UnsplashSource()
        }
    }

    private func fetchList() async throws -> [WallpaperItem] {
        let size = primaryPixelSize()
        let items = try await makeSource().fetch(width: size.width, height: size.height)
        return Array(items.prefix(WallpaperHistory.maximumItemCount))
    }

    private func primaryPixelSize() -> (width: Int, height: Int) {
        guard let screen = NSScreen.main else { return (2560, 1600) }
        let scale = screen.backingScaleFactor
        return (Int(screen.frame.width * scale), Int(screen.frame.height * scale))
    }

    static func dayString(_ date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}

private extension Collection {
    subscript(safe index: Index) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
