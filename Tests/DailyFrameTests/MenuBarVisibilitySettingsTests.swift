import XCTest
@testable import DailyFrame

final class MenuBarVisibilitySettingsTests: XCTestCase {
    @MainActor
    func testMenuBarIconDefaultsToVisible() {
        let suiteName = "MenuBarVisibilitySettingsTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let settings = Settings(defaults: defaults)

        XCTAssertTrue(settings.showMenuBarIcon)
        XCTAssertTrue(defaults.bool(forKey: Settings.showMenuBarIconKey))
    }

    @MainActor
    func testHiddenPreferenceIsNotOverwritten() {
        let suiteName = "MenuBarVisibilitySettingsTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        defaults.set(false, forKey: Settings.showMenuBarIconKey)

        let settings = Settings(defaults: defaults)

        XCTAssertFalse(settings.showMenuBarIcon)
        XCTAssertFalse(defaults.bool(forKey: Settings.showMenuBarIconKey))
    }

    @MainActor
    func testMenuBarVisibilityChangesArePersisted() {
        let suiteName = "MenuBarVisibilitySettingsTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let settings = Settings(defaults: defaults)

        settings.showMenuBarIcon = false

        XCTAssertFalse(defaults.bool(forKey: Settings.showMenuBarIconKey))
    }

    func testLoginItemLaunchPreservesVisibilityPreference() {
        XCTAssertFalse(MenuBarLaunchPolicy.shouldRestoreIcon(
            isLoginItemLaunch: true
        ))
    }

    func testExplicitLaunchRestoresMenuBarIcon() {
        XCTAssertTrue(MenuBarLaunchPolicy.shouldRestoreIcon(
            isLoginItemLaunch: false
        ))
    }
}
