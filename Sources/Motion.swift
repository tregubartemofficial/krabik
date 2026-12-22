import Cocoa

/// How much the pet moves by itself.
enum Motion: String, CaseIterable {
  case system = "Like macOS"
  case full = "Full"
  case reduced = "Reduced"

  /// "Reduce motion" in System Settings → Accessibility → Motion.
  func isReduced(
    system: Bool = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
  ) -> Bool {
    self == .reduced || (self == .system && system)
  }
}

/// Reads news and answers aloud. The bubble does not take the keyboard focus, so VoiceOver would
/// not notice it.
enum Speech {
  static func say(_ text: String, isUrgent: Bool = false) {
    guard NSWorkspace.shared.isVoiceOverEnabled, !text.isEmpty else { return }
    let priority: NSAccessibilityPriorityLevel = isUrgent ? .high : .medium
    NSAccessibility.post(
      element: NSApp as Any, notification: .announcementRequested,
      userInfo: [.announcement: text, .priority: priority.rawValue])
  }
}
