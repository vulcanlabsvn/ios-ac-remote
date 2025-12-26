//
//  ToshibaACEncoder.swift
//  ACRemote
//
//  Toshiba Air Conditioner Protocol Encoder
//  Based on IRremoteESP8266 library (ir_Toshiba.cpp)
//

import Foundation

/// Toshiba AC Command Encoder
/// Protocol: 72-bit message (9 bytes)
/// Carrier: 38kHz
class ToshibaACEncoder: ACCommandEncoder {
    
    // Toshiba protocol uses 9 bytes (72 bits)
    private let stateLength = 9
    
    // Known good state template from IRremoteESP8266
    private let defaultState: [UInt8] = [
        0xF2, 0x0D, 0x03, 0xFC, 0x01,  // Header bytes
        0x00, 0x00, 0x00,              // Data bytes
        0x00                           // Checksum
    ]
    
    func encode(state: ACState) -> UInt64 {
        var stateBytes = defaultState
        
        // Byte 5: Swing (bits 0-2) and Temperature (bits 4-7)
        // Temperature: 17-30°C encoded as 0-13
        let temp = UInt8(max(17, min(30, state.temperature)))
        let tempEncoded = (temp - 17) & 0xF
        stateBytes[5] = tempEncoded << 4
        
        // Swing
        if state.swing {
            stateBytes[5] |= 0x01  // kToshibaAcSwingOn
        } else {
            stateBytes[5] |= 0x02  // kToshibaAcSwingOff
        }
        
        // Byte 6: Mode (bits 0-2) and Fan (bits 5-7)
        var modeValue: UInt8
        if !state.power {
            modeValue = 7  // kToshibaAcOff
        } else {
            switch state.mode {
            case .auto: modeValue = 0  // kToshibaAcAuto
            case .cool: modeValue = 1  // kToshibaAcCool
            case .dry:  modeValue = 2  // kToshibaAcDry
            case .heat: modeValue = 3  // kToshibaAcHeat
            case .fan:  modeValue = 4  // kToshibaAcFan
            }
        }
        stateBytes[6] = modeValue & 0x7
        
        // Fan speed (bits 5-7 of byte 6)
        let fanValue: UInt8
        switch state.fanSpeed {
        case .auto:   fanValue = 0  // kToshibaAcFanAuto
        case .low:    fanValue = 1  // kToshibaAcFanMin
        case .medium: fanValue = 3  // kToshibaAcFanMed
        case .high:   fanValue = 5  // kToshibaAcFanMax
        }
        stateBytes[6] |= (fanValue & 0x7) << 5
        
        // Byte 8: Eco/Turbo
        if state.turbo {
            stateBytes[8] = 0x01  // kToshibaAcTurboOn
        } else if state.quiet {
            stateBytes[8] = 0x03  // kToshibaAcEconoOn
        } else {
            stateBytes[8] = 0x00
        }
        
        // Calculate checksum (XOR of bytes 0-7)
        stateBytes[8] = calculateChecksum(stateBytes)
        
        // Return first 8 bytes as UInt64 (little-endian)
        var result: UInt64 = 0
        for i in 0..<8 {
            result |= UInt64(stateBytes[i]) << (i * 8)
        }
        
        return result
    }
    
    func encodeMultiple(state: ACState) -> [UInt64] {
        var stateBytes = defaultState
        
        // Same encoding as above
        let temp = UInt8(max(17, min(30, state.temperature)))
        let tempEncoded = (temp - 17) & 0xF
        stateBytes[5] = tempEncoded << 4
        
        if state.swing {
            stateBytes[5] |= 0x01
        } else {
            stateBytes[5] |= 0x02
        }
        
        var modeValue: UInt8
        if !state.power {
            modeValue = 7
        } else {
            switch state.mode {
            case .auto: modeValue = 0
            case .cool: modeValue = 1
            case .dry:  modeValue = 2
            case .heat: modeValue = 3
            case .fan:  modeValue = 4
            }
        }
        stateBytes[6] = modeValue & 0x7
        
        let fanValue: UInt8
        switch state.fanSpeed {
        case .auto:   fanValue = 0
        case .low:    fanValue = 1
        case .medium: fanValue = 3
        case .high:   fanValue = 5
        }
        stateBytes[6] |= (fanValue & 0x7) << 5
        
        if state.turbo {
            stateBytes[8] = 0x01
        } else if state.quiet {
            stateBytes[8] = 0x03
        } else {
            stateBytes[8] = 0x00
        }
        
        stateBytes[8] = calculateChecksum(stateBytes)
        
        // Convert 9 bytes to array of UInt64 chunks
        var results: [UInt64] = []
        
        // First 8 bytes
        var chunk1: UInt64 = 0
        for i in 0..<8 {
            chunk1 |= UInt64(stateBytes[i]) << (i * 8)
        }
        results.append(chunk1)
        
        // Last byte (9th byte)
        results.append(UInt64(stateBytes[8]))
        
        return results
    }
    
    private func calculateChecksum(_ state: [UInt8]) -> UInt8 {
        // Toshiba checksum: XOR of bytes 0 through 7
        var checksum: UInt8 = 0
        for i in 0..<8 {
            checksum ^= state[i]
        }
        return checksum
    }
}

