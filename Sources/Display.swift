import Cocoa

/// The monitors as the pet sees them, in the coordinates of NSScreen.
struct Display {
  var frame: NSRect
  /// Without the menu bar and the Dock.
  var visible: NSRect

  /// Tests set this, so they do not depend on the monitors of the Mac they run on.
  static var fixed: [Display]?

  static var all: [Display] { fixed ?? NSScreen.screens.map(Display.init) }

  /// The one with the keyboard focus, where the pet starts.
  static var main: Display { fixed?[0] ?? Display(NSScreen.main ?? NSScreen.screens[0]) }

  static func at(_ point: NSPoint) -> Display? { all.first { $0.frame.contains(point) } }
}

extension Display {
  init(_ screen: NSScreen) { self.init(frame: screen.frame, visible: screen.visibleFrame) }
}
