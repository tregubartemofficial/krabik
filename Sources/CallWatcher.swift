import CoreAudio
import CoreMediaIO
import Foundation

enum CallWatcher {
  private static let callApps = ["com.apple.FaceTime", "com.apple.avconferenced"]
  private static let ignoredPrefixes = ["com.apple.", "com.microsoft.VSCode"]

  static func isInCall() -> Bool { isCameraRunning() || !microphoneApps().isEmpty }

  static func microphoneApps() -> [String] {
    processes().filter { flag($0, kAudioProcessPropertyIsRunningInput) }
      .map(bundleID)
      .filter { id in
        callApps.contains(id) || !ignoredPrefixes.contains { id.hasPrefix($0) }
      }
  }

  private static func address(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
    AudioObjectPropertyAddress(
      mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal,
      mElement: kAudioObjectPropertyElementMain)
  }

  private static func processes() -> [AudioObjectID] {
    var address = address(kAudioHardwarePropertyProcessObjectList)
    let system = AudioObjectID(kAudioObjectSystemObject)
    var size: UInt32 = 0
    guard AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr, size > 0
    else { return [] }
    var ids = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
    guard AudioObjectGetPropertyData(system, &address, 0, nil, &size, &ids) == noErr
    else { return [] }
    return Array(ids.prefix(Int(size) / MemoryLayout<AudioObjectID>.size))
  }

  private static func flag(_ id: AudioObjectID, _ selector: AudioObjectPropertySelector) -> Bool {
    var address = address(selector)
    var value: UInt32 = 0
    var size = UInt32(MemoryLayout<UInt32>.size)
    return AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value) == noErr && value != 0
  }

  private static func bundleID(_ id: AudioObjectID) -> String {
    var address = address(kAudioProcessPropertyBundleID)
    var value: Unmanaged<CFString>?
    var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
    guard AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value) == noErr
    else { return "unknown" }
    return value?.takeRetainedValue() as String? ?? "unknown"
  }

  static func isCameraRunning() -> Bool {
    var address = CMIOObjectPropertyAddress(
      mSelector: CMIOObjectPropertySelector(kCMIOHardwarePropertyDevices),
      mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal),
      mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementMain))
    let system = CMIOObjectID(kCMIOObjectSystemObject)
    var size: UInt32 = 0
    guard CMIOObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr, size > 0
    else { return false }
    var used: UInt32 = 0
    var ids = [CMIOObjectID](repeating: 0, count: Int(size) / MemoryLayout<CMIOObjectID>.size)
    guard CMIOObjectGetPropertyData(system, &address, 0, nil, size, &used, &ids) == noErr
    else { return false }
    address.mSelector = CMIOObjectPropertySelector(kCMIODevicePropertyDeviceIsRunningSomewhere)
    return ids.contains { id in
      var running: UInt32 = 0
      let width = UInt32(MemoryLayout<UInt32>.size)
      return CMIOObjectGetPropertyData(id, &address, 0, nil, width, &used, &running) == noErr
        && running != 0
    }
  }
}
