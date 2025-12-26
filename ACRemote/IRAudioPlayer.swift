//
//  IRAudioPlayer.swift
//  ACRemote
//
//  Simple IR test pulse transmitter using AVAudioEngine
//

import Foundation
import AVFoundation

class IRAudioPlayer: ObservableObject {
    
    @Published var status: String = "Ready"
    @Published var audioRoute: String = "Unknown"
    
    // User-adjustable settings
    @Published var carrierFrequency: Int = 38000  // 38kHz default (most common)
    @Published var useSquareWave: Bool = true     // Square wave often works better
    
    private var audioEngine: AVAudioEngine!
    private var playerNode: AVAudioPlayerNode!
    
    // 96kHz sample rate (Nyquist: can represent up to 48kHz)
    private let sampleRate: Double = 96000.0
    
    init() {
        setupAudio()
    }
    
    private func setupAudio() {
        let session = AVAudioSession.sharedInstance()
        
        do {
            // CRITICAL: Set audio session BEFORE creating audio engine
            // Use .playAndRecord mode to access headphone output (some IR adapters need this)
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            
            // Prefer 96kHz if available, fallback to 48kHz
            try? session.setPreferredSampleRate(sampleRate)
            
            // Activate session
            try session.setActive(true)
            
            // Log what we got
            print("📱 Sample rate: \(session.sampleRate)Hz (requested \(Int(sampleRate))Hz)")
            print("📱 Output route: \(session.currentRoute.outputs.map { $0.portName }.joined(separator: ", "))")
            
        } catch {
            print("❌ Audio session error: \(error)")
            status = "Session error: \(error.localizedDescription)"
        }
        
        // Now create and configure audio engine
        audioEngine = AVAudioEngine()
        playerNode = AVAudioPlayerNode()
        
        audioEngine.attach(playerNode)
        
        // Use the hardware's actual sample rate (more reliable)
        let actualSampleRate = session.sampleRate
        
        // STEREO format
        let format = AVAudioFormat(standardFormatWithSampleRate: actualSampleRate, channels: 2)!
        audioEngine.connect(playerNode, to: audioEngine.mainMixerNode, format: format)
        
        // Max volume
        audioEngine.mainMixerNode.outputVolume = 1.0
        playerNode.volume = 1.0
        
        do {
            try audioEngine.start()
            status = "Ready ✅"
            print("✅ Audio engine started")
            updateAudioRoute()
            
        } catch {
            status = "Engine error: \(error.localizedDescription)"
            print("❌ Engine error: \(error)")
        }
        
        // Listen for route changes
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleRouteChange),
            name: AVAudioSession.routeChangeNotification,
            object: nil
        )
    }
    
    @objc private func handleRouteChange(_ notification: Notification) {
        updateAudioRoute()
    }
    
    private func updateAudioRoute() {
        let session = AVAudioSession.sharedInstance()
        let outputs = session.currentRoute.outputs
        
        if outputs.isEmpty {
            audioRoute = "No output"
        } else {
            let names = outputs.map { "\($0.portName) (\($0.portType.rawValue))" }
            audioRoute = names.joined(separator: ", ")
        }
        
        print("📱 Audio route: \(audioRoute)")
    }
    
    // MARK: - Test Functions
    
    /// Send audible 1kHz beep to verify audio is working
    func sendAudibleTest() {
        print("🔊 Sending audible 1kHz beep...")
        
        let session = AVAudioSession.sharedInstance()
        let actualSampleRate = session.sampleRate
        
        let duration = 0.3  // 300ms beep
        let frameCount = AVAudioFrameCount(duration * actualSampleRate)
        let format = AVAudioFormat(standardFormatWithSampleRate: actualSampleRate, channels: 2)!
        
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else {
            status = "Failed to create buffer"
            return
        }
        
        buffer.frameLength = frameCount
        let leftChannel = buffer.floatChannelData![0]
        let rightChannel = buffer.floatChannelData![1]
        
        // Generate 1kHz sine wave (audible)
        for i in 0..<Int(frameCount) {
            let sample = sin(2.0 * Float.pi * 1000.0 * Float(i) / Float(actualSampleRate))
            leftChannel[i] = sample
            rightChannel[i] = sample
        }
        
        playerNode.stop()
        playerNode.scheduleBuffer(buffer) { [weak self] in
            DispatchQueue.main.async {
                self?.status = "Beep sent ✅"
            }
        }
        playerNode.play()
        status = "Playing beep..."
    }
    
    /// Send IR test pulse
    func sendTestPulse() {
        // Longer test pattern - repeat header burst 10 times
        var testTimings: [Int] = []
        for _ in 0..<10 {
            testTimings.append(9000)   // 9ms ON (common header mark)
            testTimings.append(4500)   // 4.5ms OFF (common header space)
        }
        
        print("📡 Sending IR test pulse (\(carrierFrequency)Hz, \(useSquareWave ? "square" : "sine") wave)...")
        transmit(testTimings) { [weak self] success in
            self?.status = success ? "IR pulse sent! ✅" : "Failed ❌"
        }
    }
    
    /// Send continuous carrier for testing
    func sendContinuousCarrier() {
        // 500ms continuous carrier
        let testTimings: [Int] = [500000]  // 500ms ON
        
        print("📡 Sending 500ms continuous \(carrierFrequency)Hz carrier...")
        transmit(testTimings) { [weak self] success in
            self?.status = success ? "Carrier sent! ✅" : "Failed ❌"
        }
    }
    
    /// Send captured IR pattern using LG protocol
    /// 28 bits from real remote capture
    /// Protocol=LG, Address=0x88, Command=0xA5, Raw-Data=0x8800A5F, MSB first
    func sendCapturedPattern() {
        // 28-bit LG protocol timing data from real remote
        // Format: alternating mark (ON) and space (OFF) in microseconds
        let timings: [Int] = [
            // Header
            8300, 4150,
            
            // 28 data bits (mark + space pairs, MSB first)
            // Short space (~500-550μs) = 0, Long space (~1600-1650μs) = 1
            550, 1650,  550, 500,   600, 550,   500, 550,
            550, 1600,  600, 500,   550, 550,   550, 500,
            600, 500,   550, 550,   550, 500,   600, 500,
            550, 550,   550, 550,   550, 500,   600, 500,
            550, 1600,  600, 500,   550, 1650,  550, 500,
            600, 500,   550, 1600,  600, 500,   550, 1600,
            600, 1600,  550, 1600,  600, 1600,  550, 1600,
            550  // Final trailing mark
        ]
        
        print("📡 Sending LG Protocol: 28 bits")
        print("   Address: 0x88, Command: 0xA5")
        print("   Raw-Data: 0x8800A5F")
        print("   Duration: ~54ms")
        transmit(timings) { [weak self] success in
            self?.status = success ? "LG signal sent! ✅" : "Failed ❌"
        }
    }
    
    func transmit(_ timings: [Int], completion: @escaping (Bool) -> Void) {
        guard let buffer = generateSignal(timings) else {
            status = "Failed to generate signal"
            completion(false)
            return
        }
        
        playerNode.stop()
        playerNode.scheduleBuffer(buffer) {
            DispatchQueue.main.async {
                print("✅ Transmission completed")
                completion(true)
            }
        }
        
        playerNode.play()
        status = "Transmitting..."
    }
    
    /// Generate audio signal from timing array
    ///
    /// This function converts IR timing patterns into audio waveforms that can be played through
    /// the iPhone's audio output. An external IR adapter (plugged into Lightning/USB-C port)
    /// converts this audio signal back into infrared light pulses.
    ///
    /// - Parameter timings: Array of ON/OFF durations in microseconds (μs)
    ///                      Example: [8300, 4150, 550, 1650] means:
    ///                      - 8.3ms LED ON (mark)
    ///                      - 4.15ms LED OFF (space)
    ///                      - 0.55ms LED ON
    ///                      - 1.65ms LED OFF
    ///
    /// - Returns: Audio buffer containing the generated waveform, or nil if generation fails
    private func generateSignal(_ timings: [Int]) -> AVAudioPCMBuffer? {
        
        // STEP 1: Get the hardware's sample rate
        // =======================================
        // Sample rate = how many audio "snapshots" (samples) per second the hardware can produce.
        // Typical values: 44,100 Hz (CD quality), 48,000 Hz, or 96,000 Hz
        // We need at least 2× the carrier frequency (Nyquist theorem), so for 38kHz carrier,
        // we need minimum 76kHz sample rate. Most iPhones support 96kHz.
        let session = AVAudioSession.sharedInstance()
        let actualSampleRate = session.sampleRate
        
        // STEP 2: Calculate total duration and required sample count
        // ===========================================================
        // Sum all timing values to get total signal duration
        let totalMicroseconds = timings.reduce(0, +)  // e.g., 54,250 μs
        
        // Convert microseconds to seconds (1 second = 1,000,000 microseconds)
        let duration = Double(totalMicroseconds) / 1_000_000.0  // e.g., 0.05425 seconds
        
        // Calculate how many samples we need
        // Example: 0.05425s × 96,000 samples/sec = 5,208 samples
        let frameCount = AVAudioFrameCount(duration * actualSampleRate)
        
        guard frameCount > 0 else { return nil }
        
        // STEP 3: Create audio buffer (the container for our samples)
        // ============================================================
        // Use STEREO (2 channels) format for compatibility with different IR adapters
        // Some adapters only listen to left channel, some to right, so we send to both
        let format = AVAudioFormat(standardFormatWithSampleRate: actualSampleRate, channels: 2)!
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else {
            return nil
        }
        
        buffer.frameLength = frameCount
        
        // Get direct access to the left and right channel sample arrays
        // These are arrays of Float values from -1.0 to +1.0
        // Each value represents speaker position: +1.0 = fully extended, -1.0 = fully retracted
        let leftChannel = buffer.floatChannelData![0]
        let rightChannel = buffer.floatChannelData![1]
        
        // STEP 4: Setup for waveform generation
        // ======================================
        let carrierHz = Float(carrierFrequency)  // e.g., 38,000 Hz (38kHz)
        var sampleIndex = 0  // Current position in the output buffer
        var isOn = true      // Alternates between ON (mark) and OFF (space)
        
        // STEP 5: Process each timing value
        // ==================================
        // The timings array alternates: [ON, OFF, ON, OFF, ...]
        // For ON periods: generate carrier wave (38kHz tone)
        // For OFF periods: generate silence (zeros)
        for timing in timings {
            // Calculate how many samples this timing duration requires
            // Example: timing = 8300μs, sampleRate = 96000Hz
            //          (8300 / 1,000,000) × 96,000 = 796.8 ≈ 797 samples
            let samplesForTiming = Int(Double(timing) / 1_000_000.0 * actualSampleRate)
            
            // Generate each individual sample for this timing period
            for _ in 0..<samplesForTiming {
                if sampleIndex >= frameCount { break }
                
                // Default to silence (0.0 = speaker at rest position)
                var sample: Float = 0
                
                // If this is an ON period (mark), generate the carrier wave
                if isOn {
                    // Calculate current time in seconds
                    // This is used to compute the waveform position
                    let time = Float(sampleIndex) / Float(actualSampleRate)
                    
                    if useSquareWave {
                        // SQUARE WAVE: Sharp ON/OFF transitions
                        // =====================================
                        // Better for IR because it creates cleaner pulses
                        // Output is either +1.0 (fully ON) or -1.0 (fully OFF)
                        
                        // Calculate phase (0.0 to 1.0) within current wave cycle
                        // Example: at 38kHz, one cycle = 1/38000 = 26.3μs
                        //          phase tells us where we are in that 26.3μs cycle
                        let phase = (carrierHz * time).truncatingRemainder(dividingBy: 1.0)
                        
                        // First half of cycle = +1.0 (ON), second half = -1.0 (OFF)
                        // This creates a square wave pattern: |‾‾|__|‾‾|__|‾‾|__|
                        sample = phase < 0.5 ? 1.0 : -1.0
                        
                    } else {
                        // SINE WAVE: Smooth oscillation
                        // ==============================
                        // More natural sounding but less sharp for IR
                        // Output varies smoothly from -1.0 to +1.0
                        
                        // Standard sine wave formula: sin(2π × frequency × time)
                        // Creates smooth wave pattern: ∿∿∿∿∿∿∿∿
                        sample = sin(2.0 * Float.pi * carrierHz * time)
                    }
                }
                // If isOn is false, sample stays at 0 (silence)
                
                // STEP 6: Write sample to BOTH channels
                // ======================================
                // This ensures compatibility regardless of which channel the IR adapter uses
                leftChannel[sampleIndex] = sample
                rightChannel[sampleIndex] = sample
                
                sampleIndex += 1
            }
            
            // Toggle between ON and OFF for next timing value
            // After processing an ON period, next will be OFF, and vice versa
            isOn.toggle()
        }
        
        // Debug output showing what we generated
        print("🎵 Generated \(frameCount) samples (\(String(format: "%.3f", duration))s) @ \(Int(actualSampleRate))Hz, \(carrierFrequency)Hz \(useSquareWave ? "square" : "sine")")
        
        return buffer
    }
}
