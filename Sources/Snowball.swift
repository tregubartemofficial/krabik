import Cocoa

// The snowball that the pet throws. It flies in its own small window, because the window of the
// pet ends long before the ground does. It always hits something: the ground, where it leaves
// a little pile that melts, or the edge of the screen, where it sticks and slides down.

/// When the ball leaves the hand, in ticks of the scene.
let snowballThrown = 84

let snowballArt = [".XXX.", "XXXXX", "XXXXI", "XXXII", ".III."]

/// From a first handful of snow to the finished ball.
func snowballArt(at t: Int) -> [String] {
  switch t {
  case ..<20: return ["XX", "XI"]
  case ..<45: return ["XXX", "XXI", "XII"]
  default: return snowballArt
  }
}

final class Snowball {
  enum Phase: Equatable {
    case flying, onGround
    /// `inward` points from the edge to the middle of the screen: 1 or -1.
    case onEdge(inward: Int)
  }

  struct Bit {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    var life: Int
  }

  static let gravity: CGFloat = 0.6
  /// Cells around the middle of the window. No bit of snow flies further.
  static let reach = 19
  static let radius: CGFloat = 2.5
  static let pileTicks = 130
  static let smearTicks = 80

  let window: NSWindow
  private let view: SnowballView
  private let area: NSRect
  /// The middle of the ball, later the place that it hit.
  private(set) var x: CGFloat
  private(set) var y: CGFloat
  private var vx: CGFloat
  private var vy: CGFloat
  private var shown: NSPoint
  private(set) var phase = Phase.flying
  private(set) var age = 0
  private var bits: [Bit] = []
  private let cell = pixel

  var isMoving: Bool { phase == .flying || !bits.isEmpty }
  var isGone: Bool {
    switch phase {
    case .flying: return false
    case .onGround: return age >= Snowball.pileTicks
    case .onEdge: return age >= Snowball.smearTicks
    }
  }

