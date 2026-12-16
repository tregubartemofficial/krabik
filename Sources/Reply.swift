import Foundation

struct Reply {
  var text: String
  var mood: Mood = .neutral
  var action: String?
  var note: (name: String, body: String)?
  var reminders: [(when: String, text: String)] = []
  var cancelled: [Int] = []
  var remembered: [String] = []
  var forgotten: [String] = []
  var reads: [String] = []
  var water: [Int] = []
  var exercises = 0

  func apply(to store: Store, health: Health? = nil, now: Date = Date()) -> [String] {
    var changes: [String] = []
    for reminder in reminders {
      if let due = Store.dueDate(reminder.when, now: now),
        store.addReminder(due: due, text: reminder.text)
      {
        let sameDay = Calendar.current.isDate(due, inSameDayAs: now)
        let time = due.formatted(date: sameDay ? .omitted : .abbreviated, time: .shortened)
        changes.append("⏰ \(time): \(reminder.text)")
      } else {
        changes.append("⚠️ Reminder not set: \(reminder.text)")
      }
    }
    cancelled.forEach(store.removeReminder)
    if let health, health.profile != nil {
      for amount in water where Health.drinkRange.contains(amount) { health.drink(amount) }
      for _ in 0..<min(exercises, 3) { health.finishBreak() }
      if !water.isEmpty || exercises > 0, let summary = health.chatSummary {
        changes.append("💧 \(summary)")
      }
    }
    for fact in forgotten { store.forget(fact) }
    for fact in remembered {
      store.remember(fact)
      changes.append("💾 \(fact)")
    }
    return changes
  }
}

struct Context {
  var actions: [String]
  var facts: [String] = []
  var reminders: [Reminder] = []
  var notes: [(name: String, title: String)] = []
  var health: String?
  var glass = 250
  var limits: String?
}
