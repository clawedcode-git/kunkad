#!/usr/bin/swift
// Haptic perceptibility check — step 0 of the haptics workstream (design doc).
//
// Fires NSHapticFeedbackManager every 150ms for 60 seconds. Run it, then TYPE
// on your keyboard the whole time and answer honestly: do you feel anything
// worth keeping? Fingers are on the keys, not the trackpad — palm-rest bleed
// is the only channel, and desktop setups get nothing.
//
//   swift scripts/haptic-check.swift
//
// If you feel nothing worth keeping: delete the haptics workstream from the
// plan (the bridge, the IPC sync work, and both test groups). Sound was
// always the primary channel.

import AppKit

let performer = NSHapticFeedbackManager.defaultPerformer
let patterns: [(String, NSHapticFeedbackManager.FeedbackPattern)] = [
    ("generic", .generic),
    ("alignment", .alignment),
    ("levelChange", .levelChange),
]

print("Haptic perceptibility check — 20s per pattern, 60s total.")
print("TYPE ON YOUR KEYBOARD the whole time. Judge what you feel, not what you hear.\n")

for (name, pattern) in patterns {
    print("pattern: \(name) (20s)…")
    let end = Date().addingTimeInterval(20)
    while Date() < end {
        performer.perform(pattern, performanceTime: .now)
        Thread.sleep(forTimeInterval: 0.15)
    }
}

print("\nDone. Felt anything worth keeping while typing?")
print("  yes → build the Rust bridge (design doc, haptics workstream)")
print("  no  → delete the haptics workstream; sound carries the fantasy alone")
