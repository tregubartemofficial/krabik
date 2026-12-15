import Foundation
import ServiceManagement

enum LoginItem {
  static var isOn: Bool { SMAppService.mainApp.status == .enabled }

  static func set(_ on: Bool) {
    do {
      if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
    } catch { NSLog("Claude Pet login item: \(error.localizedDescription)") }
  }
}
