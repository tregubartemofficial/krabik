// The demo video: the real pet simulation, drawn off screen and encoded to MP4.
// Run: demo/make.sh
import AVFoundation
import Cocoa

let videoSize = CGSize(width: 1920, height: 1080)
let fps = 30
/// The video y of the floor of the pet.
let floorLine: CGFloat = 880
let nowhere = NSPoint(x: -9999, y: -9999)

func color(_ hex: Int, _ alpha: CGFloat = 1) -> NSColor {
  NSColor(
    srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255,
    blue: CGFloat(hex & 255) / 255, alpha: alpha)
}

func box(_ rect: CGRect, _ fill: NSColor, radius: CGFloat = 0) {
  fill.setFill()
  NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
}

func font(_ size: CGFloat) -> NSFont { .monospacedSystemFont(ofSize: size, weight: .heavy) }

/// Text centred on a point, shrunk when it is wider than `limit`.
func text(_ string: String, _ center: CGPoint, _ size: CGFloat, _ ink: NSColor, limit: CGFloat = 1760) {
  var attributed = NSAttributedString(string: string, attributes: [.font: font(size), .foregroundColor: ink])
  if attributed.size().width > limit {
    let smaller = size * limit / attributed.size().width
    attributed = NSAttributedString(string: string, attributes: [.font: font(smaller), .foregroundColor: ink])
  }
  let measured = attributed.size()
  attributed.draw(at: CGPoint(x: center.x - measured.width / 2, y: center.y - measured.height / 2))
}

/// A view drawn into a sharp picture, `scale` times its size in points.
func snapshot(_ view: NSView, scale: CGFloat) -> NSImage {
  view.layoutSubtreeIfNeeded()
  let size = view.bounds.size
  let bitmap = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
    bytesPerRow: 0, bitsPerPixel: 0)!
  bitmap.size = size
  view.cacheDisplay(in: view.bounds, to: bitmap)
  let image = NSImage(size: size)
  image.addRepresentation(bitmap)
  return image
}

func draw(_ image: NSImage, in rect: CGRect) {
  image.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
}

/// Maps the screen of the pet, with y going up, to the video, with y going down.
struct Camera {
  var zoom: CGFloat
  /// The point of the screen that is in the middle of the video, on the floor line.
  var focus: NSPoint

  func point(_ p: NSPoint) -> CGPoint {
    CGPoint(x: videoSize.width / 2 + (p.x - focus.x) * zoom, y: floorLine - (p.y - focus.y) * zoom)
  }

  func rect(_ r: NSRect) -> CGRect {
    let top = point(NSPoint(x: r.minX, y: r.maxY))
    return CGRect(x: top.x, y: top.y, width: r.width * zoom, height: r.height * zoom)
  }
}

struct Look {
  var top: Int
  var bottom: Int
  var ink = 0xFFF6E8
  static let night = Look(top: 0x171A33, bottom: 0x343A6B)
  static let sea = Look(top: 0x1E5F74, bottom: 0x3C92A0)
  static let plum = Look(top: 0x42213D, bottom: 0x7A3B5E)
  static let forest = Look(top: 0x1F3D2B, bottom: 0x3F7A52)
  static let brick = Look(top: 0x7A2E22, bottom: 0xB8543C)
  static let slate = Look(top: 0x22252B, bottom: 0x3D424D)
  static let sand = Look(top: 0xB4763A, bottom: 0xD9A45B)
}

final class Film {
  private let writer: AVAssetWriter
  private let input: AVAssetWriterInput
  private let adaptor: AVAssetWriterInputPixelBufferAdaptor
  private(set) var frame = 0
  private(set) var sounds: [(Sound, Int)] = []
  /// The starts of the shots, for the check sheet.
  private(set) var shots: [Int] = []

