/*
 * IR Receiver for Arduino UNO R4
 * Based on IRremoteESP8266 examples
 * 
 * Receives and decodes IR signals, displaying:
 * - Protocol type and decoded values
 * - Raw timing data for analysis
 * - Human-readable output
 * 
 * An IR detector/demodulator must be connected to the input RECV_PIN.
 */

#include <IRremote.hpp>

// ==================== TUNEABLE PARAMETERS ====================
// IR receiver pin (connected to IR detector output)
const uint8_t RECV_PIN = 8;

// Serial baud rate - use 115200 for best results
const uint32_t BAUD_RATE = 115200;

// Set to true to see raw timing values in microseconds
const bool PRINT_RAW_DATA = true;
// ==================== END PARAMETERS ====================

// Structure to store IR signal data
struct IRSignal {
  decode_type_t protocol;
  uint16_t address;
  uint16_t command;
  uint32_t decodedRawData;
  uint16_t numberOfBits;
  bool isValid;
};

IRSignal lastSignal = {UNKNOWN, 0, 0, 0, 0, false};
IRSignal referenceSignal = {UNKNOWN, 0, 0, 0, 0, false};  // Store reference for comparison
bool useReferenceMode = false;

// Function to store signal data
void storeSignal(IRSignal &signal) {
  signal.protocol = IrReceiver.decodedIRData.protocol;
  signal.address = IrReceiver.decodedIRData.address;
  signal.command = IrReceiver.decodedIRData.command;
  signal.decodedRawData = IrReceiver.decodedIRData.decodedRawData;
  signal.numberOfBits = IrReceiver.decodedIRData.numberOfBits;
  signal.isValid = true;
}

// Function to print detailed comparison
void compareSignals(IRSignal &sig1, IRSignal &sig2, const char* sig1Name, const char* sig2Name) {
  Serial.println();
  Serial.print(F("======== DETAILED COMPARISON: "));
  Serial.print(sig1Name);
  Serial.print(F(" vs "));
  Serial.print(sig2Name);
  Serial.println(F(" ========"));
  
  bool allMatch = true;
  
  // Protocol comparison
  Serial.print(F("Protocol:     "));
  if (sig1.protocol == sig2.protocol) {
    Serial.print(F("[MATCH] "));
    Serial.println(getProtocolString(sig1.protocol));
  } else {
    Serial.print(F("[DIFFER] "));
    Serial.print(getProtocolString(sig1.protocol));
    Serial.print(F(" vs "));
    Serial.println(getProtocolString(sig2.protocol));
    allMatch = false;
  }
  
  // Address comparison
  Serial.print(F("Address:      "));
  if (sig1.address == sig2.address) {
    Serial.print(F("[MATCH] 0x"));
    Serial.println(sig1.address, HEX);
  } else {
    Serial.print(F("[DIFFER] 0x"));
    Serial.print(sig1.address, HEX);
    Serial.print(F(" vs 0x"));
    Serial.println(sig2.address, HEX);
    allMatch = false;
  }
  
  // Command comparison
  Serial.print(F("Command:      "));
  if (sig1.command == sig2.command) {
    Serial.print(F("[MATCH] 0x"));
    Serial.println(sig1.command, HEX);
  } else {
    Serial.print(F("[DIFFER] 0x"));
    Serial.print(sig1.command, HEX);
    Serial.print(F(" vs 0x"));
    Serial.println(sig2.command, HEX);
    allMatch = false;
  }
  
  // Number of bits comparison
  Serial.print(F("Bits:         "));
  if (sig1.numberOfBits == sig2.numberOfBits) {
    Serial.print(F("[MATCH] "));
    Serial.println(sig1.numberOfBits);
  } else {
    Serial.print(F("[DIFFER] "));
    Serial.print(sig1.numberOfBits);
    Serial.print(F(" vs "));
    Serial.println(sig2.numberOfBits);
    allMatch = false;
  }
  
  // Raw data comparison
  Serial.print(F("Raw Data:     "));
  if (sig1.decodedRawData == sig2.decodedRawData) {
    Serial.print(F("[MATCH] 0x"));
    Serial.println(sig1.decodedRawData, HEX);
  } else {
    Serial.print(F("[DIFFER] 0x"));
    Serial.print(sig1.decodedRawData, HEX);
    Serial.print(F(" vs 0x"));
    Serial.println(sig2.decodedRawData, HEX);
    allMatch = false;
  }
  
  // Overall verdict
  Serial.println();
  Serial.print(F(">>> OVERALL VERDICT: "));
  if (allMatch) {
    Serial.println(F("*** IDENTICAL SIGNALS ***"));
  } else {
    Serial.println(F("xxx DIFFERENT SIGNALS xxx"));
  }
  
  Serial.println(F("================================================="));
}

