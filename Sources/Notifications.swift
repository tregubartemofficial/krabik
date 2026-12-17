import Cocoa
import UserNotifications

final class Notifications: NSObject, UNUserNotificationCenterDelegate {
  private let center = UNUserNotificationCenter.current()
  private(set) var isAllowed = false

  private(set) var isDenied = false

  func start() {
    center.delegate = self
    refresh()
  }

  /// macOS shows its question only once. After a "no" only System Settings can change it.
  func ask(isQuiet: Bool = false) {
    if isDenied && !isQuiet {
      let page = "x-apple.systempreferences:com.apple.Notifications-Settings.extension"
      NSWorkspace.shared.open(URL(string: page)!)
      return
    }
    center.requestAuthorization(options: [.alert, .sound]) { [weak self] allowed, _ in
      DispatchQueue.main.async { self?.isAllowed = allowed }
    }
  }

  func refresh() {
    center.getNotificationSettings { [weak self] settings in
      let allowed = settings.authorizationStatus == .authorized && settings.alertSetting == .enabled
      let denied = settings.authorizationStatus == .denied
      DispatchQueue.main.async {
        self?.isAllowed = allowed
        self?.isDenied = denied
      }
    }
  }

  func send(_ event: ClaudeEvent) {
    guard let data = try? JSONEncoder().encode(event) else { return }
    let content = UNMutableNotificationContent()
    content.title = "Claude Code: \(event.project)"
    content.body = event.summary ?? "Done"
    content.threadIdentifier = event.session
    content.userInfo = ["event": data]
    if Settings.sounds {
      content.sound = Notifications.sound(Settings.soundName)
    }
    center.add(UNNotificationRequest(identifier: event.session, content: content, trigger: nil))
  }

  /// Notifications only find sounds in the app or in ~/Library/Sounds. The sounds of macOS belong to
  /// Apple, so they are not shipped with the app: the chosen one is copied on this Mac.
  private static func sound(_ name: String) -> UNNotificationSound {
    let files = FileManager.default
    let folder = files.homeDirectoryForCurrentUser.appendingPathComponent("Library/Sounds")
    let copy = folder.appendingPathComponent("Krabik-\(name).aiff")
    if !files.fileExists(atPath: copy.path) {
      try? files.createDirectory(at: folder, withIntermediateDirectories: true)
      try? files.copyItem(
        at: URL(fileURLWithPath: "/System/Library/Sounds/\(name).aiff"), to: copy)
    }
    guard files.fileExists(atPath: copy.path) else { return .default }
    return UNNotificationSound(named: UNNotificationSoundName(copy.lastPathComponent))
  }

  static func summary(of message: String) -> String {
    let line =
      message.split(separator: "\n").lazy.map { $0.trimmingCharacters(in: .whitespaces) }
      .first { !$0.isEmpty && !$0.hasPrefix("```") } ?? "Done"
    let plain =
      line
      .replacingOccurrences(of: #"^(#+|[-*>])\s+"#, with: "", options: .regularExpression)
      .replacingOccurrences(
        of: #"\[([^\]]+)\]\([^)]*\)"#, with: "$1", options: .regularExpression)
      .replacingOccurrences(of: #"\*\*|`"#, with: "", options: .regularExpression)
    return plain.count > 150 ? plain.prefix(150) + "..." : plain
  }

  func userNotificationCenter(
    _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
    withCompletionHandler done: @escaping (UNNotificationPresentationOptions) -> Void
  ) { done([.banner, .list, .sound]) }

  func userNotificationCenter(
    _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
    withCompletionHandler done: @escaping () -> Void
  ) {
    let data = response.notification.request.content.userInfo["event"] as? Data
    let isDismissed = response.actionIdentifier == UNNotificationDismissActionIdentifier
    if !isDismissed, let data, let event = try? JSONDecoder().decode(ClaudeEvent.self, from: data) {
      DispatchQueue.main.async { ClaudeWindow.show(event) }
    }
    done()
  }
}
