import Cocoa
import IOKit.pwr_mgt

/// Notices a video that fills the screen. An app that plays one asks macOS to keep the display on,
/// and everybody can read that without any permission.
struct VideoWatcher {
  struct Window: Equatable {
    let id: Int
    let owner: pid_t
    /// In the coordinates of NSScreen.
    let frame: NSRect
  }

  /// A paused video lets the display sleep, so the window is remembered until it leaves the
  /// full screen.
  private var watched: Int?

  /// `windows` are from the front to the back. `top` is the height of the camera notch: macOS may
  /// keep a full screen window below it.
  mutating func isWatching(
    windows: [Window], screen: NSRect, top: CGFloat, players: () -> Set<pid_t>
  ) -> Bool {
    let front = windows.first { Desk.isBigEnough($0.frame) && $0.frame.intersects(screen) }
    guard let front, VideoWatcher.fills(front.frame, screen, top: top) else {
      watched = nil
      return false
    }
    if watched != front.id { watched = players().contains(front.owner) ? front.id : nil }
    return watched != nil
  }

  mutating func isWatching(on screen: NSScreen) -> Bool {
    isWatching(
      windows: Desk.owners(), screen: screen.frame, top: screen.safeAreaInsets.top,
      players: VideoWatcher.players)
  }

  static func fills(_ frame: NSRect, _ screen: NSRect, top: CGFloat) -> Bool {
    // The menu bar is a point or so higher than the notch.
    let slack: CGFloat = 2
    return frame.minX <= screen.minX + slack && frame.maxX >= screen.maxX - slack
      && frame.minY <= screen.minY + slack && frame.maxY >= screen.maxY - top - slack
  }

  /// The apps that keep the display on.
  static func players() -> Set<pid_t> {
    var value: Unmanaged<CFDictionary>?
    guard IOPMCopyAssertionsByProcess(&value) == kIOReturnSuccess,
      let all = value?.takeRetainedValue() as? [NSNumber: [[String: Any]]]
    else { return [] }
    let types = ["PreventUserIdleDisplaySleep", "NoDisplaySleepAssertion"]
    return Set(
      all.filter { _, assertions in
        assertions.contains { types.contains($0["AssertType"] as? String ?? "") }
      }.map { $0.key.int32Value })
  }
}
