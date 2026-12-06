import XCTest
@testable import GuitarBuddy

@MainActor
final class ScreenWakeLockTests: XCTestCase {
    private var appliedStates: [Bool] = []

    private func makeLock() -> ScreenWakeLock {
        ScreenWakeLock { [unowned self] isDisabled in self.appliedStates.append(isDisabled) }
    }

    func test_acquireDisablesIdleTimer() {
        // Arrange
        let lock = makeLock()
        // Act
        lock.acquire("tuner")
        // Assert
        XCTAssertEqual(appliedStates.last, true)
    }

    func test_releaseLastHolderReenablesIdleTimer() {
        let lock = makeLock()
        lock.acquire("tuner")

        lock.release("tuner")

        XCTAssertEqual(appliedStates.last, false)
    }

    func test_overlappingHoldersKeepScreenAwakeUntilAllRelease() {
        // A tab switch can run the new tab's appear before the old tab's disappear.
        let lock = makeLock()
        lock.acquire("tuner")
        lock.acquire("hum")

        lock.release("tuner")
        XCTAssertEqual(appliedStates.last, true)

        lock.release("hum")
        XCTAssertEqual(appliedStates.last, false)
    }

    func test_repeatedAcquireAndUnknownReleaseAreHarmless() {
        let lock = makeLock()
        lock.acquire("tuner")
        lock.acquire("tuner")
        lock.release("never-acquired")
        XCTAssertEqual(appliedStates.last, true)

        lock.release("tuner")

        XCTAssertEqual(appliedStates.last, false)
    }
}
