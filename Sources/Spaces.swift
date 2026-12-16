import AppKit

extension NSWindow {
  static let onEveryDesktop: CollectionBehavior = [
    .canJoinAllSpaces, .fullScreenAuxiliary, .stationary,
  ]

  /// macOS sometimes leaves a window on one desktop although it asks for all of them.
  /// Only a real change of the behavior brings it back: the same value again is ignored,
  /// and so is a change that is undone in the same turn of the run loop.
  func rejoinDesktops() {
    guard isVisible, !isOnActiveSpace, collectionBehavior.contains(.canJoinAllSpaces) else { return }
    collectionBehavior = [.moveToActiveSpace]
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
      self?.collectionBehavior = NSWindow.onEveryDesktop
    }
  }
}
