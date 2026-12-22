import Foundation

// Things the pet holds come out from behind its back and go back there, instead of appearing
// and vanishing. Used by the transitions between scenes.

struct CarriedItem {
  var art: [String]
  var col: Int
  var row: Int
  /// 1: goes behind the back on the right, -1: on the left.
  var side = 1

  var width: Int { art.map(\.count).max() ?? 0 }
}

let magnifierArt = [
  "..DDD..", ".DZZZD.", "DZXXZZD", "DZXZZZD", "DZZZZZD", ".DZZZD.", "..DDD..", "...W...", "...W...",
]
private let rodArt = (0..<10).map { r in String(repeating: ".", count: 9 - r) + "W" + String(repeating: ".", count: r) }
private let wandArt = [".Y.", "Y.Y", ".Y.", ".Y.", ".Y.", ".Y.", ".Y."]
private let tubeArt = ["....CCC", "..ZZZZZ", "DDZZZZZ", "..ZZZZZ"]
private let closedBookArt = ["WWWWWW", "WWYYWW", "WWWWWW", "CCCCCC", "WWWWWW"]
private let topHatArt = ["..E..", ".EEE.", "EEEEE", "EEEEE"]
private let yarnArt = [".HHH.", "HCHHH", "HHCHC", "HHHCH", ".HHH."]

/// The sweeping stroke: how far the bristles are ahead of the hand, 0...3, and whether they are
/// off the floor on the way back. The broom stands upright while it is taken out and put away.
func broomStroke(_ t: Int) -> (reach: Int, isLifted: Bool) {
  guard t >= 24 && t < 114 else { return (0, false) }
  let step = (t - 24) % 30 / 3
  return ([0, 1, 2, 3, 3, 3, 2, 1, 0, 0][step], (5...7).contains(step))
}

/// The broom turns around the hand, so the hand never lets go of the handle.
func broomItem(_ t: Int, side: Int, left: Int, top: Int) -> CarriedItem {
  let (reach, isLifted) = broomStroke(t)
  let hand = 3
  let tip = 7
  // Column 4 is the hand, the bristles are around column 4 + reach.
  var art = (0...tip).map { r -> [Character] in
    var line = Array(repeating: Character("."), count: 10)
    let offset = (Double(reach * (r - hand)) / Double(tip - hand)).rounded()
    line[4 + Int(offset)] = "W"
    return line
  }
  for half in 1...2 {
    var line = Array(repeating: Character("."), count: 10)
    for c in (4 + reach - half)...(4 + reach + half) { line[c] = "Y" }
    art.append(line)
  }
  let rows = art.map { String($0) }
  return CarriedItem(
    art: side > 0 ? rows : mirrored(rows), col: side > 0 ? left + 13 : left - 5,
    row: top + 2 - (isLifted ? 1 : 0), side: side)
}

/// The thing the pet holds in this scene, where it holds it. Nil when there is nothing
/// to carry, like a campfire.
func carriedItem(_ scene: Scene, left: Int, top: Int) -> CarriedItem? {
  let t = scene.t
  let ground = groundRow
  let side = scene.aim >= 0 ? 1 : -1
  if let moment = scene.moment {
    switch moment {
    case .magnifier:
      return CarriedItem(art: magnifierArt, col: side > 0 ? left + 14 : left - 3, row: top - 12, side: side)
    case .mirror: return CarriedItem(art: mirrorArt, col: left + 14, row: top - 10)
    case .sweep:
      return broomItem(t, side: side, left: left, top: top)
    case .pocketWatch where t < 95:
      return CarriedItem(art: watchArt, col: left - 4, row: top + 5, side: -1)
    case .bulbulator:
      return CarriedItem(
        art: packedBulbulatorArt, col: left + bulbulatorCol(t), row: ground - packedBulbulatorArt.count)
    default: return nil
    }
  }
  switch scene.prop {
  case .skate: return carriedBoard(scene, left: left)
  case .ball:
    let round = t % 104
    if juggle(scene.variant, t) == .drop && round >= 58 {
      return CarriedItem(art: ballArt, col: left + 19 + min(18, (round - 58) / 2), row: ground - 5)
    }
    let height = Int((arc(Double(t % 26) / 26) * 15).rounded())
    return CarriedItem(art: ballArt, col: left + 19, row: ground - 7 - height)
  case .coffee: return CarriedItem(art: mugArt, col: left + 17, row: top + 1)
  case .hookah:
    // Two cells of the pipe slide in, so that it is not taller than the pet.
    let art = Array(hookahArt[0..<3]) + Array(hookahArt[5...])
    return CarriedItem(art: art, col: left + 23, row: ground - art.count)
  case .laptop:
    return CarriedItem(
      art: ["LLLLLLLL", "DDDDDDDD"], col: side > 0 ? left + 18 : left - 8, row: ground - 2, side: side)
  case .guitar: return CarriedItem(art: guitarArt, col: left + 3, row: top + 2)
  case .bubbles: return CarriedItem(art: wandArt, col: left + 17, row: top - 2)
  case .fishing: return CarriedItem(art: rodArt, col: left + 17, row: top - 7)
  case .read: return CarriedItem(art: closedBookArt, col: left + 6, row: ground - 7)
  case .telescope: return CarriedItem(art: tubeArt, col: left + 22, row: top - 8)
  case .rubik:
    return CarriedItem(art: rubikArt(scene.variant, t), col: left + rubikCol, row: top + rubikRow(t))
  case .magic: return CarriedItem(art: topHatArt, col: left + 22, row: ground - 5)
  case .photo: return CarriedItem(art: cameraArt, col: left + cameraCol, row: top + cameraRow(t))
  case .origami: return CarriedItem(art: origamiArt(t), col: left + 6, row: ground - 7)
  case .knit:
    return CarriedItem(art: t < 100 ? yarnArt : ["HHHNNNH", "HHHNNNH", "NNNHHHN"], col: left + 6, row: ground - 5)
  default: return nil
  }
}

extension Canvas {
  /// Draws a thing on its way behind the back. `reveal` 1: in the hand, 0: out of sight.
  /// The canvas must already have the pet on it: the body covers the thing.
  mutating func carry(_ item: CarriedItem, reveal: Double, left: Int, top: Int) {
    guard reveal > 0 else { return }
    let edge = item.side > 0 ? left + 15 : left + 2
    let last = item.col + item.width - 1
    // First to the side of the body and down to the height of the back, then behind it.
    let out = max(0, item.side > 0 ? edge - item.col : last - edge)
    let height = item.art.count
    let lowest = height <= 9 ? top + 9 - height : groundRow - height
    let rowGoal = height <= 9 ? max(top, min(lowest, item.row)) : lowest
    let aside = max(out, abs(rowGoal - item.row))
    let inside = item.side > 0 ? last + out - edge + 1 : edge - (item.col - out) + 1
    let gone = (1 - reveal) * Double(aside + inside)
    let part = aside == 0 ? 1 : min(1, gone / Double(aside))
    let isBehind = gone > Double(aside)
    let shift = Double(out) * part - max(0, gone - Double(aside))
    let col = item.col + item.side * Int(shift.rounded())
    let row = item.row + Int((Double(rowGoal - item.row) * part).rounded())
    for (r, line) in item.art.enumerated() {
      for (c, ch) in line.enumerated() where ch != "." {
        let x = col + c
        let y = row + r
        guard cells.indices.contains(y), cells[y].indices.contains(x) else { continue }
        if isBehind && (item.side > 0 ? x < edge : x > edge) { continue }
        // The arm stays in front.
        if isBehind && cells[y][x] != "." { continue }
        cells[y][x] = ch
      }
    }
  }
}
