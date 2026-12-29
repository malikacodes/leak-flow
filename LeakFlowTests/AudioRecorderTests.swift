import XCTest
import AVFoundation
@testable import LeakFlow

/// An engine that refuses to start, like the real one does when the mic isn't ready
private final class StuckEngine: AVAudioEngine, @unchecked Sendable {
    struct NotReady: Error {}

    override func start() throws {
        throw NotReady()
    }
}

final class AudioRecorderTests: XCTestCase {

    // Protects against the December 26 crash: the mic didn't start once, and the
    // next press of the key took the whole app down. Without the fix, the second
    // try here hits the same "nullptr == Tap()" error that closed the app.
    // A mixer stands in for the mic, so this never listens to anything.
    func testStart_afterAFailedStart_canTryAgain() {
        let engine = StuckEngine()
        let pretendMic = AVAudioMixerNode()
        engine.attach(pretendMic)
        let format = pretendMic.outputFormat(forBus: 0)

        for _ in 1...2 {
            XCTAssertThrowsError(
                try AudioRecorder.start(engine, listeningTo: pretendMic, format: format) { _, _ in }
            ) { error in
                XCTAssertTrue(error is StuckEngine.NotReady)
            }
        }
    }
}
