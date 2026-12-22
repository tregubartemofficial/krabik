import Cocoa

// What the Claude Code chats do right now, in a small sign above the pet.

enum ChatStatus: String, CaseIterable {
  case hover = "When the cursor is on the pet"
  case several = "When two or more work"
  case always = "When any works"
  case never = "Never"

  /// `sessions` come sorted: the ones that wait for the user are first.
  func pick(_ sessions: [ClaudeSession]) -> [ClaudeSession] {
    let active = sessions.filter { $0.state == .waiting || $0.state == .working }
    switch self {
    case .several: return active.count > 1 ? active : []
    case .always, .hover: return active
    case .never: return []
    }
  }
}

final class StatusStrip {
  static let maxRows = 4

  let panel: NSPanel
  /// The same shape as the speech bubble, with the tail that points at the pet.
  let bubble = BubbleView()
  let view = StatusView()
  private let pet: Pet
  /// Steps, 30 a second. The cursor often only passes over the pet, so the sign waits a little.
  static let hoverSteps = 8
  /// Enough to bring the cursor from the pet to a line of the sign.
  static let lingerSteps = 20
  private var hovered = 0
  private var linger = 0
  private var titles: [String: (text: String, at: Double)] = [:]

  init(pet: Pet) {
    self.pet = pet
    panel = NSPanel(
      contentRect: NSRect(x: 0, y: 0, width: 100, height: 20),
      styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    panel.title = "Claude Code chats"
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = false
    panel.level = .floating
    panel.hidesOnDeactivate = false
    panel.collectionBehavior = NSWindow.onEveryDesktop
    panel.contentView = bubble
    bubble.addSubview(view)
  }

  func show(_ sessions: [ClaudeSession], now: Double = Date().timeIntervalSince1970) {
    let rows = sessions.prefix(StatusStrip.maxRows).map { session -> StatusView.Row in
      let project = session.last.project.isEmpty ? "Chat" : session.last.project
      let isAlone = sessions.filter { $0.last.project == session.last.project }.count == 1
      let name = isAlone ? project : "\(project), \(title(of: session, now: now))"
      return StatusView.Row(
        text: "\(StatusStrip.shortened(name)): \(session.status(at: now))",
        isWaiting: session.state == .waiting, open: { ClaudeWindow.show(session.last) })
    }
    let more = sessions.count - rows.count
    view.set(rows, more: more > 0 ? "and \(more) more" : nil)
    let size = NSSize(width: view.fitting.width, height: view.fitting.height + BubbleView.tail)
    if panel.frame.size != size {
      panel.setContentSize(size)
      view.frame = NSRect(origin: NSPoint(x: 0, y: BubbleView.tail), size: view.fitting)
      bubble.tailX = size.width / 2
      bubble.needsDisplay = true
    }
  }

  static func shortened(_ name: String) -> String {
    name.count > 34 ? name.prefix(33) + "…" : name
  }

  /// Titles are read from the transcript, so not every second.
  private func title(of session: ClaudeSession, now: Double) -> String {
    let id = session.last.session
    if let known = titles[id], now - known.at < 60 { return known.text }
    let text = session.title
    titles = titles.filter { now - $0.value.at < 3600 }
    titles[id] = (text, now)
    return text
  }

  /// Every step: the sign follows the pet, and gives way to the bubble and to everything in the air.
  /// With `onHover` it is there only while the cursor is on the pet or on the sign itself.
  func place(isAllowed: Bool, onHover: Bool = false) {
    let isCalled = followCursor()
    let isCalm =
      !pet.dragging && pet.cactus == nil && pet.roaming.leap == nil && pet.roaming.hide == nil
      && pet.y <= pet.floor + 0.5
    guard isAllowed, isCalled || !onHover, isCalm, !view.rows.isEmpty, pet.window.isVisible else {
      if panel.isVisible { panel.orderOut(nil) }
      return
    }
    let area = pet.area
    let size = panel.frame.size
    let center = pet.x + pet.width / 2
    let x = max(area.minX + 6, min(area.maxX - size.width - 6, center - size.width / 2))
    let above = pet.y + 24 * pixel
    let isBelow = above + size.height > area.maxY
    let y = isBelow ? pet.y - 4 * pixel - size.height : above
    let origin = NSPoint(x: x.rounded(), y: y.rounded())
    bubble.isBelow = isBelow
    bubble.tailX = max(24, min(size.width - 24, center - origin.x))
    if panel.frame.origin != origin { panel.setFrameOrigin(origin) }
    if !panel.isVisible { panel.orderFrontRegardless() }
  }

  /// Whether the cursor asks for the sign.
  private func followCursor() -> Bool {
    let body = NSRect(x: pet.x, y: pet.y, width: pet.width, height: pet.height)
    hovered = body.contains(pet.cursor) ? hovered + 1 : 0
    let isOnSign = panel.isVisible && panel.frame.contains(pet.cursor)
    if hovered >= StatusStrip.hoverSteps || isOnSign {
      linger = StatusStrip.lingerSteps
    } else if linger > 0 {
      linger -= 1
    }
    return linger > 0
  }
}

final class StatusView: NSView {
  struct Row {
    let text: String
    let isWaiting: Bool
    let open: () -> Void
  }