  init(to url: URL) throws {
    try? FileManager.default.removeItem(at: url)
    writer = try AVAssetWriter(url: url, fileType: .mp4)
    input = AVAssetWriterInput(
      mediaType: .video,
      outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264,
        AVVideoWidthKey: videoSize.width, AVVideoHeightKey: videoSize.height,
        AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 8_000_000],
      ])
    adaptor = AVAssetWriterInputPixelBufferAdaptor(
      assetWriterInput: input,
      sourcePixelBufferAttributes: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
        kCVPixelBufferWidthKey as String: videoSize.width,
        kCVPixelBufferHeightKey as String: videoSize.height,
      ])
    writer.add(input)
    guard writer.startWriting() else { throw writer.error! }
    writer.startSession(atSourceTime: .zero)
  }

  func play(_ sound: Sound, in delay: Int = 0) { sounds.append((sound, frame + delay)) }
  func cut() { shots.append(frame) }
  /// How much larger the picture is in this frame, and how white: for cuts in time with a song.
  var beat: (Int) -> (zoom: CGFloat, flash: CGFloat) = { _ in (1, 0) }

  func add(_ paint: () -> Void) {
    while !input.isReadyForMoreMediaData { Thread.sleep(forTimeInterval: 0.002) }
    autoreleasepool {
      var buffer: CVPixelBuffer?
      CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &buffer)
      let pixels = buffer!
      CVPixelBufferLockBaseAddress(pixels, [])
      let context = CGContext(
        data: CVPixelBufferGetBaseAddress(pixels), width: Int(videoSize.width),
        height: Int(videoSize.height), bitsPerComponent: 8,
        bytesPerRow: CVPixelBufferGetBytesPerRow(pixels), space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
      context.translateBy(x: 0, y: videoSize.height)
      context.scaleBy(x: 1, y: -1)
      context.interpolationQuality = .none
      NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: true)
      let pulse = beat(frame)
      context.saveGState()
      context.translateBy(x: videoSize.width / 2, y: videoSize.height / 2)
      context.scaleBy(x: pulse.zoom, y: pulse.zoom)
      context.translateBy(x: -videoSize.width / 2, y: -videoSize.height / 2)
      paint()
      context.restoreGState()
      if pulse.flash > 0 { box(CGRect(origin: .zero, size: videoSize), color(0xFFFFFF, pulse.flash)) }
      NSGraphicsContext.current = nil
      CVPixelBufferUnlockBaseAddress(pixels, [])
      adaptor.append(pixels, withPresentationTime: CMTime(value: CMTimeValue(frame), timescale: CMTimeScale(fps)))
    }
    frame += 1
  }

  func finish() {
    input.markAsFinished()
    let done = DispatchSemaphore(value: 0)
    writer.finishWriting { done.signal() }
    done.wait()
    guard writer.status == .completed else { fatalError("\(String(describing: writer.error))") }
  }
}

// MARK: - Drawing the parts of a picture

func backdrop(_ look: Look, scroll: CGFloat = 0, floor: CGFloat = floorLine) {
  NSGradient(starting: color(look.top), ending: color(look.bottom))!
    .draw(in: CGRect(origin: .zero, size: videoSize), angle: 90)
  // Specks, so that a moving camera is visible.
  for i in 0..<90 {
    var x = (CGFloat(i * 397 % 1973) - scroll).truncatingRemainder(dividingBy: 1980)
    if x < 0 { x += 1980 }
    box(CGRect(x: x - 30, y: CGFloat(i * 211 % 860), width: 6, height: 6), color(0xFFFFFF, i % 3 == 0 ? 0.22 : 0.1))
  }
  box(CGRect(x: 0, y: floor, width: videoSize.width, height: videoSize.height - floor), color(0x000000, 0.28))
  box(CGRect(x: 0, y: floor, width: videoSize.width, height: 6), color(0xFFFFFF, 0.25))
}

/// The Dock under the pet.
func dock() {
  box(CGRect(x: 460, y: 912, width: 1000, height: 140), color(0xFFFFFF, 0.16), radius: 34)
  let icons = [0x4C8DFF, 0xFF6B6B, 0x57C785, 0xFFC857, 0xA78BFA, 0x3DD6D0, 0xF78C6B, 0xE8E4D9]
  for (i, icon) in icons.enumerated() {
    box(CGRect(x: 488 + CGFloat(i) * 121, y: 932, width: 98, height: 98), color(icon), radius: 24)
  }
}

