import Foundation

extension Pet {
  var actionNames: [String] {
    Pet.moves + Activity.allCases.filter(progress.isUnlocked).map(\.rawValue)
  }

  func perform(_ action: String) {
    switch action {
    case "Dance": dance()
    case "Wave": wave()
    case "Jump": jump()
    case "Jetpack": launch()
    case "Parachute": parachute()
    case "Nap": nap()
    case "Snus": start(.snus)
    case "Bulbulator": start(.bulbulator)
    default:
      if let activity = Activity(rawValue: action), progress.isUnlocked(activity) {
        start(activity)
      }
    }
  }

  /// Drops whatever it was doing and stands still, so the bubble does not travel with it.
  func halt() {
    wake()
    stopActivity()
    danceTicks = 0
    waveTicks = 0
    runTarget = nil
    stride = 0
    vx = 0
  }

  func beginTalk() {
    halt()
    setMood(.listening)
  }

  func endTalk() {
    mood = nil
    isSpeaking = false
  }

  func setMood(_ next: Mood) {
    wake()
    if mood != next { moodTicks = 0 }
    mood = next
  }
}
