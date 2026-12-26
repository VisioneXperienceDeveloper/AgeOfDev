import Foundation
import AVFoundation

enum SFXKind {
    case uiClick
    case unitQueue
    case hit
    case laser
    case explosion
    case turretBuild
    case evolve
    case special
    case error
    case victory
    case defeat
}

/// Zero-asset procedural synthesizer for retro chiptune/synth SFX & era-evolving BGM.
final class AudioManager {
    static let shared = AudioManager()

    var isMuted: Bool = false {
        didSet {
            bgmPlayer.volume = isMuted ? 0 : 0.18
            sfxPlayer.volume = isMuted ? 0 : 0.35
        }
    }

    private let engine = AVAudioEngine()
    private let bgmPlayer = AVAudioPlayerNode()
    private let sfxPlayer = AVAudioPlayerNode()
    private let format: AVAudioFormat
    private var isEngineStarted = false
    private var currentBGMEra: Era?

    private init() {
        format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
        setupEngine()
    }

    private func setupEngine() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            // Ignore audio session error in simulator
        }

        engine.attach(bgmPlayer)
        engine.attach(sfxPlayer)
        engine.connect(bgmPlayer, to: engine.mainMixerNode, format: format)
        engine.connect(sfxPlayer, to: engine.mainMixerNode, format: format)
        bgmPlayer.volume = 0.18
        sfxPlayer.volume = 0.35

        do {
            try engine.start()
            isEngineStarted = true
        } catch {
            isEngineStarted = false
        }
    }

    private func ensureRunning() {
        if !engine.isRunning {
            try? engine.start()
            isEngineStarted = engine.isRunning
        }
    }

    // MARK: - Procedural BGM (Glorious Morning homage, evolving by Era)

    func startBGM(for era: Era) {
        guard isEngineStarted || engine.isRunning else { return }
        if currentBGMEra == era && bgmPlayer.isPlaying { return }
        currentBGMEra = era
        ensureRunning()

        bgmPlayer.stop()
        guard let buffer = generateBGMLoop(for: era) else { return }
        bgmPlayer.volume = isMuted ? 0 : 0.18
        bgmPlayer.scheduleBuffer(buffer, at: nil, options: .loops, completionHandler: nil)
        bgmPlayer.play()
    }

    func stopBGM() {
        bgmPlayer.stop()
        currentBGMEra = nil
    }

    private func generateBGMLoop(for era: Era) -> AVAudioPCMBuffer? {
        let sampleRate = format.sampleRate
        // Heroic minor-key arpeggio motif inspired by classic flash strategy games
        let melodyHz: [Double] = [
            293.66, 349.23, 440.00, 349.23,
            329.63, 392.00, 493.88, 392.00,
            261.63, 329.63, 392.00, 523.25,
            440.00, 392.00, 349.23, 329.63
        ]
        let bassHz: [Double] = [
            146.83, 146.83, 146.83, 146.83,
            130.81, 130.81, 130.81, 130.81,
            116.54, 116.54, 116.54, 116.54,
            110.00, 110.00, 130.81, 146.83
        ]

        let stepDuration: Double
        switch era {
        case .punchCard: stepDuration = 0.28
        case .terminalC: stepDuration = 0.25
        case .webDotCom: stepDuration = 0.22
        case .cloudMSA: stepDuration = 0.24
        case .aiSingularity: stepDuration = 0.20
        }

        let totalDuration = stepDuration * Double(melodyHz.count)
        let frameCount = AVAudioFrameCount(totalDuration * sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let data = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frameCount

        for i in 0..<Int(frameCount) {
            let t = Double(i) / sampleRate
            let stepIdx = min(melodyHz.count - 1, Int(t / stepDuration))
            let localT = t - Double(stepIdx) * stepDuration
            let env = exp(-localT * 4.5)
            let fMel = melodyHz[stepIdx]
            let fBass = bassHz[stepIdx]

            let melSample: Double
            switch era {
            case .punchCard:
                // Warm square/pulse chiptune
                melSample = (sin(2 * .pi * fMel * t) >= 0 ? 0.5 : -0.5) * env
            case .terminalC:
                // Sharp 8-bit duty wave + octave shimmer
                let s1 = sin(2 * .pi * fMel * t) >= 0.2 ? 0.55 : -0.55
                let s2 = sin(2 * .pi * fMel * 2 * t) * 0.2
                melSample = (s1 + s2) * env
            case .webDotCom:
                // Sawtooth synthwave
                let phase = (fMel * t).truncatingRemainder(dividingBy: 1.0)
                melSample = (2.0 * phase - 1.0) * 0.5 * env
            case .cloudMSA:
                // Smooth lo-fi electric piano sine + triangle
                let s1 = sin(2 * .pi * fMel * t) * 0.65
                let s2 = sin(2 * .pi * fMel * 2.0 * t) * 0.22 * exp(-localT * 8.0)
                melSample = (s1 + s2) * env
            case .aiSingularity:
                // Cyberpunk detuned dual-saw
                let p1 = (fMel * t).truncatingRemainder(dividingBy: 1.0)
                let p2 = ((fMel * 1.006) * t).truncatingRemainder(dividingBy: 1.0)
                melSample = ((2.0 * p1 - 1.0) + (2.0 * p2 - 1.0)) * 0.32 * env
            }

            let bassEnv = exp(-localT * 2.8)
            let bassSample = sin(2 * .pi * fBass * t) * 0.45 * bassEnv
            data[i] = Float((melSample * 0.55 + bassSample * 0.45) * 0.65)
        }
        return buffer
    }

    // MARK: - Procedural SFX

    func playSFX(_ kind: SFXKind) {
        guard !isMuted else { return }
        ensureRunning()
        guard isEngineStarted else { return }
        guard let buffer = generateSFX(kind) else { return }
        sfxPlayer.volume = 0.35
        sfxPlayer.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        if !sfxPlayer.isPlaying {
            sfxPlayer.play()
        }
    }

    private func generateSFX(_ kind: SFXKind) -> AVAudioPCMBuffer? {
        let sr = format.sampleRate
        let duration: Double
        switch kind {
        case .uiClick: duration = 0.06
        case .unitQueue: duration = 0.11
        case .hit: duration = 0.08
        case .laser: duration = 0.14
        case .explosion: duration = 0.32
        case .turretBuild: duration = 0.22
        case .evolve: duration = 0.55
        case .special: duration = 0.65
        case .error: duration = 0.20
        case .victory: duration = 0.70
        case .defeat: duration = 0.60
        }

        let frames = AVAudioFrameCount(duration * sr)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
              let data = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frames

        for i in 0..<Int(frames) {
            let t = Double(i) / sr
            let p = t / duration
            var sample: Double = 0

            switch kind {
            case .uiClick:
                sample = sin(2 * .pi * 780 * t) * (1 - p) * 0.4
            case .unitQueue:
                let f = 440 + 260 * p
                sample = (sin(2 * .pi * f * t) >= 0 ? 0.35 : -0.35) * (1 - p)
            case .hit:
                let noise = Double.random(in: -1...1)
                sample = (noise * 0.5 + sin(2 * .pi * (160 - 90 * p) * t) * 0.5) * exp(-t * 28)
            case .laser:
                let f = 980 - 650 * p
                sample = sin(2 * .pi * f * t) * (1 - p) * 0.45
            case .explosion:
                let noise = Double.random(in: -1...1)
                sample = (noise * 0.7 + sin(2 * .pi * (95 - 55 * p) * t) * 0.5) * exp(-t * 9)
            case .turretBuild:
                let f = p < 0.5 ? 360.0 : 540.0
                sample = sin(2 * .pi * f * t) * (1 - p * 0.7) * 0.5
            case .evolve:
                let notes = [523.25, 659.25, 783.99, 1046.5]
                let idx = min(notes.count - 1, Int(p * Double(notes.count)))
                sample = sin(2 * .pi * notes[idx] * t) * (1 - p * 0.5) * 0.6
            case .special:
                let noise = Double.random(in: -1...1) * 0.45
                let sweep = sin(2 * .pi * (180 + 520 * (1 - p)) * t) * 0.55
                sample = (noise + sweep) * (1 - p * 0.65)
            case .error:
                let f = p < 0.5 ? 210.0 : 155.0
                sample = (sin(2 * .pi * f * t) >= 0 ? 0.4 : -0.4) * (1 - p)
            case .victory:
                let notes = [440.0, 554.37, 659.25, 880.0]
                let idx = min(notes.count - 1, Int(p * Double(notes.count)))
                sample = sin(2 * .pi * notes[idx] * t) * (1 - p * 0.35) * 0.6
            case .defeat:
                let notes = [329.63, 293.66, 246.94, 196.0]
                let idx = min(notes.count - 1, Int(p * Double(notes.count)))
                sample = (sin(2 * .pi * notes[idx] * t) >= 0 ? 0.45 : -0.45) * (1 - p * 0.4)
            }

            data[i] = Float(max(-1.0, min(1.0, sample)))
        }
        return buffer
    }
}
