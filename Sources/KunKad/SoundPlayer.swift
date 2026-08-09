import AVFoundation

enum SwitchProfile: String, CaseIterable, Identifiable {
    case cherryBlue = "Cherry MX Blue"
    case cherryBrown = "Cherry MX Brown"
    case topre = "Topre Thock"
    
    var id: String { rawValue }
    
    var pitchMultiplier: Double {
        switch self {
        case .cherryBlue: return 1.3
        case .cherryBrown: return 0.9
        case .topre: return 0.6
        }
    }
}

class SoundPlayer {
    static let shared = SoundPlayer()
    
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var isEngineStarted = false
    var currentProfile: SwitchProfile = .cherryBlue
    
    private var clickBuffer: AVAudioPCMBuffer?
    private var spaceBuffer: AVAudioPCMBuffer?
    private var returnBuffer: AVAudioPCMBuffer?
    private var backspaceBuffer: AVAudioPCMBuffer?
    
    init() {
        setupEngine()
        createBuffers()
    }
    
    private func setupEngine() {
        engine.attach(player)
        let mainMixer = engine.mainMixerNode
        let format = mainMixer.outputFormat(forBus: 0)
        engine.connect(player, to: mainMixer, format: format)
        
        do {
            try engine.start()
            isEngineStarted = true
        } catch {
            print("Failed to start AVAudioEngine: \(error)")
        }
    }
    
    private func createBuffers() {
        let sampleRate: Double = 44100.0
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        
        clickBuffer = generateClick(format: format, frequency: 900 * currentProfile.pitchMultiplier, duration: 0.04, isSpace: false)
        spaceBuffer = generateClick(format: format, frequency: 400 * currentProfile.pitchMultiplier, duration: 0.06, isSpace: true)
        returnBuffer = generateBell(format: format, frequency: 1100 * currentProfile.pitchMultiplier, duration: 0.25)
        backspaceBuffer = generateClick(format: format, frequency: 650 * currentProfile.pitchMultiplier, duration: 0.05, isSpace: false)
    }
    
    func setProfile(_ profile: SwitchProfile) {
        currentProfile = profile
        createBuffers()
    }
    
    private func generateClick(format: AVAudioFormat, frequency: Double, duration: Double, isSpace: Bool) -> AVAudioPCMBuffer? {
        let frameCount = AVAudioFrameCount(duration * format.sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return nil }
        buffer.frameLength = frameCount
        
        guard let channelData = buffer.floatChannelData?[0] else { return nil }
        
        for frame in 0..<Int(frameCount) {
            let time = Double(frame) / format.sampleRate
            let decay = exp(-time * (isSpace ? 70.0 : 180.0))
            let currentFreq = frequency * exp(-time * 120.0)
            let sine = sin(2.0 * Double.pi * currentFreq * time)
            let noise = Double.random(in: -0.1...0.1)
            
            let sample = Float((sine * 0.7 + noise * 0.3) * decay * 0.15)
            channelData[frame] = sample
        }
        return buffer
    }
    
    private func generateBell(format: AVAudioFormat, frequency: Double, duration: Double) -> AVAudioPCMBuffer? {
        let frameCount = AVAudioFrameCount(duration * format.sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return nil }
        buffer.frameLength = frameCount
        
        guard let channelData = buffer.floatChannelData?[0] else { return nil }
        
        for frame in 0..<Int(frameCount) {
            let time = Double(frame) / format.sampleRate
            let decay = exp(-time * 15.0)
            let sine = sin(2.0 * Double.pi * frequency * time)
            let harmonic = sin(2.0 * Double.pi * (frequency * 2.0) * time) * 0.3
            
            let sample = Float((sine + harmonic) * decay * 0.12)
            channelData[frame] = sample
        }
        return buffer
    }
    
    func playClick() { play(buffer: clickBuffer) }
    func playSpace() { play(buffer: spaceBuffer) }
    func playReturn() { play(buffer: returnBuffer) }
    func playBackspace() { play(buffer: backspaceBuffer) }
    
    private func play(buffer: AVAudioPCMBuffer?) {
        guard let buffer = buffer else { return }
        if !isEngineStarted {
            try? engine.start()
            isEngineStarted = true
        }
        player.stop()
        player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        player.play()
    }
}
