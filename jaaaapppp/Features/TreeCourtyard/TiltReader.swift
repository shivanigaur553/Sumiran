//
//  TiltReader.swift
//  Sumiran
//  Owner: Shivani · Tree & Courtyard
//
//  Reads the phone's tilt (Core Motion) for the 3D depth of the Home courtyard.
//

import SwiftUI
import CoreMotion

// MARK: - Tilt

/// Reads how the phone is tilted, for the 3D look of the tree scene. Smoothed, from -1 to 1 each way.
@MainActor
final class TiltReader {
    static let shared = TiltReader()
    private let manager = CMMotionManager()
    private var users = 0
    private var smooth = CGPoint.zero
    private var origin: (roll: Double, pitch: Double)?

    func start() {
        users += 1
        guard users == 1, manager.isDeviceMotionAvailable else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 30.0
        manager.startDeviceMotionUpdates()
        origin = nil
    }

    func stop() {
        users = max(0, users - 1)
        if users == 0 { manager.stopDeviceMotionUpdates() }
    }

    /// The current tilt, relative to how the phone was held when the scene appeared.
    func tilt() -> CGPoint {
        guard let a = manager.deviceMotion?.attitude else { return smooth }
        if origin == nil { origin = (a.roll, a.pitch) }
        let o = origin ?? (0, 0)
        let x = max(-1, min(1, (a.roll - o.roll) / 0.35))
        let y = max(-1, min(1, (a.pitch - o.pitch) / 0.35))
        smooth = CGPoint(x: smooth.x * 0.85 + x * 0.15, y: smooth.y * 0.85 + y * 0.15)
        return smooth
    }
}
