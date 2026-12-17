import Cocoa

/// Finds command line tools. An app does not get the PATH of the terminal, so it is read from the
/// shell once: npm, nvm, Nix and MacPorts put `claude` and `gh` in places we can't guess.
enum Tool {
  private static let mark = "krabik-path:"

  static func find(_ name: String) -> String? {
    let usual = ["\(NSHomeDirectory())/.local/bin", "/opt/homebrew/bin", "/usr/local/bin"]
    let path = ProcessInfo.processInfo.environment["PATH"] ?? ""
    return (usual + path.components(separatedBy: ":"))
      .filter { $0.hasPrefix("/") }.map { "\($0)/\(name)" }
      .first(where: FileManager.default.isExecutableFile(atPath:))
  }

  static func adoptShellPath(done: @escaping () -> Void = {}) {
    let shell = ProcessInfo.processInfo.environment["SHELL"] ?? "/bin/zsh"
    DispatchQueue.global().async {
      let output = run(shell, ["-l", "-i", "-c", "printf '\\n\(mark)%s\\n' \"$PATH\""], seconds: 10)
      let path = output.flatMap { shellPath(in: $0.text) }
      DispatchQueue.main.async {
        if let path { setenv("PATH", path, 1) }
        done()
      }
    }
  }

  /// Shell profiles print greetings too, so only the marked line counts.
  static func shellPath(in output: String) -> String? {
    let line = output.components(separatedBy: "\n").last { $0.hasPrefix(mark) }
    guard let path = line?.dropFirst(mark.count), path.contains("/") else { return nil }
    return String(path)
  }

  static func run(_ tool: String, _ arguments: [String], seconds: Double)
    -> (text: String, isDone: Bool)?
  {
    let process = Process()
    let output = Pipe()
    process.executableURL = URL(fileURLWithPath: tool)
    process.arguments = arguments
    process.currentDirectoryURL = FileManager.default.temporaryDirectory
    process.standardInput = FileHandle.nullDevice
    process.standardOutput = output
    process.standardError = FileHandle.nullDevice
    guard (try? process.run()) != nil else { return nil }
    // An interactive shell ignores the polite signal.
    let watchdog = DispatchWorkItem { kill(process.processIdentifier, SIGKILL) }
    DispatchQueue.global().asyncAfter(deadline: .now() + seconds, execute: watchdog)
    let data = output.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    watchdog.cancel()
    return (String(decoding: data, as: UTF8.self), process.terminationStatus == 0)
  }
}

/// Whether Claude Code is signed in. Asks Claude Code itself and never sees the login.
final class ClaudeAccount {
  private struct Answer: Decodable { let loggedIn: Bool }

  /// nil until it is known, and for old versions that can't tell.
  private(set) var isSignedIn: Bool?
  private var askedAt = Date.distantPast
  private var isBusy = false

  /// Cheap to call often: it asks at most every few seconds, and rarely once signed in.
  func refresh(now: Date = Date()) {
    let pause: TimeInterval = isSignedIn == true ? 60 : 4
    guard !isBusy, now.timeIntervalSince(askedAt) > pause, let claude = Brain.findClaude()
    else { return }
    isBusy = true
    askedAt = now
    DispatchQueue.global().async {
      let output = Tool.run(claude, ["auth", "status"], seconds: 20)
      let answer = output.flatMap { ClaudeAccount.parse($0.text) }
      DispatchQueue.main.async {
        self.isBusy = false
        self.isSignedIn = answer
      }
    }
  }

  static func parse(_ text: String) -> Bool? {
    (try? JSONDecoder().decode(Answer.self, from: Data(text.utf8)))?.loggedIn
  }
}

/// One button that installs a tool and signs in. It runs in Terminal, so the user sees every step,
/// and the sign-in happens in the browser: the pet never gets a password or a token.
enum Connect: String {
  case claude, gitHub

