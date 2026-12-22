import CoreAudio
import Foundation

/// Notices the moment when the sound of the Mac moves to headphones. Needs no permission.
struct Headphones {
  struct Output: Equatable {
    var name = ""
    var transport: UInt32 = 0
    /// Where the built-in output goes: speakers or the headphone jack.
    var source: UInt32 = 0
    var terminals: [UInt32] = []

    private static let jack: UInt32 = 0x6864_706E  // "hdpn"
    /// The second and third are the USB codes of headphones and of a headset.
    private static let worn: Set<UInt32> = [kAudioStreamTerminalTypeHeadphones, 0x0302, 0x0402]
    private static let speakers = ["speaker", "soundbar", "homepod", "soundlink", "boom"]

    /// Bluetooth does not say what the device is, so there everything without the name
    /// of a speaker counts as headphones.
    var isHeadphones: Bool {
      let name = name.lowercased()
      if Output.speakers.contains(where: name.contains) { return false }
      if source == Output.jack || !Output.worn.isDisjoint(with: terminals) { return true }
      if name.contains("headphone") || name.contains("headset") { return true }
      return [kAudioDeviceTransportTypeBluetooth, kAudioDeviceTransportTypeBluetoothLE]
        .contains(transport)
    }
  }

  private var isOn: Bool?
  private var last: Bool?

  /// Call it once a second. Returns true once for each connection. What is connected at the
  /// start is not news, and a change counts only when it is seen twice in a row.
  mutating func isJustConnected(_ now: Bool) -> Bool {
    defer { last = now }
    guard last == now, isOn != now else { return false }
    defer { isOn = now }
    return now && isOn != nil
  }

  static func areConnected() -> Bool { output()?.isHeadphones ?? false }

  private static func output() -> Output? {
    let system = AudioObjectID(kAudioObjectSystemObject)
    guard let device = read(system, kAudioHardwarePropertyDefaultOutputDevice).first, device != 0
    else { return nil }
    let streams = read(device, kAudioDevicePropertyStreams, kAudioObjectPropertyScopeOutput)
    return Output(
      name: name(device),
      transport: read(device, kAudioDevicePropertyTransportType).first ?? 0,
      source: read(device, kAudioDevicePropertyDataSource, kAudioObjectPropertyScopeOutput).first
        ?? 0,
      terminals: streams.flatMap { read($0, kAudioStreamPropertyTerminalType) })
  }

  /// All the properties used here are lists of 32-bit numbers.
  private static func read(
    _ id: AudioObjectID, _ selector: AudioObjectPropertySelector,
    _ scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal
  ) -> [UInt32] {
    var address = AudioObjectPropertyAddress(
      mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
    let width = MemoryLayout<UInt32>.size
    var size: UInt32 = 0
    guard AudioObjectGetPropertyDataSize(id, &address, 0, nil, &size) == noErr, size > 0
    else { return [] }
    var values = [UInt32](repeating: 0, count: Int(size) / width)
    guard AudioObjectGetPropertyData(id, &address, 0, nil, &size, &values) == noErr
    else { return [] }
    return Array(values.prefix(Int(size) / width))
  }

  private static func name(_ id: AudioObjectID) -> String {
    var address = AudioObjectPropertyAddress(
      mSelector: kAudioObjectPropertyName, mScope: kAudioObjectPropertyScopeGlobal,
      mElement: kAudioObjectPropertyElementMain)
    var value: Unmanaged<CFString>?
    var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
    guard AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value) == noErr
    else { return "" }
    return value?.takeRetainedValue() as String? ?? ""
  }
}

extension Pet {
  /// Puts on headphones together with the user, unless the pet is busy with something important.
  func joinListening() {
    guard !isStill, Moment.headphones.isOn, !dragging, !napping, game == nil, cactus == nil, toy?.isHeld != true,
      mood == nil, energy != .empty, roaming.hide == nil, roaming.leap == nil,
      moment?.group != .code
    else { return }
    // With the type, because there is an activity with this name too.
    start(Moment.headphones)
  }
}
