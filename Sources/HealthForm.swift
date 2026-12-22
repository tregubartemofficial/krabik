import Cocoa

final class HealthForm: NSObject, NSWindowDelegate {
  private let window: NSWindow
  private let weight = NSTextField()
  private let goal = NSTextField()
  private let glass = NSPopUpButton()
  private let activity = NSPopUpButton()
  private let wake = NSPopUpButton()
  private let sleep = NSPopUpButton()
  private let level = NSPopUpButton()
  private let every = NSPopUpButton()
  private let water = NSButton(checkboxWithTitle: "Remind me to drink", target: nil, action: nil)
  private let breaks = NSButton(checkboxWithTitle: "Remind me to move", target: nil, action: nil)
  private let careful: [(BodyPart, NSButton)] = BodyPart.allCases.map {
    ($0, NSButton(checkboxWithTitle: $0.rawValue, target: nil, action: nil))
  }
  private let summary = NSTextField(wrappingLabelWithString: "")
  private let onSave: (HealthProfile) -> Void

  private static let glasses = [150, 200, 250, 300, 350, 500]
  private static let pauses = [45, 60, 90, 120]

  init(_ profile: HealthProfile, onSave: @escaping (HealthProfile) -> Void) {
    self.onSave = onSave
    window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 400, height: 420), styleMask: [.titled, .closable],
      backing: .buffered, defer: false)
    super.init()
    window.title = "My data"
    window.isReleasedWhenClosed = false
    let hours = (0..<24).map { String(format: "%02d:00", $0) }
    glass.addItems(withTitles: HealthForm.glasses.map { "\($0) ml" })
    activity.addItems(withTitles: HealthProfile.Activity.allCases.map(\.title))
    wake.addItems(withTitles: hours)
    sleep.addItems(withTitles: hours)
    level.addItems(withTitles: HealthProfile.Level.allCases.map(\.title))
    every.addItems(withTitles: HealthForm.pauses.map { "Every \($0) min at the Mac" })

    weight.stringValue = profile.weight.map { String(Int($0)) } ?? ""
    weight.placeholderString = "kg"
    goal.stringValue = profile.customGoal.map(String.init) ?? ""
    goal.placeholderString = "ml, empty = calculated"
    glass.selectItem(at: HealthForm.glasses.firstIndex(of: profile.glass) ?? 2)
    activity.selectItem(at: HealthProfile.Activity.allCases.firstIndex(of: profile.activity) ?? 1)
    wake.selectItem(at: profile.wake)
    sleep.selectItem(at: profile.sleep)
    level.selectItem(at: HealthProfile.Level.allCases.firstIndex(of: profile.level) ?? 0)
    every.selectItem(at: HealthForm.pauses.firstIndex(of: profile.breakEvery) ?? 1)
    water.state = profile.remindsWater ? .on : .off
    breaks.state = profile.remindsBreaks ? .on : .off
    for (part, box) in careful { box.state = profile.careful.contains(part) ? .on : .off }

    let names: [(NSView, String)] = [
      (weight, "Weight in kilograms"), (activity, "Activity"), (goal, "Water goal in milliliters"),
      (glass, "Glass"), (wake, "Day starts"), (sleep, "Day ends"), (level, "Exercises"),
      (every, "Breaks"),
    ]
    for (view, name) in names { view.setAccessibilityLabel(name) }
    for (part, box) in careful { box.setAccessibilityLabel("Go easy on \(part.rawValue)") }
    let parts = NSStackView(views: careful.map(\.1))
    let rows: [[NSView]] = [
      [text("Weight"), weight], [text("Activity"), activity], [text("Water goal"), goal],
      [text("Glass"), glass], [text("Day starts"), wake], [text("Day ends"), sleep],
      [text("Exercises"), level], [text("Go easy on"), parts], [text("Breaks"), every],
      [NSGridCell.emptyContentView, water], [NSGridCell.emptyContentView, breaks],
    ]
    let grid = NSGridView(views: rows)
    grid.column(at: 0).xPlacement = .trailing
    grid.rowSpacing = 8
    for field in [weight, goal] {
      field.widthAnchor.constraint(equalToConstant: 180).isActive = true
      field.target = self
      field.action = #selector(refresh)
    }
    for button in [activity, glass] {
      button.target = self
      button.action = #selector(refresh)
    }
    summary.textColor = .secondaryLabelColor
    summary.font = .systemFont(ofSize: 11)
    summary.preferredMaxLayoutWidth = 360
    let save = NSButton(title: "Save", target: self, action: #selector(save(_:)))
    save.keyEquivalent = "\r"
    let stack = NSStackView(views: [grid, summary, save])
    stack.orientation = .vertical
    stack.spacing = 14
    stack.edgeInsets = NSEdgeInsets(top: 18, left: 20, bottom: 18, right: 20)
    window.contentView = stack
    window.setContentSize(stack.fittingSize)
    refresh()
  }

  var content: NSView { window.contentView! }

  func show() {
    window.center()
    NSApp.activate(ignoringOtherApps: true)
    window.makeKeyAndOrderFront(nil)
  }

  private func text(_ title: String) -> NSTextField { NSTextField(labelWithString: title) }

  private var profile: HealthProfile {
    var profile = HealthProfile()
    let number = Double(weight.stringValue.replacingOccurrences(of: ",", with: "."))
    profile.weight = number.flatMap { (30...250).contains($0) ? $0 : nil }
    profile.customGoal = Int(goal.stringValue).flatMap {
      HealthProfile.goalRange.contains($0) ? $0 : nil
    }
    profile.activity = HealthProfile.Activity.allCases[max(0, activity.indexOfSelectedItem)]
    profile.glass = HealthForm.glasses[max(0, glass.indexOfSelectedItem)]
    profile.wake = max(0, wake.indexOfSelectedItem)
    profile.sleep = max(0, sleep.indexOfSelectedItem)
    profile.level = HealthProfile.Level.allCases[max(0, level.indexOfSelectedItem)]
    profile.breakEvery = HealthForm.pauses[max(0, every.indexOfSelectedItem)]
    profile.careful = careful.filter { $0.1.state == .on }.map(\.0)
    profile.remindsWater = water.state == .on
    profile.remindsBreaks = breaks.state == .on
    return profile
  }

  private var mistake: String? {
    let profile = profile
    if !weight.stringValue.isEmpty && profile.weight == nil { return "Weight must be 30-250 kg." }
    if !goal.stringValue.isEmpty && profile.customGoal == nil {
      return "Water goal must be \(HealthProfile.goalRange.lowerBound)"
        + "-\(HealthProfile.goalRange.upperBound) ml."
    }
    return profile.wake == profile.sleep ? "The day must start and end at different hours." : nil
  }

  @objc private func refresh() {
    summary.stringValue =
      mistake
      ?? "Goal: \(profile.goal) ml a day. A rough estimate from weight and activity, not medical "
      + "advice. If a doctor gave you a water limit, enter it as the goal."
  }

  @objc private func save(_ sender: Any?) {
    refresh()
    guard mistake == nil else { return NSSound.beep() }
    onSave(profile)
    window.close()
  }
}
