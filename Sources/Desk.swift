import Cocoa

// Where the windows of other apps are. Only their frames are read: macOS gives them without any
// permission. Titles and contents would need one, and the pet does not ask for them.

struct DeskWindow: Equatable {
  let id: Int
  /// In the coordinates of NSScreen: the origin is at the bottom left.
  var frame: NSRect
  var isActive = false
}

/// The part of the top edge of a window where the pet can stand.
struct Ledge: Equatable {
  let id: Int
  let y: CGFloat
  /// The limits for the left and the right side of the pet.
  let minX: CGFloat
  let maxX: CGFloat
  let isActive: Bool
}

enum Desk {
  static let minimumSize = NSSize(width: 300, height: 200)
  /// Keeps the pet off the close, minimize and zoom buttons.
  static let buttonsWidth: CGFloat = 80
  static let cornerWidth: CGFloat = 14
  /// Lower edges are too close to the Dock to be worth a jump.
  static let minimumHeight: CGFloat = 100

  /// The windows of other apps with their processes, from the front to the back.
  static func owners() -> [VideoWatcher.Window] {
    let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
    let list = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] ?? []
    return list.compactMap { info in
      guard let owner = info[kCGWindowOwnerPID as String] as? Int32, owner != getpid(),
        info[kCGWindowLayer as String] as? Int == 0,
        info[kCGWindowAlpha as String] as? Double ?? 1 > 0.1,
        let id = info[kCGWindowNumber as String] as? Int, let frame = frame(in: info)
      else { return nil }
      return VideoWatcher.Window(id: id, owner: owner, frame: frame)
    }
  }

  /// From the front to the back.
  static func windows() -> [DeskWindow] {
    let front = NSWorkspace.shared.frontmostApplication?.processIdentifier
    var found = owners().map {
      (window: DeskWindow(id: $0.id, frame: $0.frame), isFront: $0.owner == front)
    }
    let active =
      found.firstIndex { $0.isFront && isBigEnough($0.window.frame) }
      ?? found.firstIndex { isBigEnough($0.window.frame) }
    if let active { found[active].window.isActive = true }
    return found.map(\.window)
  }

  /// nil when the window is closed, minimized or on another Space.
  static func frame(of id: Int) -> NSRect? {
    let list = CGWindowListCopyWindowInfo([.optionIncludingWindow], CGWindowID(id))
    guard let info = (list as? [[String: Any]])?.first,
      info[kCGWindowIsOnscreen as String] as? Bool == true
    else { return nil }
    return frame(in: info)
  }

  private static func frame(in info: [String: Any]) -> NSRect? {
    guard let value = info[kCGWindowBounds as String] as? NSDictionary,
      let bounds = CGRect(dictionaryRepresentation: value), let main = NSScreen.screens.first
    else { return nil }
    return NSRect(
      x: bounds.minX, y: main.frame.maxY - bounds.maxY, width: bounds.width, height: bounds.height)
  }

  static func isBigEnough(_ frame: NSRect) -> Bool {
    frame.width >= minimumSize.width && frame.height >= minimumSize.height
  }

  /// The widest visible part of every top edge that has room for the pet above it.
  static func ledges(of windows: [DeskWindow], areas: [NSRect], pet: NSSize) -> [Ledge] {
    windows.enumerated().compactMap { index, window in
      let frame = window.frame
      guard isBigEnough(frame),
        let area = areas.first(where: { $0.contains(NSPoint(x: frame.midX, y: frame.maxY - 1)) }),
        frame.maxY + pet.height <= area.maxY, frame.maxY >= area.minY + minimumHeight
      else { return nil }
      var free = [
        (max(area.minX, frame.minX + buttonsWidth), min(area.maxX, frame.maxX - cornerWidth))
      ]
      for other in windows.prefix(index).map(\.frame)
      where other.minY < frame.maxY && other.maxY >= frame.maxY {
        free = free.flatMap { [($0.0, min($0.1, other.minX)), (max($0.0, other.maxX), $0.1)] }
          .filter { $0.0 < $0.1 }
      }
      guard let best = free.max(by: { $0.1 - $0.0 < $1.1 - $1.0 }),
        best.1 - best.0 >= pet.width * 1.5
      else { return nil }
      return Ledge(
        id: window.id, y: frame.maxY, minX: best.0, maxX: best.1, isActive: window.isActive)
    }
  }
}
