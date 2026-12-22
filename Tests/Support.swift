import XCTest

@testable import Krabik

/// Gives each test an empty folder that is removed afterwards.
class FolderTestCase: XCTestCase {
  private(set) var folder: URL!

  override func setUpWithError() throws {
    folder = FileManager.default.temporaryDirectory
      .appendingPathComponent("KrabikTests-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
  }

  override func tearDownWithError() throws { try FileManager.default.removeItem(at: folder) }

  func file(_ name: String, _ text: String? = nil) throws -> URL {
    let url = folder.appendingPathComponent(name)
    if let text { try Data(text.utf8).write(to: url) }
    return url
  }

  var fileNames: [String] {
    ((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []).sorted()
  }
}

/// For tests with a pet: always the same single monitor, whatever is connected to this Mac.
/// Uses the throwing variants, so a test can have its own `setUp` and `tearDown`.
class PetTestCase: XCTestCase {
  static let display = Display(
    frame: NSRect(x: 0, y: 0, width: 1728, height: 1117),
    visible: NSRect(x: 0, y: 86, width: 1728, height: 998))

  override func setUpWithError() throws { Display.fixed = [PetTestCase.display] }
  override func tearDownWithError() throws { Display.fixed = nil }
}

/// A local time, because the app works with the user's clock.
func date(_ text: String) -> Date {
  let formatter = DateFormatter()
  formatter.locale = Locale(identifier: "en_US_POSIX")
  formatter.dateFormat = "yyyy-MM-dd HH:mm"
  return formatter.date(from: text)!
}
