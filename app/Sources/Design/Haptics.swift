import CoreHaptics
import UIKit

/// さわったときの手ごたえ。「ブルっ」は、短いコツンのあとに低いうなりを一瞬だけ重ねる。
/// Core Haptics が使えない機種では、強めのインパクトで代わりにする
enum Haptics {
    private static var engine: CHHapticEngine?
    private static let fallback = UIImpactFeedbackGenerator(style: .heavy)

    private static func ready() -> CHHapticEngine? {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return nil }
        if let engine { return engine }
        guard let e = try? CHHapticEngine() else { return nil }
        e.isAutoShutdownEnabled = true
        e.playsHapticsOnly = true
        e.resetHandler = { try? e.start() }
        try? e.start()
        engine = e
        return e
    }

    /// 1匹をさわったとき
    static func brr() {
        guard let e = ready() else { fallback.impactOccurred(intensity: 1); return }
        let tap = CHHapticEvent(eventType: .hapticTransient, parameters: [
            .init(parameterID: .hapticIntensity, value: 0.9), .init(parameterID: .hapticSharpness, value: 0.5),
        ], relativeTime: 0)
        let rumble = CHHapticEvent(eventType: .hapticContinuous, parameters: [
            .init(parameterID: .hapticIntensity, value: 0.75), .init(parameterID: .hapticSharpness, value: 0.15),
        ], relativeTime: 0.02, duration: 0.16)
        let fade = CHHapticParameterCurve(parameterID: .hapticIntensityControl, controlPoints: [
            .init(relativeTime: 0, value: 1), .init(relativeTime: 0.1, value: 0.8), .init(relativeTime: 0.18, value: 0),
        ], relativeTime: 0.02)
        do {
            let pattern = try CHHapticPattern(events: [tap, rumble], parameterCurves: [fade])
            try e.start()
            try e.makePlayer(with: pattern).start(atTime: CHHapticTimeImmediate)
        } catch {
            fallback.impactOccurred(intensity: 1)
        }
    }
}