void setup() {
  Serial.begin(BAUD_RATE);
  while (!Serial && millis() < 3000); // Wait for serial or timeout
  
  // Start the IR receiver
  IrReceiver.begin(RECV_PIN, ENABLE_LED_FEEDBACK);
  
  Serial.println(F("==========================================="));
  Serial.println(F("IR Receiver Ready (Arduino UNO R4)"));
  Serial.println(F("Signal Comparison Tool"));
  Serial.print(F("Receiver Pin: "));
  Serial.println(RECV_PIN);
  Serial.println(F("==========================================="));
  Serial.println(F("\nMODES:"));
  Serial.println(F("1. Normal: Compares each signal with previous"));
  Serial.println(F("2. Reference: First signal = reference, rest compared to it"));
  Serial.println(F("\nSend 'R' via Serial Monitor to toggle Reference Mode"));
  Serial.println(F("Send 'C' to clear reference signal"));
  Serial.println(F("==========================================="));
  Serial.println();
}

void loop() {
  // Check for serial commands
  if (Serial.available()) {
    char cmd = Serial.read();
    if (cmd == 'R' || cmd == 'r') {
      useReferenceMode = !useReferenceMode;
      Serial.print(F("\n>>> Reference Mode: "));
      Serial.println(useReferenceMode ? F("ON (First signal will be reference)") : F("OFF (Normal mode)"));
      if (useReferenceMode) {
        referenceSignal.isValid = false;
        Serial.println(F(">>> Capture your FIRST signal now (e.g., from physical remote)"));
      }
      Serial.println();
    } else if (cmd == 'C' || cmd == 'c') {
      referenceSignal.isValid = false;
      lastSignal.isValid = false;
      Serial.println(F("\n>>> All signals cleared\n"));
    }
  }
  
  if (IrReceiver.decode()) {
    
    // Skip repeat signals for cleaner comparison
    if (IrReceiver.decodedIRData.flags & IRDATA_FLAGS_IS_REPEAT) {
      IrReceiver.resume();
      return;
    }
    
    // Print timestamp
    Serial.print(F("\n[Timestamp: "));
    Serial.print(millis() / 1000);
    Serial.print(F("."));
    Serial.print(millis() % 1000);
    Serial.println(F("s]"));
    
    // Print protocol and decoded data
    Serial.println(F("-------------------------------------------"));
    IrReceiver.printIRResultShort(&Serial);
    Serial.println();
    
    // Print additional info for all protocols
    Serial.print(F("Protocol: "));
    Serial.println(getProtocolString(IrReceiver.decodedIRData.protocol));
    
    Serial.print(F("Address: 0x"));
    Serial.println(IrReceiver.decodedIRData.address, HEX);
    
    Serial.print(F("Command: 0x"));
    Serial.println(IrReceiver.decodedIRData.command, HEX);
    
    Serial.print(F("Raw Data: 0x"));
    Serial.println(IrReceiver.decodedIRData.decodedRawData, HEX);
    
    Serial.print(F("Extra: 0x"));
    Serial.println(IrReceiver.decodedIRData.extra, HEX);
    
    Serial.print(F("Number of bits: "));
    Serial.println(IrReceiver.decodedIRData.numberOfBits);
    
    // Special handling for Panasonic-like protocols
    if (IrReceiver.decodedIRData.protocol == PANASONIC || 
        IrReceiver.decodedIRData.protocol == KASEIKYO) {
      Serial.println(F("\n--- Panasonic/Kaseikyo Specific ---"));
      Serial.print(F("Vendor ID: 0x"));
      Serial.println(IrReceiver.decodedIRData.address, HEX);
      Serial.print(F("Device ID: 0x"));
      Serial.println((IrReceiver.decodedIRData.decodedRawData >> 32) & 0xFFFF, HEX);
      Serial.print(F("Subdevice: 0x"));
      Serial.println((IrReceiver.decodedIRData.decodedRawData >> 48) & 0xFF, HEX);
    }
    
    // Print raw timing data if enabled
    if (PRINT_RAW_DATA) {
      Serial.println();
      Serial.println(F("Raw Timing (microseconds):"));
      IrReceiver.printIRResultRawFormatted(&Serial, true);
    }
    
    // Handle Reference Mode
    if (useReferenceMode) {
      if (!referenceSignal.isValid) {
        // Store first signal as reference
        storeSignal(referenceSignal);
        Serial.println();
        Serial.println(F("+---------------------------------------+"));
        Serial.println(F("|  REFERENCE SIGNAL CAPTURED            |"));
        Serial.println(F("|  Now send signal from OTHER source    |"));
        Serial.println(F("+---------------------------------------+"));
      } else {
        // Compare with reference
        IRSignal currentSignal;
        storeSignal(currentSignal);
        compareSignals(referenceSignal, currentSignal, "REFERENCE", "CURRENT");
        Serial.println(F("\n>>> Send 'R' to exit Reference Mode or 'C' to clear"));
      }
    } else {
      // Normal mode: compare with last signal
      if (lastSignal.isValid) {
        IRSignal currentSignal;
        storeSignal(currentSignal);
        compareSignals(lastSignal, currentSignal, "PREVIOUS", "CURRENT");
      } else {
        Serial.println(F("\n>>> First signal captured. Send another to compare."));
      }
    }
    
    // Store current signal as last signal (only in normal mode)
    if (!useReferenceMode) {
      storeSignal(lastSignal);
    }
    
    Serial.println(F("==========================================="));
    Serial.println();
    
    // Enable receiving the next IR signal
    IrReceiver.resume();
  }
}