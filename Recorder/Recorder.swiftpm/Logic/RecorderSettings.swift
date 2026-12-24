/// Every number that can be tuned, in one place. All of them are [P]. Seconds and radians.
nonisolated struct RecorderSettings {
    // Readings
    var phoneRate = 50.0              // phone readings a second. The AirPods choose their own rate
    var lostAfter = 1.0               // no head reading for this long is `lost`
    var firstReadingWait = 5.0        // how long Start waits for the AirPods

    // Prompts
    var promptsOfEach = 20
    var pause = 3.0...6.0             // from the end of one prompt to the start of the next
    var voiceLimit = 10.0             // a voice that never reports back counts as cut off

    // T-01
    var gapLimit = 1.0                // also T-02
    var pocketMinutes = 10.0
    var lockRounds = 5
    var lockPause = 14.0...16.0       // iOS says "locked" only about 10 seconds after the lock

    // T-02
    var micQuietBefore = 5.0, micQuietAfter = 10.0
    var answerTime = 4.0
    var micRouteWait = 5.0            // how long the AirPods microphone gets to connect

    // T-03 and T-13
    var tries = 10

    // T-05
    var cameraTries = 20, cameraPass = 18
    var nodTravel = 0.17, nodReturn = 0.7
    var shakeSwing = 0.2, shakeTime = 0.9
    var sidewaysShare = 0.6           // a nod keeps yaw and roll under this share of its travel

    // T-06
    var jumpLimit = 0.1
    var soundRounds = 6
    var soundTime = 8.0, silenceTime = 4.0
    var settleTime = 1.0              // the window opens this long after the sound starts, as a question does

    // The soft tone
    var toneHz = 220.0
    var toneLevel: Float = 0.05
}
