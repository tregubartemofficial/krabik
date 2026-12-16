import Cocoa

enum Notes {
  static let folder = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent("PetNotes", isDirectory: true)

  static func safeName(_ raw: String) -> String {
    var base = raw
    if base.lowercased().hasSuffix(".md") { base.removeLast(3) }
    let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_"))
    let parts = base.components(separatedBy: allowed.inverted).filter { !$0.isEmpty }
    let name = String(parts.joined(separator: "-").prefix(60))
    return name.isEmpty ? "note" : name
  }

  static let maxListed = 100
  static let maxCharacters = 40_000

  static func openFolder() {
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    NSWorkspace.shared.open(folder)
  }

  static func list(in folder: URL = Notes.folder) -> [(name: String, title: String)] {
    let keys: Set<URLResourceKey> = [.isRegularFileKey, .contentModificationDateKey]
    let files =
      (try? FileManager.default.contentsOfDirectory(
        at: folder, includingPropertiesForKeys: Array(keys), options: .skipsHiddenFiles)) ?? []
    return files.filter { $0.pathExtension.lowercased() == "md" }
      .compactMap { url -> (URL, Date)? in
        guard let values = try? url.resourceValues(forKeys: keys), values.isRegularFile == true
        else { return nil }
        return (url, values.contentModificationDate ?? .distantPast)
      }
      .sorted { $0.1 > $1.1 }.prefix(maxListed)
      .map { url, _ in (url.lastPathComponent, title(of: url)) }
  }

  private static func title(of url: URL) -> String {
    guard let handle = try? FileHandle(forReadingFrom: url) else { return "" }
    defer { try? handle.close() }
    let start = String(decoding: (try? handle.read(upToCount: 400)) ?? Data(), as: UTF8.self)
    let line = start.split(separator: "\n").first ?? ""
    return String(line.drop { $0 == "#" || $0 == " " }.prefix(80))
  }

  static func read(_ names: [String], in folder: URL = Notes.folder) -> String {
    let known = list(in: folder).map(\.name)
    return names.prefix(3).map { name in
      guard known.contains(name),
        let text = try? String(contentsOf: folder.appendingPathComponent(name), encoding: .utf8)
      else { return "Note \(name): not found" }
      return "Note \(name):\n\(text.prefix(maxCharacters))"
    }.joined(separator: "\n\n")
  }

  static func save(name: String, body: String, in folder: URL = Notes.folder) throws -> URL {
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let base = safeName(name)
    var url = folder.appendingPathComponent("\(base).md")
    var number = 2
    while FileManager.default.fileExists(atPath: url.path) {
      url = folder.appendingPathComponent("\(base)-\(number).md")
      number += 1
    }
    try Data((body + "\n").utf8).write(to: url, options: .withoutOverwriting)
    return url
  }
}
