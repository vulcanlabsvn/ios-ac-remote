//
//  LGACEncoder.swift
//  ACRemote
//
//  LG Air Conditioner Protocol Encoder
//  Based on IRremoteESP8266 library (ir_LG.cpp)
//

import Foundation

/// LG AC Command Encoder
/// Protocol: 28-bit (Address:8 + Command:16 + Checksum:4)
/// Carrier: 38kHz
class LGACEncoder: ACCommandEncoder {
    
    func encode(state: ACState) -> UInt64 {
        let address: UInt64 = 0x88  // LG AC address
        var command: UInt64 = 0
        
        // Temperature (offset by 15, stored in bits 8-11)
        let tempValue = UInt64(state.temperature - 15)
        command |= (tempValue & 0xF) << 8
        
        // Mode (bits 12-14)
        let modeValue: UInt64 = {
            switch state.mode {
            case .cool: return 0
            case .dry: return 1
            case .fan: return 2
            case .auto: return 3
            case .heat: return 4
            }
        }()
        command |= (modeValue & 0x7) << 12
        
        // Fan speed (bits 4-6)
        let fanValue: UInt64 = {
            switch state.fanSpeed {
            case .low: return 0
            case .medium: return 2
            case .high: return 4
            case .auto: return 5
            }
        }()
        command |= (fanValue & 0x7) << 4
        
        // Power (bit 2)
        if state.power {
            command |= 0x4
        }
        
        // Calculate checksum (sum of nibbles)
        let checksum = calculateChecksum(command)
        
        // Combine: [Address:8][Command:16][Checksum:4]
        return (address << 20) | (command << 4) | checksum
    }
    
    private func calculateChecksum(_ value: UInt64) -> UInt64 {
        var sum: UInt64 = 0
        var temp = value
        for _ in 0..<4 {
            sum += temp & 0xF
            temp >>= 4
        }
        return sum & 0xF
    }
}

