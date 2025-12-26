//
//  ACController.swift
//  ACRemote
//
//  Controller that manages AC state and sends IR commands
//

import Foundation

class ACController: ObservableObject {
    
    // MARK: - Properties
    
    @Published var currentBrand: ACBrand
    @Published var state: ACState
    
    private let audioPlayer: IRAudioPlayer
    
    // MARK: - Initialization
    
    init(brand: ACBrand, audioPlayer: IRAudioPlayer) {
        self.currentBrand = brand
        self.audioPlayer = audioPlayer
        
        // Initialize state with brand defaults
        self.state = ACState(
            power: false,
            mode: brand.supportedModes.first ?? .cool,
            temperature: brand.temperatureRange.lowerBound + 6,  // Default to ~24°C
            fanSpeed: brand.supportedFanSpeeds.first ?? .auto
        )
    }
    
    // MARK: - Brand Management
    func switchBrand(_ newBrand: ACBrand) {
        currentBrand = newBrand
        
        // Reset state to match new brand's capabilities
        state.mode = newBrand.supportedModes.contains(state.mode) ? state.mode : (newBrand.supportedModes.first ?? .cool)
        state.fanSpeed = newBrand.supportedFanSpeeds.contains(state.fanSpeed) ? state.fanSpeed : (newBrand.supportedFanSpeeds.first ?? .auto)
        
        // Clamp temperature to new brand's range
        state.temperature = max(newBrand.temperatureRange.lowerBound, min(newBrand.temperatureRange.upperBound, state.temperature))
        
        // Reset features not supported by new brand
        if !newBrand.hasSwing { state.swing = false }
        if !newBrand.hasTurbo { state.turbo = false }
        if !newBrand.hasQuiet { state.quiet = false }
        
        // Update audio player frequency on main thread
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.audioPlayer.carrierFrequency = newBrand.timing.carrierFrequency
        }
        
        print("📱 Switched to \(newBrand.name)")
    }
    
    // MARK: - State Management
    
    func setPower(_ power: Bool) {
        state.power = power
        sendCommand()
    }
    
    func togglePower() {
        state.power.toggle()
        sendCommand()
    }
    
    func setMode(_ mode: ACMode) {
        guard currentBrand.supportedModes.contains(mode) else {
            print("⚠️ Mode \(mode.rawValue) not supported by \(currentBrand.name)")
            return
        }
        state.mode = mode
        if state.power {
            sendCommand()
        }
    }
    
    func setTemperature(_ temp: Int) {
        let clampedTemp = max(currentBrand.temperatureRange.lowerBound, min(currentBrand.temperatureRange.upperBound, temp))
        state.temperature = clampedTemp
        if state.power {
            sendCommand()
        }
    }
    
    func temperatureUp() {
        if state.temperature < currentBrand.temperatureRange.upperBound {
            state.temperature += 1
            if state.power {
                sendCommand()
            }
        }
    }
    
    func temperatureDown() {
        if state.temperature > currentBrand.temperatureRange.lowerBound {
            state.temperature -= 1
            if state.power {
                sendCommand()
            }
        }
    }
    
    func setFanSpeed(_ speed: FanSpeed) {
        guard currentBrand.supportedFanSpeeds.contains(speed) else {
            print("⚠️ Fan speed \(speed.rawValue) not supported by \(currentBrand.name)")
            return
        }
        state.fanSpeed = speed
        if state.power {
            sendCommand()
        }
    }
    
    func setSwing(_ enabled: Bool) {
        guard currentBrand.hasSwing else {
            print("⚠️ Swing not supported by \(currentBrand.name)")
            return
        }
        state.swing = enabled
        if state.power {
            sendCommand()
        }
    }
    
    // MARK: - Quick Presets
    
    func applyCoolPreset() {
        state.power = true
        state.mode = .cool
        state.temperature = 24
        state.fanSpeed = .auto
        sendCommand()
    }
    
    func applyHeatPreset() {
        state.power = true
        state.mode = .heat
        state.temperature = 26
        state.fanSpeed = .auto
        sendCommand()
    }
    
    func applyDryPreset() {
        state.power = true
        state.mode = .dry
        state.temperature = 24
        state.fanSpeed = .low
        sendCommand()
    }
    
    func applySleepPreset() {
        state.power = true
        state.mode = .cool
        state.temperature = 26
        state.fanSpeed = .low
        state.quiet = true
        sendCommand()
    }
    
    // MARK: - Command Transmission
    
    private func sendCommand() {
        // Encode the current state using the brand's encoder
        let rawData = currentBrand.encoder.encode(state: state)
        
        // Generate IR timing array
        let timings = IRTimingGenerator.generateWithRepeats(
            rawData: rawData,
            timing: currentBrand.timing,
            isMSBFirst: true
        )
        
        // Log command details
        print("📡 [\(currentBrand.name)] Sending command:")
        print("   Power: \(state.power ? "ON" : "OFF")")
        print("   Mode: \(state.mode.rawValue)")
        print("   Temp: \(state.temperature)°C")
        print("   Fan: \(state.fanSpeed.rawValue)")
        print("   Raw: 0x\(String(format: "%X", rawData))")
        print("   Timings: \(timings.count) pulses, ~\(timings.reduce(0, +) / 1000)ms")
        
        // Send via audio player
        audioPlayer.transmit(timings) { [weak self] (success: Bool) in
            DispatchQueue.main.async {
                if success {
                    self?.audioPlayer.status = "✅ Command sent!"
                    print("✅ [\(self?.currentBrand.name ?? "")] Command transmitted successfully")
                } else {
                    self?.audioPlayer.status = "❌ Failed to send"
                    print("❌ [\(self?.currentBrand.name ?? "")] Transmission failed")
                }
            }
        }
    }
    
    // MARK: - Raw Command Sending
    
    /// Send a raw timing array directly (useful for testing Arduino captures)
    func sendRawTimings(_ timings: [Int], carrierFrequency: Int? = nil) {
        if let freq = carrierFrequency {
            audioPlayer.carrierFrequency = freq
        }
        
        print("📡 Sending raw timing array:")
        print("   Pulses: \(timings.count)")
        print("   Duration: ~\(timings.reduce(0, +) / 1000)ms")
        print("   Frequency: \(audioPlayer.carrierFrequency)Hz")
        
        audioPlayer.transmit(timings) { [weak self] (success: Bool) in
            DispatchQueue.main.async {
                if success {
                    self?.audioPlayer.status = "✅ Raw command sent!"
                    print("✅ Raw command transmitted successfully")
                } else {
                    self?.audioPlayer.status = "❌ Failed to send"
                    print("❌ Raw transmission failed")
                }
            }
        }
    }
}