  static let rowHeight: CGFloat = 18
  static let font = NSFont.monospacedSystemFont(ofSize: 11, weight: .medium)
  private static let padding = NSSize(width: 14, height: 10)
  private static let textLeft: CGFloat = 12

  private(set) var rows: [Row] = []
  private var more: String?
  private var buttons: [RowButton] = []
  private(set) var fitting = NSSize(width: 1, height: 1)

  private var lines: [String] { rows.map(\.text) + [more].compactMap { $0 } }

  func set(_ rows: [Row], more: String?) {
    let old = lines + self.rows.map { "\($0.isWaiting)" }
    self.rows = rows
    self.more = more
    guard old != lines + rows.map({ "\($0.isWaiting)" }) || buttons.count != rows.count else { return }
    let widths = lines.map {
      ceil(NSAttributedString(string: $0, attributes: [.font: StatusView.font]).size().width)
    }
    fitting = NSSize(
      width: (widths.max() ?? 0) + StatusView.textLeft + 2 * StatusView.padding.width,
      height: CGFloat(max(1, lines.count)) * StatusView.rowHeight + 2 * StatusView.padding.height)
    while buttons.count > rows.count { buttons.removeLast().removeFromSuperview() }
    while buttons.count < rows.count {
      let button = RowButton(title: "", target: self, action: #selector(open(_:)))
      button.tag = buttons.count
      button.isTransparent = true
      addSubview(button)
      buttons.append(button)
    }
    for (index, button) in buttons.enumerated() {
      button.frame = NSRect(
        x: 0, y: rowY(index), width: fitting.width, height: StatusView.rowHeight)
      button.setAccessibilityLabel(rows[index].text)
      button.setAccessibilityHelp("Opens this chat")
    }
    needsDisplay = true
  }

  private func rowY(_ index: Int) -> CGFloat {
    fitting.height - StatusView.padding.height - CGFloat(index + 1) * StatusView.rowHeight
  }

  @objc private func open(_ sender: NSButton) {
    if rows.indices.contains(sender.tag) { rows[sender.tag].open() }
  }

  override func draw(_ dirtyRect: NSRect) {
    for (index, line) in lines.enumerated() {
      let y = rowY(index)
      if rows.indices.contains(index) {
        // Not only the color tells them apart: the mark of a waiting chat is a tall one.
        let isWaiting = rows[index].isWaiting
        palette[isWaiting ? "R" : "Z"]!.setFill()
        let size = isWaiting ? NSSize(width: 4, height: 12) : NSSize(width: 6, height: 6)
        NSRect(
          x: StatusView.padding.width + (6 - size.width) / 2,
          y: y + (StatusView.rowHeight - size.height) / 2, width: size.width, height: size.height
        ).fill()
      }
      let text = NSAttributedString(
        string: line, attributes: [.font: StatusView.font, .foregroundColor: palette["E"]!])
      text.draw(
        at: NSPoint(
          x: StatusView.padding.width + StatusView.textLeft,
          y: y + (StatusView.rowHeight - text.size().height) / 2))
    }
  }
}

private final class RowButton: NSButton {
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }
}
