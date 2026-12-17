// An original chiptune and the sound effects, made from plain waves.
import Foundation

enum Sound { case tick, blip, jump, thud, fall, love, shake, jet, win, fail, ask, magic }

private let rate = 44_100

private enum Wave { case square, triangle, noise }

private struct Track {
  var samples: [Float]

  /// A note that slides from one pitch to another and fades out.
  mutating func tone(_ wave: Wave, at start: Double, length: Double, from: Double, to: Double? = nil, volume: Float) {
    let first = Int(start * Double(rate))
    let count = Int(length * Double(rate))
    var phase = 0.0
    var noise: UInt32 = 0x1234_5678
    var held: Float = 0
    for i in 0..<count where first + i >= 0 && first + i < samples.count {
      let part = Double(i) / Double(count)
      let pitch = from + ((to ?? from) - from) * part
      let before = phase
      phase = (phase + pitch / Double(rate)).truncatingRemainder(dividingBy: 1)
      let value: Float
      switch wave {
      case .square: value = phase < 0.5 ? 1 : -1
      case .triangle: value = Float(4 * abs(phase - 0.5) - 1)
      case .noise:
        if phase < before {
          noise ^= noise << 13
          noise ^= noise >> 17
          noise ^= noise << 5
          held = Float(noise % 2000) / 1000 - 1
        }
        value = held
      }
      let attack = min(1, Double(i) / 200)
      samples[first + i] += value * volume * Float(attack * (1 - part))
    }
  }
}

private func hertz(_ note: Int) -> Double { 440 * pow(2, Double(note - 69) / 12) }

private func music(_ track: inout Track, seconds: Double) {
  let beat = 60.0 / 132
  // C, Am, F, G: two beats a note of the bass, eighths in the melody.
  let roots = [48, 45, 41, 43]
  let chords = [[0, 4, 7, 12], [0, 3, 7, 12], [0, 4, 7, 12], [0, 4, 7, 12]]
  let melody = [0, 2, 1, 3, 2, -1, 1, 0, 3, 2, -1, 1, 0, 1, 2, -1]
  var bar = 0
  while Double(bar) * beat * 4 < seconds {
    let start = Double(bar) * beat * 4
    let root = roots[bar % 4]
    let chord = chords[bar % 4]
    for i in 0..<4 {
      let time = start + Double(i) * beat
      track.tone(.triangle, at: time, length: beat * 0.8, from: hertz(root + (i % 2 == 0 ? 0 : 7) - 12), volume: 0.2)
      track.tone(.noise, at: time + beat / 2, length: 0.04, from: 9000, volume: 0.05)
      if i % 2 == 0 {
        track.tone(.triangle, at: time, length: 0.12, from: 140, to: 40, volume: 0.35)
      } else {
        track.tone(.noise, at: time, length: 0.1, from: 3500, volume: 0.1)
      }
    }
    for i in 0..<8 {
      let step = melody[(bar % 2) * 8 + i]
      if step < 0 { continue }
      let high = (bar / 4) % 2 == 1 ? 24 : 12
      track.tone(.square, at: start + Double(i) * beat / 2, length: beat * 0.45, from: hertz(root + chord[step] + high), volume: 0.055)
    }
    bar += 1
  }
}

private func effect(_ sound: Sound, _ track: inout Track, at time: Double) {
  func notes(_ list: [Int], step: Double, volume: Float = 0.14) {
    for (i, note) in list.enumerated() {
      track.tone(.square, at: time + Double(i) * step, length: step * 1.6, from: hertz(note), volume: volume)
    }
  }
  switch sound {
  case .tick: track.tone(.noise, at: time, length: 0.05, from: 12000, volume: 0.18)
  case .blip: track.tone(.square, at: time, length: 0.09, from: 880, to: 1320, volume: 0.16)
  case .jump: track.tone(.square, at: time, length: 0.25, from: 260, to: 900, volume: 0.14)
  case .thud: track.tone(.triangle, at: time, length: 0.3, from: 160, to: 35, volume: 0.6)
  case .fall: track.tone(.triangle, at: time, length: 2.4, from: 900, to: 220, volume: 0.16)
  case .love: notes([76, 79, 84, 88], step: 0.11)
  case .shake: for i in 0..<12 { track.tone(.square, at: time + Double(i) * 0.09, length: 0.08, from: i % 2 == 0 ? 500 : 330, volume: 0.1) }
  case .jet: track.tone(.noise, at: time, length: 1.3, from: 900, to: 5000, volume: 0.22)
  case .win: notes([72, 76, 79, 84], step: 0.09)
  case .fail: notes([60, 56, 51], step: 0.18, volume: 0.18)
  case .ask: notes([79, 86], step: 0.1)
  case .magic: notes([72, 79, 76, 83, 88], step: 0.05, volume: 0.1)
  }
}

/// A mono 16 bit WAV as long as the video.
func writeSoundtrack(to url: URL, frames: Int, sounds: [(Sound, Int)]) throws {
  let seconds = Double(frames) / 30
  var track = Track(samples: Array(repeating: 0, count: Int(seconds * Double(rate))))
  music(&track, seconds: seconds)
  for (sound, frame) in sounds { effect(sound, &track, at: Double(frame) / 30) }
  // Fades out at the end.
  let fade = rate * 2
  for i in 0..<min(fade, track.samples.count) { track.samples[track.samples.count - 1 - i] *= Float(i) / Float(fade) }

  var data = Data()
  func put(_ value: UInt32, bytes: Int = 4) {
    for i in 0..<bytes { data.append(UInt8(value >> (8 * i) & 255)) }
  }
  let size = track.samples.count * 2
  data.append(contentsOf: "RIFF".utf8)
  put(UInt32(36 + size))
  data.append(contentsOf: "WAVEfmt ".utf8)
  put(16)
  put(1, bytes: 2)
  put(1, bytes: 2)
  put(UInt32(rate))
  put(UInt32(rate * 2))
  put(2, bytes: 2)
  put(16, bytes: 2)
  data.append(contentsOf: "data".utf8)
  put(UInt32(size))
  for sample in track.samples {
    put(UInt32(UInt16(bitPattern: Int16(max(-1, min(1, sample)) * 32000))), bytes: 2)
  }
  try data.write(to: url)
}
