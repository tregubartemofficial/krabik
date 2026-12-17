import Foundation

// A real cube of 2x2x2: it is scrambled by turns, and the pet undoes them one by one.

let rubikCol = 18
private let turnTicks = 18
/// How long one layer is moving. The rest of the time the pet thinks.
private let slideTicks = 9
private let firstTurn = 30
private let turnCount = 14
let rubikSolved = firstTurn + turnCount * turnTicks

struct RubikCube {
  struct Turn {
    /// 0: a column turns, 1: a row turns.
    var axis: Int
    /// -1 or 1.
    var layer: Int
    var sign: Int
  }
  private struct Sticker {
    var place: SIMD3<Int>
    var normal: SIMD3<Int>
    let color: Character
  }
  private var stickers: [Sticker] = []

  init() {
    let colors: [[Character]] = [["B", "V"], ["Y", "X"], ["F", "H"]]
    for axis in 0..<3 {
      for (i, sign) in [-1, 1].enumerated() {
        for a in [-1, 1] {
          for b in [-1, 1] {
            var normal = SIMD3<Int>.zero
            normal[axis] = sign
            var place = normal
            place[(axis + 1) % 3] = a
            place[(axis + 2) % 3] = b
            stickers.append(Sticker(place: place, normal: normal, color: colors[axis][i]))
          }
        }
      }
    }
  }

  mutating func apply(_ turn: Turn) {
    func rotated(_ v: SIMD3<Int>) -> SIMD3<Int> {
      turn.axis == 0
        ? SIMD3(v.x, -turn.sign * v.z, turn.sign * v.y) : SIMD3(turn.sign * v.z, v.y, -turn.sign * v.x)
    }
    for i in stickers.indices where stickers[i].place[turn.axis] == turn.layer {
      stickers[i].place = rotated(stickers[i].place)
      stickers[i].normal = rotated(stickers[i].normal)
    }
  }

  private func color(_ x: Int, _ y: Int, _ z: Int, _ normal: SIMD3<Int>) -> Character {
    stickers.first { $0.place == SIMD3(x, y, z) && $0.normal == normal }?.color ?? "E"
  }
  /// Rows go down, columns go right.
  var front: [[Character]] { (0..<2).map { r in (0..<2).map { color($0 * 2 - 1, 1 - r * 2, 1, SIMD3(0, 0, 1)) } } }
  /// The first row is the far one.
  var up: [[Character]] { (0..<2).map { r in (0..<2).map { color($0 * 2 - 1, 1, r * 2 - 1, SIMD3(0, 1, 0)) } } }
  /// The first column is the near one.
  var right: [[Character]] { (0..<2).map { r in (0..<2).map { color(1, 1 - r * 2, 1 - $0 * 2, SIMD3(1, 0, 0)) } } }

  static func scramble(_ seed: Int) -> [Turn] {
    (0..<turnCount).map { i in
      let h = ClaudePet.scramble(seed, i + 1)
      return Turn(axis: i % 2, layer: h % 2 * 2 - 1, sign: (h >> 4) % 2 == 0 ? 1 : -1)
    }
  }

  static func scrambled(_ seed: Int, undone: Int) -> RubikCube {
    var cube = RubikCube()
    for turn in scramble(seed).dropLast(undone) { cube.apply(turn) }
    return cube
  }
}

func isRubikTurning(_ t: Int) -> Bool {
  t >= firstTurn && t < rubikSolved && (t - firstTurn) % turnTicks < slideTicks
}

/// Held in front of the hands, and lifted up when it is solved.
func rubikRow(_ t: Int) -> Int { t < rubikSolved ? 1 : max(-5, 1 - (t - rubikSolved) / 2) }

/// The cube seen a little from above and from the right: three faces with black edges.
func rubikArt(_ seed: Int, _ t: Int) -> [String] {
  // A turn is done as soon as its layer stops.
  let undone = t < firstTurn ? 0 : min(turnCount, (t - firstTurn + turnTicks - slideTicks) / turnTicks)
  let cube = RubikCube.scrambled(seed, undone: undone)
  var grid = Array(repeating: Array(repeating: Character("."), count: 9), count: 9)
  let isTurning = isRubikTurning(t)
  let part = isTurning ? Double((t - firstTurn) % turnTicks + 1) / Double(slideTicks) : 0
  let next = isTurning ? RubikCube.scrambled(seed, undone: undone + 1) : cube
  let turn = isTurning ? RubikCube.scramble(seed)[turnCount - 1 - undone] : nil

  // The stickers of the moving layer slide over the front, and new ones come in from the edge.
  let slide = Int((part * 6).rounded())
  let front = cube.front
  let nextFront = next.front
  for r in 0..<7 {
    for c in 0..<7 {
      grid[2 + r][c] = "E"
      guard r > 0, c > 0 else { continue }
      var y = r - 1
      var x = c - 1
      var face = front
      if let turn {
        let isRow = turn.axis == 1
        if isRow ? 1 - y / 3 * 2 == turn.layer : x / 3 * 2 - 1 == turn.layer {
          // Undoing goes against the turn of the scramble.
          var along = (isRow ? x : y) + (isRow ? slide : -slide) * turn.sign * (isRow ? 1 : -1)
          if !(0..<6).contains(along) {
            face = nextFront
            along = (along + 6) % 6
          }
          if isRow { x = along } else { y = along }
        }
      }
      if x % 3 < 2 && y % 3 < 2 { grid[2 + r][c] = face[y / 3][x / 3] }
    }
  }
  let shown = part > 0.5 ? next : cube
  let up = shown.up
  let right = shown.right
  for k in 0..<2 {
    for c in 0..<7 { grid[k][2 - k + c] = c % 3 == 0 ? "E" : up[k][c / 3] }
    for r in 0..<7 { grid[1 - k + r][7 + k] = r % 3 == 0 ? "E" : right[r / 3][k] }
  }
  return grid.map { String($0) }
}
