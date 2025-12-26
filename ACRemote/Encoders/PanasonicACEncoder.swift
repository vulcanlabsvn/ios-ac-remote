//
//  PanasonicACEncoder.swift
//  ACRemote
//
//  Panasonic Air Conditioner Protocol Encoder
//  Based on IRremoteESP8266 library (ir_Panasonic.cpp)
//

import Foundation

/// Panasonic AC Command Encoder
/// Protocol: 27-byte (216-bit) state array
/// Carrier: 36.7kHz
class PanasonicACEncoder: ACCommandEncoder {
    
    // Panasonic AC protocol uses 27 bytes
    private let stateLength = 27
    
    // Known good initial state from IRremoteESP8266
    private let knownGoodState: [UInt8] = [
        0x02, 0x20, 0xE0, 0x04, 0x00, 0x00, 0x00, 0x06, 0x02,
        0x20, 0xE0, 0x04, 0x00, 0x00, 0x00, 0x80, 0x00, 0x00,
        0x00, 0x0E, 0xE0, 0x00, 0x00, 0x81, 0x00, 0x00, 0x00
    ]
    
    func encode(state: ACState) -> UInt64 {
        var stateBytes = knownGoodState
        
        // Byte 13: Power (bit 0) and Mode (bits 4-6)
        if state.power {
            stateBytes[13] |= 0x01  // Set bit 0
        } else {
            stateBytes[13] &= ~0x01  // Clear bit 0
        }
        
        // Mode (high nibble of byte 13)
        let modeValue: UInt8
        switch state.mode {
        case .auto: modeValue = 0  // 0b000
        case .dry:  modeValue = 2  // 0b010
        case .cool: modeValue = 3  // 0b011
        case .heat: modeValue = 4  // 0b100
        case .fan:  modeValue = 6  // 0b110
        }
        stateBytes[13] = (stateBytes[13] & 0x0F) | (modeValue << 4)
        
        // Byte 14: Temperature (bits 1-5)
        let temp = UInt8(max(16, min(30, state.temperature)))
        stateBytes[14] = (stateBytes[14] & 0x01) | (temp << 1)
        
        // Byte 16: Fan speed (high nibble) and Swing Vertical (low nibble)
        let fanValue: UInt8
        switch state.fanSpeed {
        case .auto:   fanValue = 7  // kPanasonicAcFanAuto
        case .low:    fanValue = 1  // kPanasonicAcFanLow
        case .medium: fanValue = 2  // kPanasonicAcFanMed
        case .high:   fanValue = 3  // kPanasonicAcFanHigh
        }
        stateBytes[16] = (stateBytes[16] & 0x0F) | ((fanValue + 3) << 4)
        
        // Swing Vertical (low nibble of byte 16)
        if state.swing {
            stateBytes[16] = (stateBytes[16] & 0xF0) | 0x0F  // Auto swing
        } else {
            stateBytes[16] = (stateBytes[16] & 0xF0) | 0x01  // Highest position (off)
        }
        
        // Byte 21: Quiet (bit 0) and Powerful (bit 5)
        if state.quiet {
            stateBytes[21] |= 0x01   // Set quiet bit
            stateBytes[21] &= ~0x20  // Clear powerful (mutually exclusive)
        } else {
            stateBytes[21] &= ~0x01  // Clear quiet bit
        }
        
        if state.turbo {
            stateBytes[21] |= 0x20   // Set powerful bit
            stateBytes[21] &= ~0x01  // Clear quiet (mutually exclusive)
        } else {
            stateBytes[21] &= ~0x20  // Clear powerful bit
        }
        
        // Calculate checksum (byte 26)
        stateBytes[26] = calculateChecksum(stateBytes)
        
        // Return first 8 bytes as UInt64 (little-endian)
        var result: UInt64 = 0
        for i in 0..<8 {
            result |= UInt64(stateBytes[i]) << (i * 8)
        }
        
        return result
    }
    
    // Panasonic uses multiple commands (27 bytes total)
    func encodeMultiple(state: ACState) -> [UInt64] {
        var stateBytes = knownGoodState
        
        // Same encoding as above
        if state.power {
            stateBytes[13] |= 0x01
        } else {
            stateBytes[13] &= ~0x01
        }
        
        let modeValue: UInt8
        switch state.mode {
        case .auto: modeValue = 0
        case .dry:  modeValue = 2
        case .cool: modeValue = 3
        case .heat: modeValue = 4
        case .fan:  modeValue = 6
        }
        stateBytes[13] = (stateBytes[13] & 0x0F) | (modeValue << 4)
        
        let temp = UInt8(max(16, min(30, state.temperature)))
        stateBytes[14] = (stateBytes[14] & 0x01) | (temp << 1)
        
        let fanValue: UInt8
        switch state.fanSpeed {
        case .auto:   fanValue = 7
        case .low:    fanValue = 1
        case .medium: fanValue = 2
        case .high:   fanValue = 3
        }
        stateBytes[16] = (stateBytes[16] & 0x0F) | ((fanValue + 3) << 4)
        
        if state.swing {
            stateBytes[16] = (stateBytes[16] & 0xF0) | 0x0F
        } else {
            stateBytes[16] = (stateBytes[16] & 0xF0) | 0x01
        }
        
        if state.quiet {
            stateBytes[21] |= 0x01
            stateBytes[21] &= ~0x20
        } else {
            stateBytes[21] &= ~0x01
        }
        
        if state.turbo {
            stateBytes[21] |= 0x20
            stateBytes[21] &= ~0x01
        } else {
            stateBytes[21] &= ~0x20
        }
        
        stateBytes[26] = calculateChecksum(stateBytes)
        
        // Convert 27 bytes to array of UInt64 chunks
        var results: [UInt64] = []
        for chunkStart in stride(from: 0, to: 27, by: 8) {
            var chunk: UInt64 = 0
            for i in 0..<8 {
                if chunkStart + i < 27 {
                    chunk |= UInt64(stateBytes[chunkStart + i]) << (i * 8)
                }
            }
            results.append(chunk)
        }
        
        return results
    }
    
    private func calculateChecksum(_ state: [UInt8]) -> UInt8 {
        // Panasonic checksum: XOR sum starting from 0xF4
        var sum: UInt8 = 0xF4
        for i in 0..<26 {  // All bytes except the last (checksum byte)
            sum ^= state[i]
        }
        return sum
    }
}