  func start() {
    let file = FileManager.default.temporaryDirectory
      .appendingPathComponent("Krabik - connect \(rawValue).command")
    do {
      try Data(script.utf8).write(to: file, options: .atomic)
      try FileManager.default.setAttributes(
        [.posixPermissions: 0o700], ofItemAtPath: file.path)
      // Not the default app for .command files: that can be an editor.
      let terminal = URL(fileURLWithPath: "/System/Applications/Utilities/Terminal.app")
      NSWorkspace.shared.open(
        [file], withApplicationAt: terminal, configuration: NSWorkspace.OpenConfiguration())
    } catch { NSLog("Krabik connect: \(error.localizedDescription)") }
  }

  var script: String {
    let path = ProcessInfo.processInfo.environment["PATH"] ?? "/usr/bin:/bin"
    let quoted = path.replacingOccurrences(of: "'", with: "'\\''")
    return """
      #!/bin/bash
      export PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:"'\(quoted)'":/usr/bin:/bin"
      cd "$HOME"
      clear
      fail() { echo; echo "⚠️  $1"; echo "Close this window and press the button again to retry."; exit 1; }

      """ + (self == .claude ? Connect.claudeSteps : Connect.gitHubSteps)
  }

  private static let claudeSteps = """
    echo "🐾 Connecting Claude Code"; echo
    if ! command -v claude >/dev/null; then
      echo "Installing Claude Code from claude.ai..."
      installer="$(curl -fsSL https://claude.ai/install.sh)" || fail "Could not download Claude Code."
      bash -c "$installer" || fail "Could not install Claude Code."
      hash -r
      command -v claude >/dev/null || fail "Claude Code was installed, but I can't find it."
    fi
    if claude auth status >/dev/null 2>&1; then
      echo "Already signed in."
    else
      echo "Sign in with your Claude account in the browser."
      claude auth login || fail "The sign-in did not finish."
    fi
    echo; echo "✅ Done! Close this window and go back to your pet."

    """

  private static let gitHubSteps = """
    echo "🐾 Connecting GitHub"; echo
    if ! command -v gh >/dev/null; then
      echo "Installing the GitHub CLI..."
      if command -v brew >/dev/null; then
        brew install gh || fail "Homebrew could not install gh."
      else
        latest="$(curl -fsSLI -o /dev/null -w '%{url_effective}' https://github.com/cli/cli/releases/latest)" \\
          || fail "Could not reach GitHub."
        version="${latest##*/v}"
        [ "$(uname -m)" = arm64 ] && arch=arm64 || arch=amd64
        name="gh_${version}_macOS_${arch}"
        folder="$(mktemp -d)"
        trap 'rm -rf "$folder"' EXIT
        from="https://github.com/cli/cli/releases/download/v${version}"
        curl -fL --progress-bar -o "$folder/$name.zip" "$from/$name.zip" || fail "Could not download gh."
        curl -fsSL -o "$folder/sums" "$from/gh_${version}_checksums.txt" || fail "Could not download gh."
        wanted="$(awk -v f="$name.zip" '$2 == f { print $1 }' "$folder/sums")"
        actual="$(shasum -a 256 "$folder/$name.zip" | awk '{ print $1 }')"
        [ -n "$wanted" ] && [ "$wanted" = "$actual" ] || fail "The download is damaged."
        ditto -xk "$folder/$name.zip" "$folder" || fail "Could not unpack gh."
        mkdir -p "$HOME/.local/bin"
        install -m 755 "$folder/$name/bin/gh" "$HOME/.local/bin/gh" || fail "Could not install gh."
      fi
      hash -r
    fi
    if gh auth status --hostname github.com >/dev/null 2>&1; then
      echo "Already signed in."
    else
      echo "Copy the code below, press Enter and paste it in the browser."; echo
      gh auth login --hostname github.com --git-protocol https --web || fail "The sign-in did not finish."
    fi
    echo; echo "✅ Done! Close this window, go back to your pet and choose repositories."

    """
}
