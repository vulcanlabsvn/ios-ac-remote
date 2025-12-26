//
//  ACDatabase.swift
//  ACRemote
//
//  Database of IR protocols for all supported AC brands
//  Data from IRremoteESP8266 and Arduino reverse engineering
//

import Foundation

// MARK: - Brand Database

/// Central database of all supported AC brands
class ACDatabase {
    static let shared = ACDatabase()
    
    private init() {}
    
    // MARK: - Brand Definitions
    
    /// LG AC Protocol
    /// Based on IRremoteESP8266/src/ir_LG.cpp
    let lg = ACBrand(
        id: "lg",
        name: "LG",
        timing: IRProtocolTiming(
            headerMark: 8500,
            headerSpace: 4250,
            bitMark: 550,
            oneSpace: 1600,
            zeroSpace: 550,
            footerMark: 550,
            carrierFrequency: 38000,
            bitCount: 28,
            repeatCount: 0
        ),
        structure: .addressCommand(addressBits: 8, commandBits: 16, checksumBits: 4),
        temperatureRange: 18...30,
        supportedModes: [.cool, .heat, .fan, .dry, .auto],
        supportedFanSpeeds: [.auto, .low, .medium, .high],
        hasSwing: false,
        hasTurbo: false,
        hasQuiet: false,
        encoder: LGACEncoder()
    )
    
    /// Daikin AC Protocol
    /// Based on IRremoteESP8266/src/ir_Daikin.cpp
    /// TODO: Fill in exact values from your Arduino captures
    let daikin = ACBrand(
        id: "daikin",
        name: "Daikin",
        timing: IRProtocolTiming(
            headerMark: 3650,
            headerSpace: 1623,
            bitMark: 428,
            oneSpace: 1280,
            zeroSpace: 428,
            footerMark: 428,
            carrierFrequency: 38000,
            bitCount: 64,  // Daikin uses longer messages
            repeatCount: 0
        ),
        structure: .custom,
        temperatureRange: 18...30,
        supportedModes: [.cool, .heat, .fan, .dry, .auto],
        supportedFanSpeeds: [.auto, .low, .medium, .high],
        hasSwing: true,
        hasTurbo: true,
        hasQuiet: true,
        encoder: DaikinACEncoder()
    )
    
    /// Samsung AC Protocol
    /// Based on IRremoteESP8266/src/ir_Samsung.cpp
    /// TODO: Fill in exact values from your Arduino captures
    let samsung = ACBrand(
        id: "samsung",
        name: "Samsung",
        timing: IRProtocolTiming(
            headerMark: 4500,
            headerSpace: 4500,
            bitMark: 590,
            oneSpace: 1690,
            zeroSpace: 590,
            footerMark: 590,
            carrierFrequency: 38000,
            bitCount: 32,
            repeatCount: 0
        ),
        structure: .simple(bits: 32),
        temperatureRange: 16...30,
        supportedModes: [.cool, .heat, .fan, .dry, .auto],
        supportedFanSpeeds: [.auto, .low, .medium, .high],
        hasSwing: true,
        hasTurbo: true,
        hasQuiet: false,
        encoder: SamsungACEncoder()
    )
    
    /// Panasonic AC Protocol
    /// Based on real Arduino captures
    /// TODO: Fill in exact values from your Arduino captures
    let panasonic = ACBrand(
        id: "panasonic",
        name: "Panasonic",
        timing: IRProtocolTiming(
            headerMark: 3600,      // From capture: +3600
            headerSpace: 1650,     // From capture: -1650
            bitMark: 425,          // Average of 400-450μs marks
            oneSpace: 1325,        // Average of 1300-1350μs (long space = "1")
            zeroSpace: 450,        // Average of 450μs (short space = "0")
            footerMark: 400,
            carrierFrequency: 36700,  // Panasonic uses 36.7kHz
            bitCount: 64,          // 64-bit protocol (8 bytes)
            repeatCount: 0
        ),
        structure: .custom,
        temperatureRange: 16...30,
        supportedModes: [.cool, .heat, .fan, .dry, .auto],
        supportedFanSpeeds: [.auto, .low, .medium, .high],
        hasSwing: true,
        hasTurbo: false,
        hasQuiet: true,
        encoder: PanasonicACEncoder()
    )
    
    /// Toshiba AC Protocol
    /// Based on IRremoteESP8266/src/ir_Toshiba.cpp
    /// TODO: Fill in exact values from IRremoteESP8266 or Arduino captures
    let toshiba = ACBrand(
        id: "toshiba",
        name: "Toshiba",
        timing: IRProtocolTiming(
            headerMark: 4400,
            headerSpace: 4300,
            bitMark: 543,
            oneSpace: 1623,
            zeroSpace: 543,
            footerMark: 543,
            carrierFrequency: 38000,
            bitCount: 72,
            repeatCount: 0
        ),
        structure: .custom,
        temperatureRange: 17...30,
        supportedModes: [.cool, .heat, .fan, .dry, .auto],
        supportedFanSpeeds: [.auto, .low, .medium, .high],
        hasSwing: true,
        hasTurbo: false,
        hasQuiet: true,
        encoder: ToshibaACEncoder()
    )
    
    // MARK: - Brand Registry
    
    /// All available brands
    var allBrands: [ACBrand] {
        return [lg, daikin, samsung, panasonic, toshiba]
    }
    
    /// Get brand by ID
    func getBrand(id: String) -> ACBrand? {
        return allBrands.first { $0.id == id }
    }
    
    // MARK: - Add Custom Brand
    
    /// Add a custom brand from Arduino reverse engineering
    /// This allows you to add new brands without recompiling
    private var customBrands: [ACBrand] = []
    
    func addCustomBrand(_ brand: ACBrand) {
        customBrands.append(brand)
    }
    
    var allBrandsIncludingCustom: [ACBrand] {
        return allBrands + customBrands
    }
}

// MARK: - Helper: Raw Data Input

/// Helper structure for adding raw captured data from Arduino
struct RawCaptureData {
    let brandName: String
    let icon: String
    let rawTimings: [Int]  // Direct timing array from Arduino
    
    /// Parse header and bit timings from raw capture
    func analyzeProtocol() -> (headerMark: Int, headerSpace: Int, bitMark: Int, oneSpace: Int, zeroSpace: Int)? {
        guard rawTimings.count >= 4 else { return nil }
        
        // First two are usually header
        let headerMark = rawTimings[0]
        let headerSpace = rawTimings[1]
        
        // Analyze remaining marks and spaces
        var marks: [Int] = []
        var spaces: [Int] = []
        
        for (index, timing) in rawTimings.enumerated().dropFirst(2) {
            if index % 2 == 0 {  // Even indices are marks
                marks.append(timing)
            } else {  // Odd indices are spaces
                spaces.append(timing)
            }
        }
        
        // Most common mark is bitMark
        let bitMark = mostCommon(in: marks) ?? 550
        
        // Two most common spaces are likely zero and one
        let uniqueSpaces = Array(Set(spaces)).sorted()
        guard uniqueSpaces.count >= 2 else { return nil }
        
        let zeroSpace = uniqueSpaces[0]
        let oneSpace = uniqueSpaces[1]
        
        return (headerMark, headerSpace, bitMark, oneSpace, zeroSpace)
    }
    
    private func mostCommon(in array: [Int]) -> Int? {
        let grouped = Dictionary(grouping: array) { $0 }
        return grouped.max { $0.value.count < $1.value.count }?.key
    }
}

