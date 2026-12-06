import XCTest
@testable import GuitarBuddy

final class OnsetDetectorTests: XCTestCase {
    func test_rmsOfConstantSignalIsItsMagnitude() {
        XCTAssertEqual(SignalEnergy.rms([0.5, -0.5, 0.5, -0.5]), 0.5, accuracy: 0.0001)
        XCTAssertEqual(SignalEnergy.rms([]), 0)
    }

    func test_firstLoudFrameAfterSilenceIsAnOnset() {
        // Arrange
        let detector = OnsetDetector()
        // Act
        let (_, isOnset) = detector.processing(rms: 0.2)
        // Assert
        XCTAssertTrue(isOnset)
    }

    func test_decayingRingIsNotAnOnset() {
        let (afterStrum, _) = OnsetDetector().processing(rms: 0.2)

        let (_, isOnset) = afterStrum.processing(rms: 0.15)

        XCTAssertFalse(isOnset)
    }

    func test_suddenJumpWhileRingingIsAnOnset() {
        let (ringing, _) = OnsetDetector().processing(rms: 0.1)

        let (_, isOnset) = ringing.processing(rms: 0.25)

        XCTAssertTrue(isOnset)
    }

    func test_jumpBelowTheEnergyFloorIsIgnored() {
        let (quiet, _) = OnsetDetector().processing(rms: 0.001)

        let (_, isOnset) = quiet.processing(rms: 0.005)

        XCTAssertFalse(isOnset)
    }
}
