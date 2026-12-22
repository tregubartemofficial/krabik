import Foundation

struct PermissionInfo: Codable, Equatable {
  let detail: String
  let canAllow: Bool
}

enum Permissions {
  static let maxCharacters = 400
  static let maxLines = 12

  private static let sensitive = [
    ".env", "secret", "credential", "password", "token", ".ssh", ".pem", ".key", ".netrc", ".npmrc",
    "keychain", "id_rsa", "id_ed25519",
  ]
  private static let protectedFolders: Set<String> = [
    ".git", ".claude", ".github", ".husky", ".vscode", ".cargo", ".yarn", "node_modules",
  ]
  private static let protectedFiles: Set<String> = [
    "package.json", "pnpm-lock.yaml", "pnpm-workspace.yaml", "dockerfile", "docker-compose.yml",
    "package-lock.json", "yarn.lock", ".yarnrc.yml", "bun.lock", "bun.lockb", "bunfig.toml",
    "package.swift", "cargo.toml", "cargo.lock", "build.rs", "go.mod", "go.sum",
    "makefile", "claude.md", "claude.local.md", ".mcp.json",
  ]
  private static let protectedExtensions: Set<String> = ["sh", "zsh", "bash", "command", "plist"]
  private static let scripts: Set<String> = ["lint", "typecheck", "test", "build", "format"]
  private static let gitFlags: Set<String> = [
    "--stat", "--staged", "--cached", "--name-only", "--name-status", "--oneline", "--short", "-s",
  ]

  /// Tools that check and build a project. Options that write elsewhere, take a command or change
  /// the configuration are not in the lists.
  private static let builders: [String: (verbs: Set<String>, options: Set<String>)] = [
    "swift": (["test", "build"], ["--filter", "--skip", "--parallel", "-c", "-v", "--verbose"]),
    "cargo": (
      ["test", "build", "check", "clippy", "fmt"],
      ["--release", "--workspace", "--all", "--lib", "--check", "-p", "-v", "--verbose"]
    ),
    "go": (["test", "build", "vet"], ["-v", "-race", "-short", "-run", "-count"]),
  ]

  static func assess(tool: String, input: [String: Any], project: String) -> PermissionInfo {
    func info(_ text: String, _ isSafe: Bool) -> PermissionInfo {
      let visible = isFullyVisible(text)
      return PermissionInfo(
        detail: "\(tool)\n\(visible ? text : shortened(text))", canAllow: isSafe && visible)
    }
    let path = input["file_path"] as? String ?? input["path"] as? String ?? ""
    switch tool {
    case "Bash":
      let command = input["command"] as? String ?? ""
      let isPlain =
        input["run_in_background"] as? Bool != true
        && input["dangerouslyDisableSandbox"] as? Bool != true
      return info(command, isPlain && isSafeCommand(command))
    case "Edit":
      guard let old = input["old_string"] as? String, let new = input["new_string"] as? String
      else { return info(path, false) }
      let all = input["replace_all"] as? Bool == true ? "\n(every match)" : ""
      return info("\(path)\(all)\n- \(old)\n+ \(new)", isSafeToEdit(path, in: project))
    case "Write":
      let content = input["content"] as? String ?? ""
      return info("\(path)\n\(content)", isSafeToEdit(path, in: project))
    case "Read":
      return info(path, !path.isEmpty && !mentionsSecrets(path))
    case "WebSearch":
      let query = input["query"] as? String ?? ""
      return info(query, !query.isEmpty)
    case "WebFetch":
      let address = input["url"] as? String ?? ""
      let scheme = URL(string: address)?.scheme
      return info(address, scheme == "https" && !mentionsSecrets(address))
    case "AskUserQuestion": return PermissionInfo(detail: "Claude has a question.", canAllow: false)
    case "ExitPlanMode": return PermissionInfo(detail: "The plan is ready.", canAllow: false)
    default: return PermissionInfo(detail: tool, canAllow: false)
    }
  }

  private static func isFullyVisible(_ text: String) -> Bool {
    text.count <= maxCharacters
      && text.split(separator: "\n", omittingEmptySubsequences: false).count <= maxLines
      && text.unicodeScalars.allSatisfy { scalar in
        if scalar == "\n" { return true }
        switch scalar.properties.generalCategory {
        case .control, .format, .privateUse, .surrogate, .unassigned, .lineSeparator,
          .paragraphSeparator:
          return false
        default: return true
        }
      }
  }

  private static func shortened(_ text: String) -> String {
    let lines = text.split(separator: "\n", omittingEmptySubsequences: false).prefix(6)
    let start = lines.joined(separator: "\n").prefix(220)
    return String(start.unicodeScalars.filter { $0 == "\n" || $0.value >= 32 }.map(Character.init))
      + "... (open the chat to see everything)"
  }

