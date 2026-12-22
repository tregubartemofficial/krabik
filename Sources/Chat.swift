import Carbon.HIToolbox
import Cocoa

final class Chat: NSObject, NSTextFieldDelegate {
  static let width: CGFloat = 300
  static let margin: CGFloat = 15
  static let inputPadding = NSSize(width: 6, height: 6)
  static let maxInputHeight: CGFloat = 200
  static let maxTextHeight: CGFloat = 260
  static let idleCloseTicks = 30 * 120
  static let newsCloseTicks = 30 * 60
  static let briefCloseTicks = 30 * 6
  static let buttonHeight: CGFloat = 30
  static let buttonGap: CGFloat = 10
  static let buttonPadding: CGFloat = 9
  static let fieldColor = NSColor(srgbRed: 0.9, green: 0.85, blue: 0.74, alpha: 1)

  static let guardTicks = 24
  static let greeting = "Hi! What's up?"

  struct Choice {
    let title: String
    var isPrimary = true
    var keepsOpen = false
    var run: () -> Void = {}

    static let dismiss = Choice(title: "Dismiss", isPrimary: false)
  }

  struct News {
    let text: String
    var mood: Mood = .reminding
    var isSticky = false
    var isPlain = false
    var isGuarded = false
    /// Shown even during a call, and not replaced by ordinary news.
    var isUrgent = false
    /// Goes away by itself after a few seconds.
    var isBrief = false
    var choices: [Choice] = [.dismiss]
    var isStale: () -> Bool = { false }
  }

  let pet: Pet
  let store: Store
  let health: Health
  let panel: BubblePanel
  let bubble = BubbleView()
  let scroll = NSScrollView()
  let label = ReplyView(frame: NSRect(x: 0, y: 0, width: 100, height: 100))
  let input = NSTextField()
  let inputBox = NSBox()
  let brain = Brain()
  let noteButton = NSButton(title: "", target: nil, action: nil)
  var noteURL: URL? { didSet { noteButton.isHidden = noteURL == nil } }

  let windowButton = NSButton(title: "", target: nil, action: nil)
  private lazy var reader = Reader()

  private(set) var isOpen = false
  private var isShowingOffline = false
  var fullText = NSAttributedString()
  var shown = 0
  private var pendingAction: String?
  private var waiting = false
  /// The answer is being written and its beginning is on the screen.
  private(set) var isStreaming = false
  private var quietTicks = 0
  private var closeAfter = Chat.idleCloseTicks
  private var news: [News] = []
  private var current: News?
  var buttons: [PixelButton] = []
  var isNews: Bool { current != nil }
  private var deferred: (() -> Void)?
  var isQuiet: () -> Bool = { false }
  /// The user hid the pet by hand: then even urgent news waits.
  var isHidden: () -> Bool = { false }
  var limits: () -> String? = { nil }
  var status: () -> ClaudeStatus = { .current }
  var startPomodoro: () -> Void = {}
  var stopPomodoro: () -> Void = {}