  init(at point: NSPoint, vx: CGFloat, vy: CGFloat, in area: NSRect) {
    x = point.x
    y = point.y
    shown = point
    self.vx = vx
    self.vy = vy
    self.area = area
    view = SnowballView(cell: pixel)
    let side = CGFloat(Snowball.reach * 2 + 1) * pixel
    window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: side, height: side),
      styleMask: .borderless, backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.isOpaque = false
    window.backgroundColor = .clear
    window.hasShadow = false
    window.ignoresMouseEvents = true
    window.level = .floating
    window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
    window.contentView = view
    view.cells = cells()
    present(1)
  }

  func step() {
    shown = NSPoint(x: x, y: y)
    if phase == .flying { fly() } else { settle() }
    view.cells = cells()
  }

  private func fly() {
    vy -= Snowball.gravity
    x += vx
    y += vy
    let radius = Snowball.radius * cell
    if y - radius <= area.minY {
      y = area.minY
      x = max(area.minX + radius, min(area.maxX - radius, x))
      hit(.onGround)
    } else if x - radius <= area.minX {
      x = area.minX
      hit(.onEdge(inward: 1))
    } else if x + radius >= area.maxX {
      x = area.maxX
      hit(.onEdge(inward: -1))
    }
  }

  private func hit(_ next: Phase) {
    phase = next
    // The splash starts exactly where the ball hit.
    shown = NSPoint(x: x, y: y)
    let onward: CGFloat = vx > 0 ? 0.15 : -0.15
    for _ in 0..<12 {
      let life = Int.random(in: 10...20)
      switch next {
      case .onEdge(let inward):
        bits.append(
          Bit(
            x: CGFloat(inward) * 2, y: .random(in: -2...2),
            vx: CGFloat(inward) * .random(in: 0.1...0.5), vy: .random(in: -0.2...0.5), life: life))
      default:
        bits.append(
          Bit(
            x: .random(in: -2...2), y: 1, vx: onward + .random(in: -0.4...0.4),
            vy: .random(in: 0.3...0.8), life: life))
      }
    }
  }

  private func settle() {
    age += 1
    bits = bits.compactMap { bit in
      var next = bit
      next.vy -= 0.06
      next.x += next.vx
      next.y += next.vy
      next.life -= 1
      let isLanded = phase == .onGround && next.y < 0
      return next.life > 0 && !isLanded ? next : nil
    }
  }

  // MARK: Drawing

  struct Cell: Hashable {
    var x: Int
    var y: Int
    var color: Character
  }

  /// In cells from the middle of the window, y goes up.
  func cells() -> [Cell] {
    var list: [Cell] = []
    switch phase {
    case .flying:
      for (row, line) in snowballArt.enumerated() {
        for (col, ch) in line.enumerated() where ch != "." {
          list.append(Cell(x: col - 2, y: 2 - row, color: ch))
        }
      }
    case .onGround:
      let left = 1 - Double(age) / Double(Snowball.pileTicks)
      for (row, width) in [4.0, 3, 1].enumerated() {
        let half = Int((width * left * 1.3 - Double(row) * (1 - left) * 2).rounded())
        guard half > 0 || (row == 0 && left > 0) else { break }
        let reach = min(Int(width), half)
        for col in -reach...reach {
          list.append(Cell(x: col, y: row, color: col == reach || row == 0 ? "I" : "X"))
        }
      }
    case .onEdge(let inward):
      // Holds for a moment, then slides down and gets thinner.
      let slide = max(0, age - 15) / 7
      let left = 1 - Double(max(0, age - 15)) / Double(Snowball.smearTicks - 15)
      for (row, depth) in [1, 2, 3, 3, 2, 1].enumerated() {
        let thick = Int((Double(depth) * left).rounded(.up))
        for col in 0..<thick {
          list.append(
            Cell(
              x: inward > 0 ? col : -1 - col, y: 3 - row - slide,
              color: col == thick - 1 || row > 3 ? "I" : "X"))
        }
      }
    }
    for (i, bit) in bits.enumerated() {
      list.append(
        Cell(
          x: Int(bit.x.rounded(.down)), y: Int(bit.y.rounded(.down)), color: i % 3 == 0 ? "I" : "X"))
    }
    // Snow that slides or falls from the edge stops at the ground.
    return phase == .flying ? list : list.filter { y + CGFloat($0.y) * cell > area.minY - cell / 2 }
  }

  func present(_ part: CGFloat) {
    let reach = CGFloat(Snowball.reach) * cell
    // A ball has a middle cell, a pile and a smear start at the line that they lie on.
    let half = phase == .flying ? cell / 2 : 0
    let origin = NSPoint(
      x: shown.x + (x - shown.x) * part - reach - half,
      y: shown.y + (y - shown.y) * part - reach - half)
    if window.frame.origin != origin { window.setFrameOrigin(origin) }
  }
}

final class SnowballView: NSView {
  private let cell: CGFloat
  var cells: [Snowball.Cell] = [] { didSet { if cells != oldValue { needsDisplay = true } } }

  init(cell: CGFloat) {
    self.cell = cell
    super.init(frame: .zero)
  }

  required init?(coder: NSCoder) { fatalError("not used") }

  override func draw(_ dirtyRect: NSRect) {
    for item in cells {
      guard let color = palette[item.color] else { continue }
      color.setFill()
      NSRect(
        x: CGFloat(item.x + Snowball.reach) * cell, y: CGFloat(item.y + Snowball.reach) * cell,
        width: cell, height: cell
      ).fill()
    }
  }
}

extension Pet {
  /// The middle cell of the ball in the raised hand, from the top left corner of the body.
  static func snowballHand(_ side: Int) -> (col: Int, row: Int) { (side > 0 ? 18 : -1, -2) }

  func throwSnowball() {
    snowball?.window.orderOut(nil)
    let side = momentAim >= 0 ? 1 : -1
    let hand = Pet.snowballHand(side)
    let start = NSPoint(
      x: x + (CGFloat(hand.col) + 0.5) * pixel,
      y: y + (CGFloat(mascotRows - hand.row) - 0.5) * pixel)
    let ball = Snowball(
      at: start, vx: CGFloat(side) * .random(in: 8...13), vy: .random(in: 5...8), in: area)
    snowball = ball
    if window.isVisible { ball.window.orderFrontRegardless() }
  }

  func stepSnowball() {
    guard let snowball else { return }
    snowball.step()
    if snowball.isGone {
      snowball.window.orderOut(nil)
      self.snowball = nil
    }
  }
}