  static func mentionsSecrets(_ text: String) -> Bool {
    let text = text.lowercased()
    return sensitive.contains { text.contains($0) }
  }

  static func isSafeToEdit(_ path: String, in project: String) -> Bool {
    guard path.hasPrefix("/"), project.hasPrefix("/"), project.count > 1 else { return false }
    let file = URL(fileURLWithPath: path)
    let folder = file.deletingLastPathComponent().resolvingSymlinksInPath().standardizedFileURL.path
    let root = URL(fileURLWithPath: project).resolvingSymlinksInPath().standardizedFileURL.path
    guard folder == root || folder.hasPrefix(root + "/") else { return false }
    let isLink = (try? FileManager.default.destinationOfSymbolicLink(atPath: path)) != nil
    let parts = folder.dropFirst(root.count).lowercased().split(separator: "/").map(String.init)
    let name = file.lastPathComponent.lowercased()
    return !isLink && !parts.contains(where: protectedFolders.contains)
      && !protectedFiles.contains(name)
      && !protectedExtensions.contains(file.pathExtension.lowercased())
      && !mentionsSecrets(String(folder.dropFirst(root.count)) + "/" + name)
  }

  static func isSafeCommand(_ command: String) -> Bool {
    let steps = command.components(separatedBy: " && ")
    return !command.isEmpty && !mentionsSecrets(command) && steps.allSatisfy(isSafeStep)
  }

  private static func isPlainPath(_ word: String) -> Bool {
    !word.hasPrefix("-") && !word.hasPrefix("/") && !word.contains("..")
  }

  private static func isSafeStep(_ step: String) -> Bool {
    let allowed = CharacterSet(
      charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 ._-/@:")
    guard step.unicodeScalars.allSatisfy(allowed.contains) else { return false }
    let words = step.split(separator: " ").map(String.init)
    guard let program = words.first else { return false }
    let rest = Array(words.dropFirst())
    switch program {
    case "cd": return rest.count == 1 && isPlainPath(rest[0])
    case "pwd": return rest.isEmpty
    case "ls":
      return rest.allSatisfy { word in
        isPlainPath(word)
          || (word.hasPrefix("-") && word.dropFirst().allSatisfy { "lahtr1R".contains($0) })
      }
    case "git":
      guard let verb = rest.first else { return false }
      let options = rest.dropFirst()
      if verb == "branch" { return options.allSatisfy { $0 == "--show-current" } }
      return ["status", "diff", "log", "show"].contains(verb)
        && options.allSatisfy { word in
          isPlainPath(word) || gitFlags.contains(word)
            || (word.hasPrefix("-") && Int(word.dropFirst()) != nil)
        }
    case "pnpm", "yarn", "npm", "bun":
      let isRun = rest.first == "run"
      let words = isRun ? Array(rest.dropFirst()) : rest
      guard let script = words.first, scripts.contains(script) else { return false }
      // Without "run" these two have commands of their own: only "test" means the tests.
      if !isRun && ["npm", "bun"].contains(program) && script != "test" { return false }
      return words.dropFirst().allSatisfy(isPlainPath)
    default:
      guard let builder = builders[program], let verb = rest.first, builder.verbs.contains(verb)
      else { return false }
      return rest.dropFirst().allSatisfy { word in
        // "./..." is every package of a Go project.
        let path = program == "go" && word.hasSuffix("/...") ? String(word.dropLast(4)) : word
        return isPlainPath(path) || builder.options.contains(word)
      }
    }
  }
}

// MARK: - Answers for the waiting hook

enum PermissionAnswer: String {
  case allow, deny, skip

  static let folder = Store.folder.appendingPathComponent("answers", isDirectory: true)
  static let waitSeconds: Double = 100

  static func file(_ id: String) -> URL { folder.appendingPathComponent(id) }

  func send(to id: String) {
    guard UUID(uuidString: id) != nil else { return }
    try? Data(rawValue.utf8).write(to: PermissionAnswer.file(id), options: .atomic)
  }

  static func wait(for id: String, seconds: Double = waitSeconds) -> PermissionAnswer? {
    let deadline = Date().addingTimeInterval(seconds)
    let file = file(id)
    while Date() < deadline {
      if let data = try? Data(contentsOf: file) {
        try? FileManager.default.removeItem(at: file)
        return PermissionAnswer(rawValue: String(decoding: data, as: UTF8.self))
      }
      usleep(100_000)
    }
    return nil
  }

  var hookOutput: String? {
    switch self {
    case .allow:
      return #"{"hookSpecificOutput":{"hookEventName":"PermissionRequest","decision":{"behavior":"allow"}}}"#
    case .deny:
      return
        #"{"hookSpecificOutput":{"hookEventName":"PermissionRequest","decision":{"behavior":"deny","message":"The user denied this from Krabik."}}}"#
    case .skip: return nil
    }
  }
}