  init(pet: Pet, store: Store, health: Health) {
    self.pet = pet
    self.health = health
    self.store = store
    panel = BubblePanel(
      contentRect: NSRect(x: 0, y: 0, width: Chat.width, height: 100),
      styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    super.init()
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = false
    panel.level = .floating
    panel.hidesOnDeactivate = false
    panel.collectionBehavior = NSWindow.onEveryDesktop
    panel.contentView = bubble

    let ink = palette["E"]!
    label.isEditable = false
    label.isSelectable = true
    label.drawsBackground = false
    label.textContainerInset = .zero
    label.textContainer?.lineFragmentPadding = 2
    label.isVerticallyResizable = false
    scroll.drawsBackground = false
    scroll.borderType = .noBorder
    scroll.hasVerticalScroller = true
    scroll.autohidesScrollers = true
    scroll.scrollerStyle = .overlay
    scroll.documentView = label
    label.linkTextAttributes = RichText.linkAttributes
    label.onKey = { [weak self] event in
      guard let self else { return }
      if Int(event.keyCode) == kVK_Escape { return self.close() }
      self.panel.makeFirstResponder(self.input)
      self.input.currentEditor()?.moveToEndOfDocument(nil)
      self.input.currentEditor()?.keyDown(with: event)
    }
    input.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
    input.textColor = ink
    input.isBordered = false
    input.drawsBackground = false
    inputBox.boxType = .custom
    inputBox.borderWidth = 0
    inputBox.fillColor = Chat.fieldColor
    input.focusRingType = .none
    input.usesSingleLineMode = false
    input.maximumNumberOfLines = 0
    input.lineBreakMode = .byWordWrapping
    input.cell?.wraps = true
    input.cell?.isScrollable = false
    setPlaceholder("Type and press Enter")
    input.delegate = self
    panel.title = "Krabik's bubble"
    bubble.setAccessibilityElement(true)
    bubble.setAccessibilityRole(.group)
    bubble.setAccessibilityLabel("Krabik's bubble")
    label.setAccessibilityLabel("Krabik says")
    input.setAccessibilityLabel("Message to Krabik")
    bubble.appearance = NSAppearance(named: .aqua)
    noteButton.isBordered = false
    noteButton.alignment = .left
    noteButton.lineBreakMode = .byTruncatingMiddle
    noteButton.isHidden = true
    noteButton.target = self
    noteButton.action = #selector(openNote)
    windowButton.attributedTitle = Chat.linkTitle("Open in a window")
    windowButton.isBordered = false
    windowButton.alignment = .right
    windowButton.isHidden = true
    windowButton.target = self
    windowButton.action = #selector(openReader)
    bubble.addSubview(noteButton)
    bubble.addSubview(windowButton)
    bubble.addSubview(scroll)
    bubble.addSubview(inputBox)
    pet.onClick = { [weak self] in
      guard let self, self.isOpen, !self.panel.isKeyWindow else { return false }
      self.close()
      return true
    }
    bubble.addSubview(input)
  }

  func toggle() { isOpen ? close() : open() }

  func open() {
    if !waiting && status() == .notInstalled { return ask(Chat.installHelp) }
    isOpen = true
    quietTicks = 0
    closeAfter = Chat.idleCloseTicks
    if !waiting { pet.beginTalk() }
    if fullText.length == 0 || isNews || fullText.string == Chat.greeting { greet() }
    if !waiting { refreshStatus() }
    reveal()
    panel.makeKeyAndOrderFront(nil)
    panel.makeFirstResponder(input)
  }

  func close() {
    isOpen = false
    panel.orderOut(nil)
    if !waiting {
      pendingAction = nil
      pet.endTalk()
    }
  }

  func stop() {
    guard waiting else { return }
    brain.cancel()
    deferred = nil
    waiting = false
    isStreaming = false
    show("Okay, I stopped.")
    if isOpen { pet.setMood(.listening) } else { pet.endTalk() }
  }

  var isBusy: Bool { waiting }

  @objc private func openNote() {
    if let noteURL { NSWorkspace.shared.open(noteURL) }
  }

  @objc private func openReader() { reader.show(fullText) }

  // MARK: Can the pet talk?

  static var installHelp: News {
    News(
      text: "I can't talk yet: Claude Code is not installed. Connect installs it and signs you in, "
        + "then press \(Settings.shortcut.label) again. I can still walk, play and remind you of water.",
      mood: .confused, isPlain: true,
      choices: [
        Choice(title: "Connect") { Connect.claude.start() },
        Choice(title: "Read more", isPrimary: false) { ClaudeStatus.openInstallGuide() },
        .dismiss,
      ])
  }

  static var signInHelp: News {
    News(
      text: ChatError.notSignedIn.message, mood: .confused, isPlain: true,
      choices: [Choice(title: "Sign in") { Connect.claude.start() }, .dismiss])
  }

  private func setPlaceholder(_ text: String) {
    guard input.placeholderAttributedString?.string != text else { return }
    input.placeholderAttributedString = NSAttributedString(
      string: text,
      attributes: [
        .foregroundColor: palette["E"]!.withAlphaComponent(0.45), .font: input.font!,
      ])
  }

  /// Keeps the hint in the input up to date. An answer on the screen is never replaced: only the
  /// offline message itself goes away when the connection is back.
  private func refreshStatus() {
    let isOffline = status() == .offline
    setPlaceholder(isOffline ? "Offline: no internet" : "Type and press Enter")
    guard !isOffline, isShowingOffline else { return }
    pet.setMood(.listening)
    show("I'm back online! What's up?")
  }

  private func greet() {
    guard status() == .offline else { return show(Chat.greeting) }
    show("I'm offline: no internet connection. I can talk again when it is back.")
    isShowingOffline = true
    pet.setMood(.sad)
  }

  @objc private func choose(_ sender: PixelButton) {
    guard let news = current, news.choices.indices.contains(sender.tag), sender.isReady,
      !news.isStale()
    else { return }
    let choice = news.choices[sender.tag]
    if !choice.keepsOpen { close() }
    choice.run()
  }

  func announce(_ item: News) {
    news.removeAll { $0.text == item.text && !item.isGuarded }
    news.append(item)
  }

  func showNews(_ item: News) {
    show(item.text)
    if item.isPlain { fullText = RichText.plain(item.text) }
    current = item
    for (index, choice) in item.choices.enumerated() {
      let button = PixelButton(title: choice.title, target: self, action: #selector(choose(_:)))
      button.tag = index
      button.isPrimary = choice.isPrimary
      button.isReady = !item.isGuarded
      bubble.addSubview(button)
      buttons.append(button)
    }
    input.isHidden = true
    inputBox.isHidden = true
    if item.isPlain { reveal() } else { layout() }
  }

  func ask(_ item: News) {
    guard !waiting else { return open() }
    isOpen = true
    pet.beginTalk()
    noteURL = nil
    showNews(item)
    quietTicks = 0
    closeAfter = item.isBrief ? Chat.briefCloseTicks : Chat.newsCloseTicks
    panel.orderFrontRegardless()
  }

  func closeBrief() {
    if isOpen, current?.isBrief == true { close() }
  }

  func transform(_ text: String, _ action: ClipboardAction) {
    work("\(action.rawValue)...", { [brain] in brain.transform(text, action, done: $0) }) {
      $0.text
    }
  }

  func explain(_ file: URL) {
    guard let report = FileReader.report(file) else {
      return ask(News(text: "There is a private key inside, so I won't send it.", mood: .confused))
    }
    work(
      "Looking at \(file.lastPathComponent)...",
      { [brain] in brain.look(report, system: FileReader.system, done: $0) }) { $0.text }
  }

  func describe(_ source: CGImageSource) {
    guard let image = Picture.jpeg(source) else {
      return ask(News(text: "I can't open this picture.", mood: .confused))
    }
    work(
      "Looking at the picture...",
      { [brain] in
        brain.look("Describe this picture.", image: image, system: Picture.system, done: $0)
      }) { $0.text }
  }

  /// Writes a note for a new chat and puts it on the clipboard.
  func summarize(_ conversation: String) {
    work("Writing a summary...", { [brain] in brain.handoff(conversation, done: $0) }) { reply in
      Clipboard.write(reply.text)
      return "Copied! Paste this into a new chat:\n\n\(reply.text)"
    }
  }

  private func work(
    _ label: String, _ start: (@escaping (Result<Reply, ChatError>) -> Void) -> Void,
    shown: @escaping (Reply) -> String
  ) {
    guard !waiting else { return }
    waiting = true
    quietTicks = 0
    pet.setMood(.thinking)
    show(label)
    reveal()
    present()
    start { [weak self] result in
      guard let self else { return }
      let deliver = { [weak self] in
        guard let self else { return }
        self.waiting = false
        switch result {
        case .success(let reply):
          let copy = Choice(title: "Copy") { Clipboard.write(reply.text) }
          self.announce(
            News(
              text: shown(reply), mood: .proud, isSticky: true, isPlain: true,
              choices: [copy, .dismiss]))
        case .failure(.notInstalled): self.announce(Chat.installHelp)
        case .failure(.notSignedIn): self.announce(Chat.signInHelp)
        case .failure(.offline):
          self.announce(News(text: "I'm offline. Try again when the internet is back.", mood: .sad))
        case .failure(let error): self.announce(News(text: error.message, mood: .confused))
        }
        self.quietTicks = 150
      }
      if self.isQuiet() && !self.isOpen { self.deferred = deliver } else { deliver() }
    }
  }

  private func deliverNews() {
    news.removeAll { $0.isStale() }
    if isOpen, let current, current.isStale() { close() }
    guard !news.isEmpty, !waiting, !isHidden(), !pet.dragging else { return }
    let urgent = news.firstIndex { $0.isUrgent }
    guard urgent != nil || !isQuiet() else { return }
    guard pet.isSettled else { return pet.comeOutOfHiding() }
    if isOpen && (quietTicks < 150 || (urgent == nil && !input.stringValue.isEmpty)) { return }
    if isOpen, let current, current.isGuarded || (current.isUrgent && urgent == nil) { return }
    let next = news.remove(at: urgent ?? 0)
    pendingAction = nil
    noteURL = nil
    let plan = pet.moment == .planReady ? pet.momentAim : nil
    pet.halt()
    pet.setMood(next.mood)
    if let plan { pet.start(.planReady, aim: plan) }
    showNews(next)
    quietTicks = 0
    closeAfter = next.isSticky ? .max : Chat.newsCloseTicks
    present()
    Speech.say(next.text, isUrgent: next.isUrgent || next.isGuarded)
    if Settings.sounds { NSSound(named: Settings.soundName)?.play() }
  }

  private func present() {
    guard !isOpen else { return }
    isOpen = true
    layout()
    panel.orderFrontRegardless()
  }

  func forget() {
    stop()
    brain.forget()
    noteURL = nil
    show("Who are you? Just kidding. Fresh start!")
  }

  func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
    switch selector {
    case #selector(NSResponder.insertNewline(_:)):
      if NSApp.currentEvent?.modifierFlags.contains(.shift) == true {
        textView.insertNewlineIgnoringFieldEditor(nil)
      } else {
        send()
      }
    case #selector(NSResponder.cancelOperation(_:)): close()
    default: return false
    }
    return true
  }

  func controlTextDidChange(_ notification: Notification) {
    quietTicks = 0
    layout()
    if !waiting && pet.activity == nil && shown >= fullText.length { pet.setMood(.listening) }
  }

  private func send() {
    let message = input.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !message.isEmpty, !waiting else { return }
    input.stringValue = ""
    quietTicks = 0
    waiting = true
    closeAfter = Chat.idleCloseTicks
    pendingAction = nil
    noteURL = nil
    pet.stopActivity()
    pet.setMood(.thinking)
    show("...")
    let progress: (String) -> Void = { [weak self] step in
      guard let self else { return }
      self.isStreaming = false
      self.pet.setMood(.researching)
      self.show(step)
      self.reveal()
    }
    let context = Context(
      actions: pet.actionNames, facts: store.facts, reminders: store.reminders,
      notes: Notes.list(), health: health.chatSummary,
      glass: health.profile?.glass ?? 250, limits: limits())
    let partial: (String, Mood) -> Void = { [weak self] in self?.stream($0, mood: $1) }
    brain.ask(message, context: context, progress: progress, partial: partial) {
      [weak self] result in
      guard let self else { return }
      if self.isQuiet() && !self.isOpen {
        self.deferred = { [weak self] in self?.receive(result, to: message) }
      } else {
        self.receive(result, to: message)
      }
    }
  }

  private func receive(_ result: Result<Reply, ChatError>, to message: String) {
    waiting = false
    quietTicks = 0
    let wasStreaming = isStreaming
    isStreaming = false
    switch result {
    case .success(let reply):
      pet.setMood(reply.mood)
      pendingAction = reply.action
      var text = reply.text
      if let note = reply.note {
        do { noteURL = try Notes.save(name: note.name, body: note.body) } catch {
          text += " But I could not save the note: \(error.localizedDescription)"
        }
      }
      let changes = reply.apply(to: store, health: health)
      if !changes.isEmpty { text += "\n\n" + changes.joined(separator: "\n") }
      if wasStreaming { update(text) } else { show(text) }
      Speech.say(fullText.string)
    case .failure(let error):
      // Nothing was answered, so the user does not have to type it again.
      if input.stringValue.isEmpty { input.stringValue = message }
      if error == .notInstalled { return ask(Chat.installHelp) }
      if error == .notSignedIn { return ask(Chat.signInHelp) }
      pet.setMood(error == .offline ? .sad : .confused)
      show(error.message)
      Speech.say(error.message)
      isShowingOffline = error == .offline && status() == .offline
    }
    present()
  }

  func show(_ text: String) {
    current = nil
    isShowingOffline = false
    buttons.forEach { $0.removeFromSuperview() }
    buttons = []
    input.isHidden = false
    inputBox.isHidden = false
    fullText = RichText.make(text)
    shown = 0
    layout()
  }

  /// Shows the answer while it is being written.
  func stream(_ text: String, mood: Mood) {
    guard waiting else { return }
    if !isStreaming || pet.mood != mood { pet.setMood(mood) }
    isStreaming = true
    update(text)
  }

  /// Changes the text and keeps what is already on the screen as far as it is the same.
  private func update(_ text: String) {
    let next = RichText.make(text)
    let same = (fullText.string as NSString).commonPrefix(with: next.string, options: .literal)
    fullText = next
    shown = min(shown, (same as NSString).length)
    layout()
  }

  func reveal() {
    shown = fullText.length
    layout()
  }

  func tick() {
    if let deliver = deferred, isOpen || !isQuiet() {
      deferred = nil
      deliver()
    }
    deliverNews()
    guard isOpen else { return }
    quietTicks += 1
    if quietTicks % 30 == 0 && !waiting && !isNews { refreshStatus() }
    for button in buttons {
      button.isReady = current?.isGuarded != true || quietTicks > Chat.guardTicks
    }
    if quietTicks > closeAfter && !waiting && input.stringValue.isEmpty { return close() }
    if shown < fullText.length {
      shown = pet.isStill ? fullText.length : min(fullText.length, shown + 2)
      renderShown()
    }
    if !waiting, shown == fullText.length, let action = pendingAction {
      pendingAction = nil
      switch action {
      case "Start pomodoro": startPomodoro()
      case "Stop pomodoro": stopPomodoro()
      default: pet.perform(action)
      }
    }
    pet.isSpeaking = (!waiting || isStreaming) && shown < fullText.length
    place()
  }
}
