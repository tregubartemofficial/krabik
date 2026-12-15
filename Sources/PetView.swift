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

  override var isFlipped: Bool { true }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override func draw(_ dirtyRect: NSRect) { paint(canvas) }

  override func mouseDown(with event: NSEvent) {
    dragged = false
    pet?.grab(at: NSEvent.mouseLocation)
  }

  override func mouseDragged(with event: NSEvent) {
    dragged = true
    pet?.drag(to: NSEvent.mouseLocation)
  }

  override func mouseUp(with event: NSEvent) {
    if dragged {
      pet?.release()
    } else {
      pet?.click(count: event.clickCount)
    }
  }
}