/// The big line at the top. It pops in.
func caption(_ title: String, _ subtitle: String, age: Int, ink: Int = 0xFFF6E8) {
  guard !title.isEmpty else { return }
  let pop = [0.6, 1.12, 1.04, 1.0]
  let scale = CGFloat(pop[min(age, pop.count - 1)])
  let context = NSGraphicsContext.current!.cgContext
  context.saveGState()
  context.translateBy(x: videoSize.width / 2, y: 150)
  context.scaleBy(x: scale, y: scale)
  text(title, CGPoint(x: 5, y: 6), 84, color(0x000000, 0.4))
  text(title, .zero, 84, color(ink))
  context.restoreGState()
  if age > 5 && !subtitle.isEmpty { text(subtitle, CGPoint(x: videoSize.width / 2, y: 250), 40, color(ink, 0.8)) }
}

/// What the pet shows now, without the clothes of the night and the winter.
func sprite(_ pet: Pet, dressed: Bool = false) -> Canvas {
  var scene = pet.view.scene
  scene.moon = false
  if !dressed {
    if scene.prop == nil && scene.moment == nil { scene.accessory = .none }
    scene.worn = .none
    scene.scarf = Scarf()
  }
  return render(scene)
}

func drawPet(_ pet: Pet, _ camera: Camera, dressed: Bool = false) {
  let frame = pet.window.frame
  let corner = camera.point(NSPoint(x: frame.minX, y: frame.maxY))
  NSGraphicsContext.saveGraphicsState()
  // The part behind a window.
  if let cover = pet.view.cover, !cover.isEmpty {
    let visible = NSBezierPath(rect: CGRect(origin: .zero, size: videoSize))
    visible.appendRect(
      CGRect(
        x: corner.x + cover.minX * camera.zoom, y: corner.y + cover.minY * camera.zoom,
        width: cover.width * camera.zoom, height: cover.height * camera.zoom))
    visible.windingRule = .evenOdd
    visible.addClip()
  }
  paint(sprite(pet, dressed: dressed), at: corner, unit: pixel * camera.zoom)
  NSGraphicsContext.restoreGraphicsState()
}

func drawCursor(_ at: CGPoint, pressed: Bool = false) {
  if pressed {
    color(0xFFFFFF, 0.8).setStroke()
    let ring = NSBezierPath(ovalIn: CGRect(x: at.x - 34, y: at.y - 34, width: 68, height: 68))
    ring.lineWidth = 7
    ring.stroke()
  }
  let shape = NSBezierPath()
  for (i, p) in [(0, 0), (0, 68), (17, 53), (28, 78), (42, 72), (31, 48), (52, 46)].enumerated() {
    let point = CGPoint(x: at.x + CGFloat(p.0), y: at.y + CGFloat(p.1))
    i == 0 ? shape.move(to: point) : shape.line(to: point)
  }
  shape.close()
  NSColor.white.setFill()
  shape.fill()
  NSColor.black.setStroke()
  shape.lineWidth = 5
  shape.stroke()
}

/// A pet that does only what the script says.
func scriptPet() -> Pet {
  let pet = Pet(progress: Progress(store: nil))
  pet.nextActivity = .max
  pet.nextMicro = .max
  pet.nextRare = .max
  pet.nextVeryRare = .max
  pet.roaming.nextMove = .max
  pet.nextChange = .max
  pet.walking = false
  pet.dir = 1
  pet.x = pet.area.midX - pet.width / 2
  pet.tick(cursor: nowhere, idleSeconds: 5)
  return pet
}

/// The floor of the pet in the middle of the video.
func camera(_ pet: Pet, zoom: CGFloat = 4.7) -> Camera {
  Camera(zoom: zoom, focus: NSPoint(x: pet.x + pet.width / 2, y: pet.area.minY))
}

@main
enum Main {
  /// The preview tools of the app refer to it.
  @MainActor static let delegate = AppDelegate()

