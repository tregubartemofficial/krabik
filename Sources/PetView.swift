import Cocoa

final class PetView: NSView {
  var scene = Scene() {
    didSet {
      let next = render(scene)
      if next != canvas {
        canvas = next
        needsDisplay = true
      }
    }
  }
  private var canvas = Canvas()
  weak var pet: Pet?
  private var dragged = false
  private var pressed = NSPoint.zero
  /// The hand shakes during quick clicks: a shorter way than this is still a click.
  private static let dragDistance: CGFloat = 4

  override var isFlipped: Bool { true }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

  /// The part that is behind a window, in the coordinates of this view.
  var cover: NSRect? { didSet { if cover != oldValue { needsDisplay = true } } }

  func flip(_ rect: NSRect, origin: NSPoint) -> NSRect {
    guard rect != .infinite else { return bounds }
    return NSRect(
      x: rect.minX - origin.x, y: bounds.height - (rect.maxY - origin.y),
      width: rect.width, height: rect.height
    ).intersection(bounds)
  }

  override func draw(_ dirtyRect: NSRect) {
    if let cover, !cover.isEmpty {
      let visible = NSBezierPath(rect: bounds)
      visible.appendRect(cover)
      visible.windingRule = .evenOdd
      visible.addClip()
    }
    paint(canvas)
  }

  override func rightMouseDown(with event: NSEvent) {
    guard let pet else { return }
    let menu = NSMenu()
    pet.toyItems().forEach(menu.addItem)
    NSMenu.popUpContextMenu(menu, with: event, for: self)
  }

  // MARK: VoiceOver

  override func isAccessibilityElement() -> Bool { true }
  override func accessibilityRole() -> NSAccessibility.Role? { .button }
  override func accessibilityLabel() -> String? { "Krabik, the pet" }
  override func accessibilityValue() -> Any? { pet?.doing }
  override func accessibilityHelp() -> String? { "Opens the chat" }
  override func accessibilityPerformPress() -> Bool {
    guard let onOpen = pet?.onOpen else { return false }
    onOpen()
    return true
  }
  override func accessibilityCustomActions() -> [NSAccessibilityCustomAction]? {
    ["Dance", "Wave", "Nap"].map { move in
      NSAccessibilityCustomAction(name: move) { [weak self] in
        self?.pet?.perform(move)
        return true
      }
    }
  }

  // MARK: Things dropped on the pet

  override init(frame: NSRect) {
    super.init(frame: frame)
    registerForDraggedTypes([.fileURL, .png, .tiff, .string])
  }

  required init?(coder: NSCoder) { fatalError("not used") }

  override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
    guard pet?.onDrop != nil, sender.draggingSourceOperationMask.contains(.copy) else { return [] }
    pet?.isCatching = true
    return .copy
  }

  override func draggingExited(_ sender: NSDraggingInfo?) { pet?.isCatching = false }
  override func draggingEnded(_ sender: NSDraggingInfo) { pet?.isCatching = false }

  override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
    pet?.isCatching = false
    return pet?.onDrop?(sender.draggingPasteboard) ?? false
  }

  override func mouseDown(with event: NSEvent) {
    dragged = false
    pressed = NSEvent.mouseLocation
    pet?.grab(at: pressed)
  }

  override func mouseDragged(with event: NSEvent) {
    let point = NSEvent.mouseLocation
    guard dragged || hypot(point.x - pressed.x, point.y - pressed.y) >= PetView.dragDistance else { return }
    dragged = true
    pet?.drag(to: point)
  }

  override func mouseUp(with event: NSEvent) {
    if dragged {
      pet?.release()
    } else {
      pet?.click(count: event.clickCount)
    }
  }
}
