import XCTest

@testable import Krabik

final class PermissionsTests: FolderTestCase {
  func testSafeCommands() {
    for command in [
      "pnpm lint", "pnpm run test src/app.test.ts", "git status", "git diff --staged",
      "git log --oneline -5", "ls -la src", "cd web && pnpm build", "git branch --show-current",
    ] { XCTAssertTrue(Permissions.isSafeCommand(command), command) }
  }

  func testOtherBuildTools() {
    for command in [
      "npm test", "npm run lint", "yarn test src/a.test.ts", "yarn run build", "bun test",
      "bun run typecheck", "swift test --filter ChatTests", "swift build -c release",
      "cargo test --workspace", "cargo clippy", "cd api && go test ./...", "go vet ./cmd/...",
      "go test -race -v ./internal/store",
    ] { XCTAssertTrue(Permissions.isSafeCommand(command), command) }
    for command in [
      "npm install", "npm build", "npm publish", "npm test --prefix ../x", "npx jest", "bun build a.ts",
      "bun a.ts", "yarn add x", "swift run", "swift package reset", "swift build --scratch-path x",
      "swift test --package-path /x", "cargo run", "cargo install x", "cargo clippy --fix",
      "cargo test --config x", "cargo build --target-dir x", "go run ./...", "go build -o x",
      "go test -exec x", "go test ../...", "go test /etc/...", "go vet -vettool x", "go generate ./...",
    ] { XCTAssertFalse(Permissions.isSafeCommand(command), command) }
  }

  func testUnsafeCommands() {
    for command in [
      "", "unlink a", "pnpm install", "pnpm test --reporter=x", "git push", "git branch -D main",
      "git diff --output=x", "ls; pwd", "ls | sh", "ls > a", "ls $(id)", "ls `id`", "ls /etc",
      "ls ../..", "cat .env", "git show HEAD:.env", "ls && unlink a", "ls\npwd", "ls & pwd",
    ] { XCTAssertFalse(Permissions.isSafeCommand(command), command) }
  }

  func testEditsStayInsideTheProject() throws {
    let project = folder.path
    func isSafe(_ path: String) -> Bool { Permissions.isSafeToEdit(path, in: project) }
    XCTAssertTrue(isSafe("\(project)/src/app.ts"))
    for path in [
      "/etc/hosts", "\(project)-other/a.ts", "\(project)/../a.ts", "src/app.ts",
      "\(project)/.git/config", "\(project)/.github/workflows/ci.yml", "\(project)/.env",
      "\(project)/package.json", "\(project)/run.sh", "\(project)/src/secrets.ts",
      "\(project)/CLAUDE.md", "\(project)/Package.swift", "\(project)/api/Cargo.toml",
      "\(project)/build.rs", "\(project)/.cargo/config.toml", "\(project)/yarn.lock",
    ] { XCTAssertFalse(isSafe(path), path) }
    XCTAssertFalse(Permissions.isSafeToEdit("/a.ts", in: "/"))
  }

  func testLinksAreNotFollowed() throws {
    let manager = FileManager.default
    let project = folder.appendingPathComponent("project")
    let outside = folder.appendingPathComponent("outside")
    for url in [project, outside] {
      try manager.createDirectory(at: url, withIntermediateDirectories: true)
    }
    try manager.createSymbolicLink(
      at: project.appendingPathComponent("link"), withDestinationURL: outside)
    try manager.createSymbolicLink(
      at: project.appendingPathComponent("a.ts"),
      withDestinationURL: outside.appendingPathComponent("a.ts"))
    XCTAssertFalse(
      Permissions.isSafeToEdit(project.path + "/link/a.ts", in: project.path), "linked folder")
    XCTAssertFalse(Permissions.isSafeToEdit(project.path + "/a.ts", in: project.path), "linked file")
  }

  private func canAllow(_ tool: String, _ input: [String: Any]) -> Bool {
    Permissions.assess(tool: tool, input: input, project: folder.path).canAllow
  }

  func testAssess() {
    XCTAssertTrue(canAllow("Bash", ["command": "git status"]))
    XCTAssertFalse(canAllow("Bash", ["command": "git status", "run_in_background": true]))
    XCTAssertFalse(canAllow("Bash", ["command": "git status", "dangerouslyDisableSandbox": true]))
    XCTAssertTrue(canAllow("WebFetch", ["url": "https://example.com"]))
    XCTAssertFalse(canAllow("WebFetch", ["url": "http://example.com"]))
    XCTAssertTrue(canAllow("Read", ["file_path": "/a/b.ts"]))
    XCTAssertFalse(canAllow("Read", ["file_path": "/a/.ssh/id_rsa"]))
    XCTAssertFalse(canAllow("SomethingNew", ["a": 1]))
  }

  func testOnlyWhatFitsInTheBubbleCanBeAllowed() {
    // A short path: the folder of the test alone would nearly fill the bubble.
    func edit(_ text: String) -> Bool {
      Permissions.assess(
        tool: "Write", input: ["file_path": "/p/a.ts", "content": text], project: "/p"
      ).canAllow
    }
    XCTAssertTrue(edit("let a = 1"))
    XCTAssertFalse(edit(String(repeating: "a", count: Permissions.maxCharacters)))
    XCTAssertFalse(edit(String(repeating: "\n", count: Permissions.maxLines)))
    XCTAssertFalse(edit("let a = 1 \u{202E} hidden"), "invisible characters")
  }
}
