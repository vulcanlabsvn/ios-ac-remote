//
//  ACProtocol.swift
//  ACRemote
//
//  IR Protocol data structures for AC remote control
//  Based on IRremoteESP8266 library and Arduino reverse engineering
//

import Foundation

// MARK: - Protocol Timing Structure

/// Stores all timing constants for an IR protocol (in microseconds)
struct IRProtocolTiming {
    let headerMark: Int          // Header pulse duration
    let headerSpace: Int         // Header space duration
    let bitMark: Int             // Mark duration for each bit
    let oneSpace: Int            // Space duration for bit "1"
    let zeroSpace: Int           // Space duration for bit "0"
    let footerMark: Int?         // Optional trailing mark
    let carrierFrequency: Int    // Carrier frequency in Hz (e.g., 38000)
    let bitCount: Int            // Total bits in the message
    let repeatCount: Int         // How many times to repeat the command (default 0)
    
    init(
        headerMark: Int,
        headerSpace: Int,
        bitMark: Int,
        oneSpace: Int,
        zeroSpace: Int,
        footerMark: Int? = nil,
        carrierFrequency: Int = 38000,
        bitCount: Int,
        repeatCount: Int = 0
    ) {
        self.headerMark = headerMark
        self.headerSpace = headerSpace
        self.bitMark = bitMark
        self.oneSpace = oneSpace
        self.zeroSpace = zeroSpace
        self.footerMark = footerMark
        self.carrierFrequency = carrierFrequency
        self.bitCount = bitCount
        self.repeatCount = repeatCount
    }
}

// MARK: - Command Structure

/// Represents the structure of a command for a specific brand
enum CommandStructure {
    case simple(bits: Int)                           // Single value (e.g., 28-bit LG)
    case addressCommand(addressBits: Int, commandBits: Int, checksumBits: Int)  // Address + Command + Checksum
    case custom                                      // Custom encoding (handle in brand-specific encoder)
}

// MARK: - AC State

/// Universal AC state that works across all brands
struct ACState {
    var power: Bool
    var mode: ACMode
    var temperature: Int        // Celsius
    var fanSpeed: FanSpeed
    var swing: Bool             // Vertical swing on/off
    var turbo: Bool             // Turbo/Powerful mode
    var quiet: Bool             // Quiet/Silent mode
    var light: Bool             // Display light on/off
    var sleep: Bool             // Sleep mode
    
    init(
        power: Bool = false,
        mode: ACMode = .cool,
        temperature: Int = 24,
        fanSpeed: FanSpeed = .auto,
        swing: Bool = false,
        turbo: Bool = false,
        quiet: Bool = false,
        light: Bool = true,
        sleep: Bool = false
    ) {
        self.power = power
        self.mode = mode
        self.temperature = temperature
        self.fanSpeed = fanSpeed
        self.swing = swing
        self.turbo = turbo
        self.quiet = quiet
        self.light = light
        self.sleep = sleep
    }
}

// MARK: - Enums

enum ACMode: String, CaseIterable, Codable {
    case cool = "Cool"
    case heat = "Heat"
    case fan = "Fan"
    case dry = "Dry"
    case auto = "Auto"
}

enum FanSpeed: String, CaseIterable, Identifiable, Codable {
    case auto = "Auto"
    case low = "Low"
    case medium = "Medium"
    case high = "High"
    
    var id: String { rawValue }
}

// MARK: - Brand Definition

/// Represents an AC brand with its protocol information
struct ACBrand {
    let id: String              // Unique identifier (e.g., "lg", "daikin")
    let name: String            // Display name
    let timing: IRProtocolTiming
    let structure: CommandStructure
    let temperatureRange: ClosedRange<Int>
    let supportedModes: [ACMode]
    let supportedFanSpeeds: [FanSpeed]
    let hasSwing: Bool
    let hasTurbo: Bool
    let hasQuiet: Bool
    let encoder: ACCommandEncoder  // Brand-specific encoder
    
    init(
        id: String,
        name: String,
        timing: IRProtocolTiming,
        structure: CommandStructure,
        temperatureRange: ClosedRange<Int> = 18...30,
        supportedModes: [ACMode] = ACMode.allCases,
        supportedFanSpeeds: [FanSpeed] = FanSpeed.allCases,
        hasSwing: Bool = true,
        hasTurbo: Bool = false,
        hasQuiet: Bool = false,
        encoder: ACCommandEncoder
    ) {
        self.id = id
        self.name = name
        self.timing = timing
        self.structure = structure
        self.temperatureRange = temperatureRange
        self.supportedModes = supportedModes
        self.supportedFanSpeeds = supportedFanSpeeds
        self.hasSwing = hasSwing
        self.hasTurbo = hasTurbo
        self.hasQuiet = hasQuiet
        self.encoder = encoder
    }
}

// MARK: - Command Encoder Protocol

/// Protocol that each brand must implement to encode AC state into IR timings
protocol ACCommandEncoder {
    /// Encodes the AC state into a raw data value
    /// - Parameter state: The current AC state
    /// - Returns: Raw data as UInt64 (can represent up to 64 bits)
    func encode(state: ACState) -> UInt64
    
    /// Optional: Some brands might need to return multiple commands
    func encodeMultiple(state: ACState) -> [UInt64]
}

// Default implementation for single command brands
extension ACCommandEncoder {
    func encodeMultiple(state: ACState) -> [UInt64] {
        return [encode(state: state)]
    }
}

// MARK: - Timing Array Generator

/// Converts raw data and protocol timing into IR timing arrays for IRAudioPlayer
struct IRTimingGenerator {
    
    /// Generate timing array from raw data and protocol timing
    /// - Parameters:
    ///   - rawData: The encoded command data
    ///   - timing: The protocol timing constants
    ///   - isMSBFirst: Whether to send Most Significant Bit first (default true)
    /// - Returns: Array of integers representing alternating mark/space durations in microseconds
    static func generateTimings(
        rawData: UInt64,
        timing: IRProtocolTiming,
        isMSBFirst: Bool = true
    ) -> [Int] {
        var timings: [Int] = []
        
        // Header
        timings.append(timing.headerMark)
        timings.append(timing.headerSpace)
        
        // Data bits
        for bitIndex in 0..<timing.bitCount {
            let actualBitIndex = isMSBFirst ? (timing.bitCount - 1 - bitIndex) : bitIndex
            let bitValue = (rawData >> actualBitIndex) & 1
            
            timings.append(timing.bitMark)
            timings.append(bitValue == 1 ? timing.oneSpace : timing.zeroSpace)
        }
        
        // Footer (trailing mark)
        if let footerMark = timing.footerMark {
            timings.append(footerMark)
        } else {
            timings.append(timing.bitMark)  // Default trailing mark
        }
        
        return timings
    }
    
    /// Generate timing array with repeats
    static func generateWithRepeats(
        rawData: UInt64,
        timing: IRProtocolTiming,
        isMSBFirst: Bool = true
    ) -> [Int] {
        let baseTimings = generateTimings(rawData: rawData, timing: timing, isMSBFirst: isMSBFirst)
        
        guard timing.repeatCount > 0 else {
            return baseTimings
        }
        
        var result = baseTimings
        
        // Add gap between repeats (typically 20ms = 20000μs)
        let repeatGap = 20000
        
        for _ in 0..<timing.repeatCount {
            result.append(repeatGap)  // Gap (no carrier)
            result.append(contentsOf: baseTimings)
        }
        
        return result
    }
}

