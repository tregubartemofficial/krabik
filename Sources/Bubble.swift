import Cocoa

final class BubbleView: NSView {
  static let unit: CGFloat = 3
  static let tail: CGFloat = 12
  var tailX: CGFloat = 150 { didSet { if tailX != oldValue { needsDisplay = true } } }

  /// The bubble hangs under the pet, with the tail at the top.
  var isBelow = false {
    didSet {
      guard isBelow != oldValue else { return }
      // Moves the content down by the height of the tail.
      setBoundsOrigin(NSPoint(x: 0, y: isBelow ? BubbleView.tail : 0))
      needsDisplay = true
    }
  }

  override func draw(_ dirtyRect: NSRect) {
    if isBelow {
      let flip = NSAffineTransform()
      flip.translateX(by: 0, yBy: bounds.height + BubbleView.tail)
      flip.scaleX(by: 1, yBy: -1)
      flip.concat()
    }
    let u = BubbleView.unit
    let box = NSRect(
      x: 0, y: BubbleView.tail, width: bounds.width, height: bounds.height - BubbleView.tail)
    func steps(_ r: NSRect) {
      r.insetBy(dx: 2 * u, dy: 0).fill()
      r.insetBy(dx: u, dy: u).fill()
      r.insetBy(dx: 0, dy: 2 * u).fill()
    }
    let center = (tailX / u).rounded() * u
    palette["E"]!.setFill()
    steps(box)
    for (i, half) in [3, 2, 1].enumerated() {
      let w = CGFloat(half) * 2 * u
      NSRect(x: center - w / 2 - u, y: box.minY - CGFloat(i + 1) * u, width: w + 2 * u, height: u)
        .fill()
    }
    NSRect(x: center - u, y: 0, width: 2 * u, height: u).fill()
    palette["C"]!.setFill()
    steps(box.insetBy(dx: u, dy: u))
    for (i, half) in [3, 2, 1].enumerated() {
      let w = CGFloat(half) * 2 * u
      NSRect(x: center - w / 2, y: box.minY - CGFloat(i + 1) * u, width: w, height: u).fill()
    }
    NSRect(x: center - 3 * u, y: box.minY, width: 6 * u, height: u).fill()
  }
}

final class BubblePanel: NSPanel {
  override var canBecomeKey: Bool { true }

  override func performKeyEquivalent(with event: NSEvent) -> Bool {
    EditKeys.handle(event, from: self) || super.performKeyEquivalent(with: event)
  }
}

enum RichText {
  static let font = NSFont.monospacedSystemFont(ofSize: 12, weight: .medium)
  static let linkAttributes: [NSAttributedString.Key: Any] = [
    .foregroundColor: palette["R"]!, .underlineStyle: NSUnderlineStyle.single.rawValue,
    .cursor: NSCursor.pointingHand,
  ]
  private static let pattern = try! NSRegularExpression(
    pattern: #"\[([^\]\n]+)\]\((https?://[^\s)]+)\)|https?://[^\s<>"\])]+"#)

  static func shortName(_ url: URL) -> String {
    var host = url.host ?? url.absoluteString
    if host.hasPrefix("www.") { host.removeFirst(4) }
    let name = host + (url.path == "/" ? "" : url.path)
    return name.count > 32 ? host : name
  }

  static func plain(_ text: String) -> NSAttributedString {
    NSAttributedString(
      string: text, attributes: [.font: font, .foregroundColor: palette["E"]!])
  }

  static func make(_ text: String) -> NSAttributedString {
    let plain: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: palette["E"]!]
    let result = NSMutableAttributedString()
    let source = text as NSString
    var position = 0
    for match in pattern.matches(in: text, range: NSRange(location: 0, length: source.length)) {
      let isNamed = match.range(at: 2).location != NSNotFound
      var address = source.substring(with: isNamed ? match.range(at: 2) : match.range)
      var end = NSMaxRange(match.range)
      while !isNamed, let last = address.last, ".,;:!?'".contains(last) {
        address.removeLast()
        end -= 1
      }
      guard let url = URL(string: address), url.host != nil else { continue }
      let before = NSRange(location: position, length: match.range.location - position)
      result.append(NSAttributedString(string: source.substring(with: before), attributes: plain))
      let title = isNamed ? source.substring(with: match.range(at: 1)) : shortName(url)
      result.append(
        NSAttributedString(
          string: title,
          attributes: [.font: font, .link: url, .toolTip: url.absoluteString]))
      position = end
    }
    result.append(NSAttributedString(string: source.substring(from: position), attributes: plain))
    return result
  }
}

final class ReplyView: NSTextView {
  var onKey: ((NSEvent) -> Void)?
  override func keyDown(with event: NSEvent) { onKey?(event) }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

final class PixelButton: NSButton {
  var isPrimary = true { didSet { needsDisplay = true } }
  var isReady = true { didSet { if isReady != oldValue { needsDisplay = true } } }
  override func isAccessibilityEnabled() -> Bool { isReady }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }

  static let titleFont = NSFont.monospacedSystemFont(ofSize: 12, weight: .bold)
  var titleWidth: CGFloat {
    ceil(NSAttributedString(string: title, attributes: [.font: PixelButton.titleFont]).size().width)
  }

  override func draw(_ dirtyRect: NSRect) {
    let u = BubbleView.unit
    let fill = isPrimary ? palette[isHighlighted ? "R" : "O"]! : Chat.fieldColor
    fill.setFill()
    bounds.insetBy(dx: u, dy: 0).fill()
    bounds.insetBy(dx: 0, dy: u).fill()
    let text = NSAttributedString(
      string: title,
      attributes: [
        .font: PixelButton.titleFont,
        .foregroundColor: palette["E"]!.withAlphaComponent(isReady ? 1 : 0.35),
      ])
    let size = text.size()
    text.draw(at: NSPoint(x: (bounds.width - size.width) / 2, y: (bounds.height - size.height) / 2))
  }
}
