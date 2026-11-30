//
//  TestingTools.swift
//  JogLockTracker
//
//  The extras used to test distance on real runs: Strava's distance and
//  notes on a run, the run's testing details, exporting its files, and the
//  Strava how-to in Settings. Builds run from Xcode (Debug) have them;
//  TestFlight and App Store builds (Release) don't, so the public app has
//  no testing screens (App Review Guideline 2.2).
//

enum TestingTools {
    #if DEBUG
    static let isOn = true
    #else
    static let isOn = false
    #endif
}
