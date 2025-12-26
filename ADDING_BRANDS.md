# Adding New AC Brands to Database

This guide helps you add new AC brands from your Arduino IR captures and IRremoteESP8266 data.

## 📋 Step 1: Capture IR Data with Arduino

Use your Arduino to capture raw timing data from physical remotes:

```
Example Arduino Output:
+8500,-4250 +550,-1600 +550,-550 +550,-1600 ...
Duration=54000us
```

## 🔧 Step 2: Analyze the Protocol

### Extract Key Timing Values:

1. **Header Mark/Space**: First two values (e.g., `+8500,-4250`)
2. **Bit Mark**: The most common "+" value (e.g., `+550`)
3. **Zero Space**: Shorter "-" value (e.g., `-550`)
4. **One Space**: Longer "-" value (e.g., `-1600`)
5. **Carrier Frequency**: Usually 38kHz (38000) or 36.7kHz (36700)

### Example Analysis:

```
Raw: +8500,-4250 +550,-1600 +550,-550 +550,-1600 ...

Header Mark:  8500μs
Header Space: 4250μs
Bit Mark:     550μs
Zero Space:   550μs
One Space:    1600μs
Frequency:    38000Hz
```

## 💾 Step 3: Add to Database

### 3A. Create the Encoder

Open `ACDatabase.swift` and add your encoder:

```swift
/// [YourBrand] AC Command Encoder
struct YourBrandEncoder: ACCommandEncoder {
    func encode(state: ACState) -> UInt64 {
        var command: UInt64 = 0
        
        // Temperature encoding
        let tempValue = UInt64(state.temperature - 16)  // Adjust offset as needed
        command |= (tempValue & 0xF) << 8  // Adjust bit position from protocol
        
        // Mode encoding
        let modeValue: UInt64 = {
            switch state.mode {
            case .cool: return 0  // Use values from your captures
            case .heat: return 1
            case .fan: return 2
            case .dry: return 3
            case .auto: return 4
            }
        }()
        command |= (modeValue & 0x7) << 12  // Adjust bit position
        
        // Fan speed encoding
        let fanValue: UInt64 = {
            switch state.fanSpeed {
            case .low: return 0     // Use values from your captures
            case .medium: return 1
            case .high: return 2
            case .auto: return 3
            }
        }()
        command |= (fanValue & 0x7) << 4  // Adjust bit position
        
        // Power bit
        if state.power {
            command |= 0x1  // Adjust based on protocol
        }
        
        // Add checksum if needed
        // let checksum = calculateChecksum(command)
        
        return command
    }
    
    // Add checksum calculation if your protocol needs it
    private func calculateChecksum(_ value: UInt64) -> UInt64 {
        // Implement based on your protocol
        return 0
    }
}
```

### 3B. Add Brand Definition

In `ACDatabase.swift`, add to the `ACDatabase` class:

```swift
/// [YourBrand] AC Protocol
let yourBrand = ACBrand(
    id: "yourbrand",              // Lowercase, no spaces
    name: "YourBrand",            // Display name
    icon: "🟣",                   // Pick an emoji
    timing: IRProtocolTiming(
        headerMark: 8500,         // From Arduino capture
        headerSpace: 4250,        // From Arduino capture
        bitMark: 550,             // From Arduino capture
        oneSpace: 1600,           // From Arduino capture
        zeroSpace: 550,           // From Arduino capture
        footerMark: 550,          // Optional trailing mark
        carrierFrequency: 38000,  // Usually 38kHz
        bitCount: 32,             // Count bits in your message
        repeatCount: 0            // Some protocols repeat
    ),
    structure: .simple(bits: 32), // Or .addressCommand or .custom
    temperatureRange: 16...30,    // Check your AC's range
    supportedModes: [.cool, .heat, .fan, .dry, .auto],
    supportedFanSpeeds: [.auto, .low, .medium, .high],
    hasSwing: true,               // Does your AC have swing?
    hasTurbo: false,              // Turbo/Powerful mode?
    hasQuiet: false,              // Quiet/Silent mode?
    encoder: YourBrandEncoder()
)
```

### 3C. Register in allBrands

Update the `allBrands` computed property:

```swift
var allBrands: [ACBrand] {
    return [lg, daikin, samsung, panasonic, yourBrand]  // Add yours here
}
```

## 🧪 Step 4: Test Your Brand

### Quick Test with Raw Timings:

```swift
// In your view or test code:
let rawTimings = [8500, 4250, 550, 1600, 550, 550, ...]  // From Arduino
controller.sendRawTimings(rawTimings, carrierFrequency: 38000)
```

### Test with Encoded Command:

```swift
// Switch to your brand
controller.switchBrand(ACDatabase.shared.yourBrand)

// Try power on
controller.setPower(true)

// Try changing temperature
controller.setTemperature(24)
```

## 📊 Reference: Common Protocol Patterns

### Pattern 1: Simple Fixed-Length (LG, Samsung)
```
[Header] + [Data Bits] + [Footer]
Example: 28 bits, MSB first
```

### Pattern 2: Address+Command+Checksum
```
[Header] + [Address:8] + [Command:16] + [Checksum:4]
Example: LG uses this
```

### Pattern 3: Multi-Section (Panasonic, Daikin)
```
[Section1] + [Gap] + [Section2] + [Gap] + [Section3]
Each section has its own header
```

## 📝 Example: Complete Brand Addition

Here's a complete example for a fictional "CoolAir" brand:

```swift
// 1. Create encoder
struct CoolAirEncoder: ACCommandEncoder {
    func encode(state: ACState) -> UInt64 {
        var data: UInt64 = 0
        
        // CoolAir protocol: [Power:1][Mode:3][Temp:5][Fan:2][Checksum:5] = 16 bits
        data |= (state.power ? 1 : 0) << 15
        
        let mode: UInt64 = { /* mode mapping */ return 0 }()
        data |= (mode & 0x7) << 12
        
        let temp = UInt64(state.temperature - 16)
        data |= (temp & 0x1F) << 7
        
        let fan: UInt64 = { /* fan mapping */ return 0 }()
        data |= (fan & 0x3) << 5
        
        let checksum = data ^ 0x1F  // Example checksum
        data |= checksum & 0x1F
        
        return data
    }
}

// 2. Define brand
let coolAir = ACBrand(
    id: "coolair",
    name: "CoolAir",
    icon: "❄️",
    timing: IRProtocolTiming(
        headerMark: 9000,
        headerSpace: 4500,
        bitMark: 560,
        oneSpace: 1690,
        zeroSpace: 560,
        carrierFrequency: 38000,
        bitCount: 16
    ),
    structure: .simple(bits: 16),
    encoder: CoolAirEncoder()
)

// 3. Add to allBrands array
```

## 🔍 Debugging Tips

1. **Compare with IRremoteESP8266**: Check `IRremoteESP8266-master/src/ir_[Brand].cpp` for reference
2. **Print raw vs encoded**: Compare your encoded timings with Arduino captures
3. **Test bit by bit**: Start with power on/off, then add temperature, mode, etc.
4. **Check MSB vs LSB**: Some protocols are LSB first
5. **Verify checksum**: Many protocols use checksums to validate commands

## 📚 Resources

- **IRremoteESP8266**: `IRremoteESP8266-master/src/`
- **Protocol Docs**: Check each `ir_[Brand].cpp` file for detailed comments
- **Your Arduino Captures**: Keep a log of all captures for reference

---

**Ready to add your brands!** 🚀

Once you add a brand, it automatically appears in the UI and is ready to use!

