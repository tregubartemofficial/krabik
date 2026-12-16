import CoreAudio
import XCTest

@testable import ClaudePet

final class HeadphonesTests: XCTestCase {
  private func news(_ states: [Bool]) -> [Bool] {
    var headphones = Headphones()
    return states.map { headphones.isJustConnected($0) }
  }

  func testOnlyANewConnectionIsNews() {
    XCTAssertEqual(news([true, true, true]), [false, false, false])
    XCTAssertEqual(news([false, false, true, true, true]), [false, false, false, true, false])
    XCTAssertEqual(
      news([true, true, false, false, true, true]), [false, false, false, false, false, true])
  }

  func testAShortFlickerIsIgnored() {
    XCTAssertFalse(news([false, false, true, false, false]).contains(true))
    XCTAssertFalse(news([true, true, false, true, true]).contains(true))
  }

  func testKindsOfOutput() {
    typealias Output = Headphones.Output
    let builtIn = kAudioDeviceTransportTypeBuiltIn
    let bluetooth = kAudioDeviceTransportTypeBluetooth
    let usb = kAudioDeviceTransportTypeUSB
    XCTAssertFalse(Output(name: "MacBook Pro Speakers", transport: builtIn).isHeadphones)
    XCTAssertTrue(Output(name: "Output", transport: builtIn, source: 0x6864_706E).isHeadphones)
    XCTAssertTrue(Output(name: "AirPods Pro", transport: bluetooth).isHeadphones)
    XCTAssertFalse(Output(name: "Kitchen Speaker", transport: bluetooth).isHeadphones)
    XCTAssertTrue(Output(name: "Arctis", transport: usb, terminals: [0x0402]).isHeadphones)
    XCTAssertFalse(Output(name: "Studio Display", transport: usb).isHeadphones)
  }

  func testThePetJoinsUnlessItIsBusy() {
    let before = Settings.muted
    defer { Settings.muted = before }
    Settings.muted = []
    let pet = Pet(progress: Progress(store: nil))
    pet.joinListening()
    XCTAssertEqual(pet.moment, .headphones)
    pet.start(Moment.runTests)
    pet.joinListening()
    XCTAssertEqual(pet.moment, .runTests)
    pet.moment = nil
    pet.napping = true
    pet.joinListening()
    XCTAssertNil(pet.moment)
    pet.napping = false
    Settings.set([Moment.headphones], on: false)
    pet.joinListening()
    XCTAssertNil(pet.moment)
  }
}
