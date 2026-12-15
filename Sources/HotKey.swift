import Carbon.HIToolbox
import Cocoa

final class HotKey {
  private var ref: EventHotKeyRef?
  private var handler: EventHandlerRef?
  private let action: () -> Void
  private let number: UInt32

  init?(_ shortcut: Shortcut, number: UInt32, action: @escaping () -> Void) {
    self.action = action
    self.number = number
    var spec = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    InstallEventHandler(
      GetApplicationEventTarget(),
      { _, event, context in
        let hotKey = Unmanaged<HotKey>.fromOpaque(context!).takeUnretainedValue()
        var pressed = EventHotKeyID()
        GetEventParameter(
          event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
          MemoryLayout<EventHotKeyID>.size, nil, &pressed)
        guard pressed.id == hotKey.number else { return OSStatus(eventNotHandledErr) }
        hotKey.action()
        return noErr
      }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), &handler)
    let id = EventHotKeyID(signature: 0x5045_5421, id: number)
    let status = RegisterEventHotKey(
      UInt32(shortcut.key), UInt32(shortcut.modifiers), id, GetApplicationEventTarget(), 0, &ref)
    if status != noErr { return nil }
  }

  deinit {
    if let ref { UnregisterEventHotKey(ref) }
    if let handler { RemoveEventHandler(handler) }
  }
}
