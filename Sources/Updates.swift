import Cocoa

#if canImport(Sparkle)
  import Sparkle
#endif

/// New versions from GitHub Releases. Sparkle downloads them, checks their signature and replaces
/// the app; the pet only tells about them. Builds without Sparkle (tests, the demo) never look.
final class Updates: NSObject {
  static let releases = URL(
    string: "https://github.com/tregubartemofficial/krabik/releases/latest")!
  static var version: String {
    Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
  }

  static func openReleases() { NSWorkspace.shared.open(releases) }

  /// Called when a check in the background finds a version.
  var onFound: (String) -> Void = { _ in }
  /// Waits for the user. The menu shows it until then.
  private(set) var found: String?

  #if canImport(Sparkle)
    private var controller: SPUStandardUpdaterController?

    /// Only the installed app updates itself, not one from a disk image or the build folder.
    func start() {
      guard HookSetup.canInstall else { return }
      controller = SPUStandardUpdaterController(
        startingUpdater: true, updaterDelegate: nil, userDriverDelegate: self)
    }

    var isAutomatic: Bool {
      get { controller?.updater.automaticallyDownloadsUpdates ?? false }
      set { controller?.updater.automaticallyDownloadsUpdates = newValue }
    }
    var isOn: Bool { controller != nil }

    /// Also opens the window of a version that was already found.
    func check() {
      guard let controller else { return Updates.openReleases() }
      NSApp.activate(ignoringOtherApps: true)
      controller.checkForUpdates(nil)
    }
  #else
    func start() {}
    var isAutomatic = false
    var isOn: Bool { false }
    func check() { Updates.openReleases() }
  #endif
}


#if canImport(Sparkle)
  extension Updates: SPUStandardUserDriverDelegate {
    var supportsGentleScheduledUpdateReminders: Bool { true }

    /// A window that pops up by itself is easy to miss and annoying. The pet tells it instead.
    func standardUserDriverShouldHandleShowingScheduledUpdate(
      _ update: SUAppcastItem, andInImmediateFocus immediateFocus: Bool
    ) -> Bool { false }

    func standardUserDriverWillHandleShowingUpdate(
      _ handleShowingUpdate: Bool, forUpdate update: SUAppcastItem, state: SPUUserUpdateState
    ) {
      guard !handleShowingUpdate, !state.userInitiated else { return }
      found = update.displayVersionString
      onFound(update.displayVersionString)
    }

    func standardUserDriverDidReceiveUserAttention(forUpdate update: SUAppcastItem) { found = nil }
    func standardUserDriverWillFinishUpdateSession() { found = nil }
  }
#endif
