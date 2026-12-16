import Cocoa

// Sizes and places of everything inside the bubble, and of the bubble next to the pet.

extension Chat {
  private func textHeight(_ text: String, font: NSFont, width: CGFloat) -> CGFloat {
    let cell = NSTextFieldCell(textCell: text.isEmpty || text.hasSuffix("\n") ? text + " " : text)
    cell.font = font
    cell.wraps = true
    cell.lineBreakMode = .byWordWrapping
    return ceil(cell.cellSize(forBounds: NSRect(x: 0, y: 0, width: width, height: 10_000)).height)
  }

  func renderShown() {
    guard shown > 0 else { return label.string = "" }
    let safe = (fullText.string as NSString).rangeOfComposedCharacterSequences(
      for: NSRange(location: 0, length: shown))
    label.textStorage?.setAttributedString(fullText.attributedSubstring(from: safe))
  }

  /// Puts buttons side by side while their titles fit, and the rest on the next row.
  private func buttonRows(width: CGFloat) -> [[PixelButton]] {
    let limit = buttons.count == 4 ? 2 : 3
    var rows: [[PixelButton]] = []
    var used: CGFloat = 0
    for button in buttons {
      let needed = button.titleWidth + 2 * Chat.buttonPadding
      if let last = rows.last, last.count < limit, used + Chat.buttonGap + needed <= width {
        rows[rows.count - 1].append(button)
        used += Chat.buttonGap + needed
      } else {
        rows.append([button])
        used = needed
      }
    }
    return rows
  }

  static func linkTitle(_ text: String) -> NSAttributedString {
    NSAttributedString(
      string: text,
      attributes: [
        .font: NSFont.monospacedSystemFont(ofSize: 12, weight: .bold),
        .foregroundColor: palette["R"]!, .underlineStyle: NSUnderlineStyle.single.rawValue,
      ])
  }

  func layout() {
    let textWidth = Chat.width - 2 * Chat.margin
    let measured = fullText.boundingRect(
      with: NSSize(width: textWidth - 4, height: 10_000),
      options: [.usesLineFragmentOrigin, .usesFontLeading])
    let fullHeight = ceil(measured.height) + 1
    let labelHeight = min(Chat.maxTextHeight, fullHeight)
    renderShown()

    let padding = Chat.inputPadding
    let inputWidth = textWidth - 2 * padding.width
    let inputHeight = min(
      Chat.maxInputHeight, textHeight(input.stringValue, font: input.font!, width: inputWidth))
    let rows = buttonRows(width: textWidth)
    let buttonArea = CGFloat(max(1, rows.count)) * (Chat.buttonHeight + 8) - 8
    let box = NSRect(
      x: Chat.margin, y: BubbleView.tail + 12, width: textWidth,
      height: isNews ? buttonArea : inputHeight + 2 * padding.height)
    for (row, line) in rows.enumerated() {
      // Every button of a row gets its title plus an equal share of the free space.
      let used = line.map(\.titleWidth).reduce(0, +) + Chat.buttonGap * CGFloat(line.count - 1)
      let extra = (textWidth - used) / CGFloat(line.count)
      var x = box.minX
      for button in line {
        let width = button.titleWidth + extra
        button.frame = NSRect(
          x: x, y: box.maxY - Chat.buttonHeight - CGFloat(row) * (Chat.buttonHeight + 8),
          width: width, height: Chat.buttonHeight)
        x += width + Chat.buttonGap
      }
    }

    let isLong = fullHeight > Chat.maxTextHeight
    windowButton.isHidden = !isLong
    let noteHeight: CGFloat = noteURL == nil && !isLong ? 0 : 24
    if let noteURL {
      noteButton.attributedTitle = Chat.linkTitle("Open \(noteURL.lastPathComponent)")
    }
    let windowWidth = isLong ? min(textWidth, ceil(windowButton.attributedTitle.size().width) + 4) : 0
    windowButton.frame = NSRect(
      x: Chat.margin + textWidth - windowWidth, y: box.maxY + 8, width: windowWidth, height: 18)
    noteButton.frame = NSRect(
      x: Chat.margin, y: box.maxY + 8,
      width: textWidth - (isLong ? windowWidth + Chat.buttonGap : 0), height: 18)
    let size = NSSize(width: Chat.width, height: box.maxY + 10 + noteHeight + labelHeight + 14)
    if panel.frame.size != size { panel.setContentSize(size) }
    inputBox.frame = box
    input.frame = box.insetBy(dx: padding.width, dy: padding.height)
    scroll.frame = NSRect(
      x: Chat.margin, y: box.maxY + 10 + noteHeight, width: textWidth, height: labelHeight)
    label.frame = NSRect(x: 0, y: 0, width: textWidth, height: fullHeight)
    bubble.needsDisplay = true
    place()
  }

  func place() {
    let area = pet.area
    let center = pet.x + pet.width / 2
    let x = max(area.minX + 6, min(area.maxX - Chat.width - 6, center - Chat.width / 2))
    let above = pet.y + 24 * pixel
    // High up on a window there is no room above the pet, so the bubble hangs below it.
    let below = pet.y - 4 * pixel - panel.frame.height
    let isBelow = above + panel.frame.height > area.maxY && below >= area.minY
    bubble.isBelow = isBelow
    let y = isBelow ? below : min(above, area.maxY - panel.frame.height)
    panel.setFrameOrigin(NSPoint(x: x, y: y))
    bubble.tailX = max(24, min(Chat.width - 24, center - x))
  }
}
