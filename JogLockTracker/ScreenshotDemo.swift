//
//  ScreenshotDemo.swift
//  JogLockTracker
//
//  The App Store screenshots, made on a simulator by
//  .github/workflows/screenshots.yml. Launched with `-demoLook <look>`, a
//  Debug build shows made-up runs round the Serpentine in Hyde Park and a
//  lock with typed websites, and never touches Screen Time, iCloud or the
//  saved lock. Release builds (TestFlight and the App Store) don't have it.
//
//  Looks: onboarding (a fresh install), locked (1.6 of 2.5 km run today),
//  unlocked (today's target met), runs (that tab, target met), lock (that
//  tab, 1.6 km run) and paywall (Jog for It Plus at its prices, for App Store
//  Connect's review screenshot, from a stand-in store). The workflow sets the
//  time zone so it's morning.
//

import Foundation
import JogLockCore

enum ScreenshotDemo {
    #if DEBUG
    static let look = UserDefaults.standard.string(forKey: "demoLook")
    #else
    static let look: String? = nil
    #endif

    static var isOn: Bool { look != nil }

    /// The tab to open on.
    static var tab: AppTab? {
        switch look {
        case "runs": .runs
        case "lock": .lock
        case "locked", "unlocked": .today
        default: nil
        }
    }

    #if DEBUG
    static let targetMeters = 2_500.0

    /// Today's distance for the look: part way, or past the target.
    private static var todayMeters: Double {
        look == "unlocked" || look == "runs" ? 3_140 : 1_620
    }

    /// The lock: on, websites typed in (iOS can't show picked apps on a
    /// simulator), and today's run credited.
    static func lockState(now: Date = Date()) -> LockState? {
        guard isOn, look != "onboarding" else { return nil }
        var rules = LockRules()
        rules.dailyMeters = targetMeters
        var state = LockState(now: now, rules: rules)
        state.enabled = true
        // A made-up site: App Store screenshots mustn't show other apps'
        // names. One thing locked, as on the free plan.
        state.websites = ["feed.example"]
        _ = state.ledger.credit(run: "demo-today", countedMeters: todayMeters, rules: rules, at: now)
        return state
    }

    /// Replaces the saved runs with three weeks of made-up ones.
    static func seedRuns(now: Date = Date()) {
        guard isOn, look != "onboarding" else { return }
        let store = RunStore.onDevice
        try? FileManager.default.removeItem(at: store.root)
        let calendar = Calendar.current
        // Days ago, km, minutes past 07:00.
        let plan: [(Int, Double, Int)] = [
            (20, 2.6, 15), (18, 3.1, 40), (16, 2.5, 10), (15, 4.2, 600), (13, 2.8, 20),
            (11, 3.4, 30), (9, 2.6, 5), (8, 5.1, 540), (6, 3.0, 25), (4, 2.7, 15),
            (3, 3.6, 35), (1, 4.0, 20),
        ]
        for (daysAgo, km, minutes) in plan {
            let day = calendar.date(byAdding: .day, value: -daysAgo, to: calendar.startOfDay(for: now)) ?? now
            let start = day.addingTimeInterval(TimeInterval(7 * 3_600 + minutes * 60))
            save(store, start: start, meters: km * 1_000, pace: 330 + Double(daysAgo % 5) * 9)
        }
        let start = now.addingTimeInterval(-todayMeters / 1_000 * 330 - 1_200)
        save(store, start: start, meters: todayMeters, pace: 318, id: "demo-today")
    }

    /// The Serpentine loop, west end first, clockwise.
    private static let loop: [Coordinate] = [
        Coordinate(lat: 51.50545, lon: -0.17330), Coordinate(lat: 51.50640, lon: -0.17180),
        Coordinate(lat: 51.50700, lon: -0.16950), Coordinate(lat: 51.50690, lon: -0.16620),
        Coordinate(lat: 51.50620, lon: -0.16280), Coordinate(lat: 51.50520, lon: -0.16060),
        Coordinate(lat: 51.50420, lon: -0.16030), Coordinate(lat: 51.50350, lon: -0.16240),
        Coordinate(lat: 51.50330, lon: -0.16600), Coordinate(lat: 51.50380, lon: -0.16950),
        Coordinate(lat: 51.50440, lon: -0.17230), Coordinate(lat: 51.50545, lon: -0.17330),
    ]

    private static func metres(_ a: Coordinate, _ b: Coordinate) -> Double {
        let dLat = (b.lat - a.lat) * 111_320
        let dLon = (b.lon - a.lon) * 111_320 * cos(a.lat * .pi / 180)
        return (dLat * dLat + dLon * dLon).squareRoot()
    }

    private static func save(_ store: RunStore, start: Date, meters: Double, pace: Double, id: String? = nil) {
        let id = id ?? RunStore.newRunID(date: start)
        let speed = 1_000 / pace
        var lines: [LogLine] = []
        var t = start.timeIntervalSince1970
        var header = LogLine(type: "header", t: t)
        header.targetKm = targetMeters / 1_000
        header.settings = EngineSettings()
        lines.append(header)
        var run = 0.0
        var leg = 0
        var along = 0.0
        while run < meters {
            let a = loop[leg % (loop.count - 1)], b = loop[leg % (loop.count - 1) + 1]
            let length = metres(a, b)
            let f = min(1, along / length)
            let wobble = sin(t / 7) * 0.000012
            var fix = LogLine(type: "fix", t: t)
            fix.lat = a.lat + (b.lat - a.lat) * f + wobble
            fix.lon = a.lon + (b.lon - a.lon) * f - wobble
            fix.hAcc = 4
            fix.speed = speed
            fix.decision = run == 0 ? FixDecision.warmupComplete.rawValue : FixDecision.accepted.rawValue
            fix.clean = run
            fix.raw = run * 1.02
            fix.speedDist = run
            lines.append(fix)
            let step = speed * 3
            t += 3
            run += step
            along += step
            if along >= length {
                along -= length
                leg += 1
            }
        }
        let encoder = RunCoding.lineEncoder()
        let text = lines.compactMap { try? encoder.encode($0) }.compactMap { String(data: $0, encoding: .utf8) }
            .joined(separator: "\n") + "\n"
        let seconds = meters / speed
        let summary = RunSummary(
            id: id, startedAt: start, endedAt: start.addingTimeInterval(seconds + 40), targetKm: targetMeters / 1_000,
            cleanMeters: meters, speedMeters: meters, rawMeters: meters * 1.02, movingSeconds: seconds,
            fixCount: lines.count - 1, acceptedCount: lines.count - 1, rejected: [:],
            device: "iPhone", os: "26", appVersion: "1.0", settings: EngineSettings(),
            countedMeters: meters, noStepsMeters: 0, vehicleMeters: 0,
            countedTargetAt: meters >= targetMeters ? start.addingTimeInterval(targetMeters / speed) : nil,
            steps: Int(meters / 1.12), pedometerMeters: meters * 0.98)
        try? store.save(summary)
        try? text.write(to: store.rawLogURL(for: id), atomically: true, encoding: .utf8)
    }
    #endif
}
