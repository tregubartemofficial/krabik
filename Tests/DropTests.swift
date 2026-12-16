import PDFKit
import XCTest

@testable import ClaudePet

final class DropTests: FolderTestCase {
  private let board = NSPasteboard(name: NSPasteboard.Name("ClaudePetTests-\(UUID().uuidString)"))

  override func tearDownWithError() throws {
    board.releaseGlobally()
    try super.tearDownWithError()
  }

  private func drop(_ items: NSPasteboardWriting...) -> Dropped {
    board.clearContents()
    board.writeObjects(items)
    return Dropped.read(board)
  }

  private func picture() -> Data {
    let image = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: 3000, pixelsHigh: 1000, bitsPerSample: 8,
      samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
      bytesPerRow: 0, bitsPerPixel: 0)!
    return image.representation(using: .png, properties: [:])!
  }

  func testText() {
    guard case .text(let text) = drop("  Hello ☕️ " as NSString) else { return XCTFail() }
    XCTAssertEqual(text, "Hello ☕️")
  }

  func testFileAndSecretFile() throws {
    guard case .file(let url) = drop(try file("main.swift", "let a = 1") as NSURL) else {
      return XCTFail()
    }
    XCTAssertTrue(FileReader.report(url)!.contains("let a = 1"))
    guard case .problem = drop(try file(".env", "KEY=1") as NSURL) else { return XCTFail() }
    let link = folder.appendingPathComponent("notes.txt")
    try FileManager.default.createSymbolicLink(
      at: link, withDestinationURL: folder.appendingPathComponent(".env"))
    guard case .problem = drop(link as NSURL) else { return XCTFail("followed a link") }
  }

  func testPrivateKeyInAnyFileIsNotSent() throws {
    let url = try file("data.txt", "-----BEGIN RSA PRIVATE KEY-----\nabc")
    XCTAssertNil(FileReader.report(url))
  }

  func testSeveralFilesAreRefused() throws {
    guard case .problem = drop(try file("a", "a") as NSURL, try file("b", "b") as NSURL) else {
      return XCTFail()
    }
  }

  func testBinaryFolderAndLongText() throws {
    let binary = try file("a.bin")
    try Data([1, 0, 2]).write(to: binary)
    XCTAssertTrue(FileReader.report(binary)!.contains("not readable"))
    XCTAssertTrue(FileReader.report(folder)!.contains("a.bin"))
    let long = try file("long.txt", String(repeating: "я", count: 150_000))
    XCTAssertLessThan(FileReader.report(long)!.count, FileReader.maxCharacters + 300)
  }

  func testPictureIsMadeSmaller() throws {
    let url = try file("photo.png")
    try picture().write(to: url)
    guard case .image(let source, let name) = drop(url as NSURL) else { return XCTFail() }
    XCTAssertEqual(name, "photo.png")
    let small = NSBitmapImageRep(data: Picture.jpeg(source)!)!
    XCTAssertEqual(small.pixelsWide, Picture.maxSide)
    // Transparent parts become white, not black.
    XCTAssertGreaterThan(small.colorAt(x: 5, y: 5)!.redComponent, 0.95)
  }

  func testPictureFromAWebPageGoesBeforeItsAddress() {
    board.clearContents()
    board.setData(picture(), forType: .png)
    board.setString("https://example.com/a.png", forType: .string)
    guard case .image = Dropped.read(board) else { return XCTFail() }
  }

  func testBrokenPictureIsAFile() throws {
    guard case .file = drop(try file("a.png", "not a picture") as NSURL) else { return XCTFail() }
  }

  func testMessageWithAPictureIsOneLine() throws {
    let line = Brain.message("Hi\nthere", image: Data([1, 2, 3]))
    XCTAssertEqual(line.filter { $0 == 0x0A }.count, 1)
    let json = try JSONSerialization.jsonObject(with: line) as? [String: Any]
    XCTAssertEqual(json?["type"] as? String, "user")
  }
}
