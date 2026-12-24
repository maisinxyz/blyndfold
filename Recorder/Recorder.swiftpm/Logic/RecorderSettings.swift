/// Every number that can be tuned, in one place. All of them are [P]. Seconds and radians.
nonisolated struct RecorderSettings {
    // Readings
    var phoneRate = 50.0              // phone readings a second. The AirPods choose their own rate
    var lostAfter = 1.0               // no head reading for this long is `lost`
    var firstReadingWait = 5.0        // how long Start waits for the AirPods
    var askAgainAfter = 5.0           // connected but no head reading for this long: ask once more
    var clockLimit = 1.0              // a head reading stamped further than this from our clock stops the start
    var savedShare = 0.9              // fewer saved head lines than this share of the readings that came do not count

    // Prompts
    var promptsOfEach = 20
    var pause = 3.0...6.0             // from the end of one prompt to the start of the next
    var swapPause = 7.0...9.0         // T-13 and unlocking take longer: the hands and iOS both need time
    var voiceLimit = 10.0             // a voice that never reports back counts as cut off

    // Check first
    var signTravel = 0.15             // a turn, lean or nod smaller than this says nothing about its sign
    var tapSize = 0.2                 // in g, the least a tap must shake the head and the phone
    var tapLimit = 0.15               // the head and the phone may feel the tap this far apart
    var tapSearch = 1.0               // the phone's shake must be this close to the head's, or it is another one
    var speedShare = 0.5...1.5        // the speed added up, as a share of the angle. A wrong axis gives about 0

    // T-01
    var gapLimit = 1.0                // also T-02
    var pocketMinutes = 10.0
    var darkShare = 0.9               // dark or locked for less than this share of the time does not count
    var lockRounds = 5
    var lockPause = 20.0...22.0       // iOS says "locked" only about 10 seconds after the lock

    // T-02
    var micQuietBefore = 5.0, micQuietAfter = 10.0
    var answerTime = 4.0
    var micRouteWait = 5.0            // how long the AirPods microphone gets to connect
    var micGapLimit = 3.0             // no sound from the microphone for longer than this does not count. Changing over is allowed

    // T-03 and T-13
    var tries = 10

    // T-05
    var cameraTries = 20, cameraPass = 18
    var nodTravel = 0.17, nodReturn = 0.7
    var shakeSwing = 0.2, shakeTime = 0.9
    var sidewaysShare = 0.6           // a nod keeps yaw and roll under this share of its travel

    // T-06
    var jumpLimit = 0.1
    var quietFirst = 8.0              // silence to compare with
    var soundRounds = 6
    var soundTime = 8.0, silenceTime = 4.0
    var settleTime = 1.0              // the window opens this long after the sound starts, as a question does

    // The soft tone
    var toneHz = 220.0
    var toneLevel: Float = 0.05
}