  @MainActor static func main() {
    let app = NSApplication.shared
    app.setActivationPolicy(.prohibited)
    let folder = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
    do {
      try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
      let silent = folder.appendingPathComponent("silent.mp4")
      let film = try Film(to: silent)
      let song = CommandLine.arguments.count > 2 ? URL(fileURLWithPath: CommandLine.arguments[2]) : nil
      if song == nil { story(film) } else { shortStory(film) }
      film.finish()
      let music = folder.appendingPathComponent("music.wav")
      if song == nil { try writeSoundtrack(to: music, frames: film.frame, sounds: film.sounds) }
      let result = folder.appendingPathComponent(song == nil ? "claude-pet-demo.mp4" : "claude-pet-short.mp4")
      try join(silent, song ?? music, from: song == nil ? 0 : songStart, fade: song == nil ? 0 : 1.6, to: result)
      try writeSheet(of: result, times: film.shots, to: folder.appendingPathComponent(song == nil ? "sheet.png" : "sheet-short.png"))
      try? FileManager.default.removeItem(at: silent)
      try? FileManager.default.removeItem(at: music)
      print("\(result.path): \(film.frame / fps) s")
    } catch {
      print(error)
      exit(1)
    }
  }
}

/// The sound starts `from` seconds into its file, and fades out over the last `fade` seconds.
private func join(_ video: URL, _ audio: URL, from: Double, fade: Double, to result: URL) throws {
  try? FileManager.default.removeItem(at: result)
  let composition = AVMutableComposition()
  let length = AVURLAsset(url: video).duration
  let mix = AVMutableAudioMix()
  for (url, type) in [(video, AVMediaType.video), (audio, .audio)] {
    let asset = AVURLAsset(url: url)
    let source = asset.tracks(withMediaType: type)[0]
    let track = composition.addMutableTrack(withMediaType: type, preferredTrackID: kCMPersistentTrackID_Invalid)!
    let start = type == .audio ? CMTime(seconds: from, preferredTimescale: 44_100) : .zero
    try track.insertTimeRange(CMTimeRange(start: start, duration: length), of: source, at: .zero)
    if type == .audio && fade > 0 {
      let volume = AVMutableAudioMixInputParameters(track: track)
      let tail = CMTime(seconds: fade, preferredTimescale: 600)
      volume.setVolumeRamp(fromStartVolume: 1, toEndVolume: 0, timeRange: CMTimeRange(start: length - tail, duration: tail))
      mix.inputParameters = [volume]
    }
  }
  let export = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetHighestQuality)!
  export.audioMix = mix
  export.outputURL = result
  export.outputFileType = .mp4
  let done = DispatchSemaphore(value: 0)
  export.exportAsynchronously { done.signal() }
  done.wait()
  if let error = export.error { throw error }
}

/// One small picture from the middle of every shot, to check the video at a glance.
private func writeSheet(of video: URL, times: [Int], to url: URL) throws {
  let generator = AVAssetImageGenerator(asset: AVURLAsset(url: video))
  generator.requestedTimeToleranceBefore = .zero
  generator.requestedTimeToleranceAfter = .zero
  let length = Int(CMTimeGetSeconds(AVURLAsset(url: video).duration) * Double(fps))
  let cell = CGSize(width: 384, height: 216)
  let columns = 5
  let rows = (times.count + columns - 1) / columns
  let context = CGContext(
    data: nil, width: columns * Int(cell.width), height: rows * Int(cell.height), bitsPerComponent: 8,
    bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  for (i, start) in times.enumerated() {
    let end = i + 1 < times.count ? times[i + 1] : length
    let time = CMTime(value: CMTimeValue(start + (end - start) * 2 / 3), timescale: CMTimeScale(fps))
    let image = try generator.copyCGImage(at: time, actualTime: nil)
    context.draw(
      image,
      in: CGRect(
        x: CGFloat(i % columns) * cell.width, y: CGFloat(rows - 1 - i / columns) * cell.height,
        width: cell.width - 3, height: cell.height - 3))
  }
  let png = NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!
  try png.write(to: url)
}
