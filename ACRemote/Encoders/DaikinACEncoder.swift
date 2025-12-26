//
//  DaikinACEncoder.swift
//  ACRemote
//
//  Daikin Air Conditioner Protocol Encoder
//  Based on IRremoteESP8266 library (ir_Daikin.cpp)
//  TODO: Implement based on IRremoteESP8266 or Arduino captures
//

import Foundation

/// Daikin AC Command Encoder (Placeholder)
/// Protocol: Multi-section with longer messages
/// Carrier: 38kHz
class DaikinACEncoder: ACCommandEncoder {
    func encode(state: ACState) -> UInt64 {
        // TODO: Implement based on IRremoteESP8266 ir_Daikin.cpp
        // Daikin uses longer messages, might need encodeMultiple()
        return 0
    }
}

