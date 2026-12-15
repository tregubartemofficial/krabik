import Cocoa

/// A contact sheet of the moments of one group: three frames each.
/// Run: ClaudePet --preview-moments out.png  (GROUP=micro|cursor|code|rare|world, STYLE=1 for random layers)
func writeMomentPreview(to path: String) {
  let environment = ProcessInfo.processInfo.environment
  let wanted = environment["GROUP"] ?? "micro"
  let moments = Moment.allCases.filter { $0.group.rawValue.lowercased().hasPrefix(wanted) || "\($0.group)" == wanted }
  var shots: [Canvas] = []
  for m in moments {
    let length = m.isLoop ? 400 : m.duration
    for fraction in [0.25, 0.55, 0.85] {
      let t = Int(Double(length) * fraction)
      var scene = momentScene(m, MomentCtx(t: t, dir: 1, aim: 1, aimUp: false, hit: m == .highFive ? 30 : nil))
      if environment["STYLE"] != nil {
        let style = Style.roll()
        applyPose(style.pose, to: &scene, ticks: t)
        scene.accessory = m.accessory ?? style.accessory
      } else if let forced = m.accessory {
        scene.accessory = forced
      }
      shots.append(render(scene))
    }
  }
  sheet(shots, columns: 6, to: path)
}

func writeActivityPreview(to path: String) {
  let environment = ProcessInfo.processInfo.environment
  let wanted = environment["ACTIVITY"]
  var shots: [Canvas] = []
  for activity in Activity.allCases where wanted == nil || activity.rawValue.lowercased().contains(wanted!.lowercased()) {
    let seeds = Int(environment["SEEDS"] ?? "1") ?? 1
    for seed in 0..<seeds {
      for fraction in [0.1, 0.3, 0.5, 0.7, 0.9, 0.97] {
        let t = Int(Double(activity.duration) * fraction)
        var scene = activityScene(activity, t: t, dir: 1, seed: seed * 7 + 1)
        scene.variant = seed * 7 + 1
        shots.append(render(scene))
      }
    }
  }
  sheet(shots, columns: 6, to: path)
}

func sheet(_ shots: [Canvas], columns: Int, to path: String) {
  let cell = NSSize(width: CGFloat(canvasCols) * pixel, height: CGFloat(canvasRows) * pixel)
  let rows = (shots.count + columns - 1) / columns
  let image = NSImage(
    size: NSSize(width: cell.width * CGFloat(columns), height: cell.height * CGFloat(rows)),
    flipped: true
  ) { rect in
    NSColor(white: 0.15, alpha: 1).setFill()
    rect.fill()
    NSColor(white: 0.3, alpha: 1).setFill()
    for (i, shot) in shots.enumerated() {
      let origin = NSPoint(x: CGFloat(i % columns) * cell.width, y: CGFloat(i / columns) * cell.height)
      NSRect(x: origin.x, y: origin.y + CGFloat(groundRow) * pixel, width: cell.width, height: pixel).fill()
      paint(shot, at: origin)
    }
    return true
  }
  guard let tiff = image.tiffRepresentation, let bitmap = NSBitmapImageRep(data: tiff),
    let png = bitmap.representation(using: .png, properties: [:])
  else { exit(1) }
  do { try png.write(to: URL(fileURLWithPath: path)) } catch { exit(1) }
}
