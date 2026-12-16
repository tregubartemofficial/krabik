import Carbon.HIToolbox
import Cocoa

/// The app has no menu bar, so its windows handle the usual editing keys themselves.
enum EditKeys {
  static func handle(_ event: NSEvent, from window: NSWindow) -> Bool {
    let flags = event.modifierFlags.intersection([.command, .shift, .option, .control])
    guard flags == .command else { return false }
    let action: Selector
    switch Int(event.keyCode) {
    case kVK_ANSI_A: action = #selector(NSText.selectAll(_:))
    case kVK_ANSI_C: action = #selector(NSText.copy(_:))
    case kVK_ANSI_V: action = #selector(NSText.paste(_:))
    case kVK_ANSI_X: action = #selector(NSText.cut(_:))
    default: return false
    }
    return NSApp.sendAction(action, to: nil, from: window)
  }
}

final class ReaderWindow: NSWindow {
  override func performKeyEquivalent(with event: NSEvent) -> Bool {
    if EditKeys.handle(event, from: self) { return true }
    let flags = event.modifierFlags.intersection([.command, .shift, .option, .control])
    if flags == .command, Int(event.keyCode) == kVK_ANSI_W {
      performClose(nil)
      return true
    }
    return super.performKeyEquivalent(with: event)
  }

  override func cancelOperation(_ sender: Any?) { performClose(sender) }
}

/// A long answer in a normal window: it can be resized, selected and copied, and it stays open.
final class Reader: NSObject {
  private static let padding: CGFloat = 18

  let window: ReaderWindow
  private let text = NSTextView()
  private let copyButton = NSButton(title: "Copy all", target: nil, action: nil)

  override init() {
    window = ReaderWindow(
      contentRect: NSRect(x: 0, y: 0, width: 560, height: 480),
      styleMask: [.titled, .closable, .resizable, .miniaturizable], backing: .buffered,
      defer: false)
    super.init()
    window.title = "Claude Pet"
    window.isReleasedWhenClosed = false
    window.minSize = NSSize(width: 320, height: 220)
    window.appearance = NSAppearance(named: .aqua)
    window.backgroundColor = palette["C"]!

    let content = NSView(frame: window.contentLayoutRect)
    let scroll = NSScrollView(
      frame: NSRect(x: 0, y: 48, width: content.bounds.width, height: content.bounds.height - 48))
    scroll.autoresizingMask = [.width, .height]
    scroll.drawsBackground = false
    scroll.hasVerticalScroller = true
    text.frame = NSRect(origin: .zero, size: scroll.contentSize)
    text.autoresizingMask = [.width]
    text.isVerticallyResizable = true
    text.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)
    text.textContainer?.widthTracksTextView = true
    text.textContainerInset = NSSize(width: Reader.padding, height: Reader.padding)
    text.isEditable = false
    text.drawsBackground = false
    text.linkTextAttributes = RichText.linkAttributes
    scroll.documentView = text
    copyButton.target = self
    copyButton.action = #selector(copyAll)
    copyButton.sizeToFit()
    copyButton.frame.origin = NSPoint(
      x: content.bounds.width - copyButton.frame.width - Reader.padding, y: 12)
    copyButton.autoresizingMask = [.minXMargin]
    content.addSubview(scroll)
    content.addSubview(copyButton)
    window.contentView = content
  }

  func fill(_ answer: NSAttributedString) {
    text.textStorage?.setAttributedString(answer)
    text.scrollToBeginningOfDocument(nil)
    copyButton.title = "Copy all"
  }

  func show(_ answer: NSAttributedString) {
    fill(answer)
    if !window.isVisible { window.center() }
    NSApp.activate(ignoringOtherApps: true)
    window.makeKeyAndOrderFront(nil)
    window.makeFirstResponder(text)
  }

  @objc private func copyAll() {
    Clipboard.write(text.string)
    copyButton.title = "Copied"
  }
}
