# Universal AC Remote - iOS App

Control Air Conditioners from **any brand** using your iPhone with an external IR adapter!

## 🌟 Features

### **Universal Brand Support**
Choose from 10 popular AC brands:
- 🔵 **LG** (✅ Fully implemented)
- 🔷 **Daikin** (🚧 Coming soon)
- 🔺 **Mitsubishi** (🚧 Coming soon)
- ⚪️ **Panasonic** (🚧 Coming soon)
- 💙 **Samsung** (🚧 Coming soon)
- 🟢 **Gree** (🚧 Coming soon)
- 🔶 **Fujitsu** (🚧 Coming soon)
- 🔴 **Hitachi** (🚧 Coming soon)
- ❄️ **Carrier** (🚧 Coming soon)
- ⭐️ **Toshiba** (🚧 Coming soon)

### **Complete AC Control**
- **Power**: On/Off with dedicated buttons
- **5 Operating Modes**: Cool ❄️, Heat 🔥, Fan 💨, Dry 💧, Auto 🔄
- **6 Fan Speeds**: Auto, Lowest, Low, Medium, High, Max
- **Temperature Control**: 18°C - 30°C (adjustable range by brand)
- **Quick Presets**: One-tap shortcuts for common settings
- **Real-time Status**: See current AC state in the UI

### **IR Testing Tools**
- Test pulse transmission
- Continuous carrier wave
- Captured pattern replay
- Adjustable carrier frequency (36.7kHz, 38kHz, 40kHz, 56kHz)
- Square wave / Sine wave selection

---

## 🏗️ Architecture

### **Protocol-Based Design**

```
ACProtocol (Interface)
    ↓
ACControllerProtocol
    ↓
    ├── LGACController (✅ Implemented)
    ├── DaikinACController (🚧 Placeholder)
    ├── MitsubishiACController (🚧 Placeholder)
    └── ... (Other brands)
```

### **Key Components**

#### 1. **ACProtocol.swift** - Universal Interface
Defines common enums and protocol that all AC controllers must implement:
- `ACBrand` - Supported brands with icons
- `ACMode` - Universal modes (Cool, Heat, Fan, Dry, Auto)
- `ACFanSpeed` - Universal fan speeds
- `ACControllerProtocol` - Required methods for all controllers

#### 2. **ACControllerFactory.swift** - Controller Factory
Creates appropriate controller based on selected brand:
```swift
let controller = ACControllerFactory.createController(
    for: .lg, 
    audioPlayer: audioPlayer
)
```

#### 3. **LGACController.swift** - LG Implementation
Complete LG AC protocol implementation:
- 28-bit message encoding
- MSB first transmission
- Checksum calculation
- Based on IRremoteESP8266 `ir_LG.cpp`

#### 4. **UniversalACControlView.swift** - Universal UI
Brand-agnostic SwiftUI interface that adapts to any controller:
- Brand selection carousel
- Dynamic mode/fan speed display (based on controller capabilities)
- Temperature control with brand-specific limits
- Quick preset buttons
- Advanced settings (carrier frequency, waveform)

#### 5. **IRAudioPlayer.swift** - Audio Engine
Converts IR timing patterns to audio signals:
- AVAudioEngine-based generation
- 38kHz carrier frequency (configurable)
- Square/sine wave support
- 96kHz sample rate (Nyquist-compliant)

---

## 🔧 How It Works

### **The Signal Chain**

```
User Interaction
    ↓
UniversalACControlView
    ↓
ACController (brand-specific)
    ↓
Protocol Encoding (28-bit LG message)
    ↓
Timing Array [8500, 4250, 550, 1600, ...]
    ↓
IRAudioPlayer (converts to audio)
    ↓
38kHz Audio Waveform
    ↓
IR Adapter (audio → IR light)
    ↓
AC Unit receives command ✅
```

### **Example: Sending "Cool 24°C" to LG AC**

1. **User Action**: Taps "Cool 24°C" preset
2. **Controller**: `LGACController.configure(power: true, mode: .cool, temperature: 24, fanSpeed: .auto)`
3. **Encoding**: Creates 28-bit message: `0x8809A45`
   - Address: `0x88` (LG AC)
   - Command: Mode=Cool, Temp=24, Fan=Auto
   - Checksum: `0x5`
4. **Timing**: Converts to mark/space array:
   ```
   [8500, 4250,  // Header
    550, 1600,   // Bit 1 (long space = "1")
    550, 550,    // Bit 0 (short space = "0")
    ...]
   ```
5. **Audio**: Generates 38kHz tone during "marks", silence during "spaces"
6. **Transmission**: iPhone plays audio → IR adapter → AC responds!

---

## 🚀 Getting Started

### **Prerequisites**
- iPhone with Lightning or USB-C port
- External IR adapter (recognized as audio device)
- Xcode 15.0+
- iOS 17.0+

### **Installation**

1. **Clone & Open**:
   ```bash
   cd ACRemote
   open ACRemote.xcodeproj
   ```

2. **Add Files** (if needed):
   Ensure these files are in your target:
   - `ACProtocol.swift`
   - `ACControllerFactory.swift`
   - `Controllers/LGACController.swift`
   - `UniversalACControlView.swift`
   - `MainTabView.swift`
   - `IRAudioPlayer.swift`

3. **Build & Run**:
   - Select your iPhone as target
   - Build and run (⌘R)

### **First Use**

1. **Plug in IR adapter** to iPhone
2. **Select your AC brand** from the carousel
3. **Check audio route** - Should show your IR adapter
4. **Set volume to MAXIMUM** 🔊
5. **Point IR LED at AC unit**
6. **Try a quick preset** (Cool 24°C)

---

## 📚 Adding New Brands

Want to add support for another brand? Follow these steps:

### **Step 1: Find Protocol Constants**

Look up your brand in `IRremoteESP8266-master/src/ir_[Brand].cpp`:

```cpp
// Example from ir_Samsung.cpp
const uint16_t kSamsungHdrMark = 4500;
const uint16_t kSamsungHdrSpace = 4500;
const uint16_t kSamsungBitMark = 590;
const uint16_t kSamsungOneSpace = 1690;
const uint16_t kSamsungZeroSpace = 590;
```

### **Step 2: Create Controller**

Create `Controllers/SamsungACController.swift`:

```swift
class SamsungACController: ObservableObject, ACControllerProtocol {
    let brand: ACBrand = .samsung
    
    // Implement required properties and methods
    // Use Samsung-specific encoding logic
}
```

### **Step 3: Update Factory**

In `ACControllerFactory.swift`:

```swift
case .samsung:
    return SamsungACController(audioPlayer: audioPlayer)
```

### **Step 4: Mark as Implemented**

```swift
static func isImplemented(_ brand: ACBrand) -> Bool {
    switch brand {
    case .lg, .samsung:  // Add your brand
        return true
    default:
        return false
    }
}
```

That's it! The UI automatically adapts to your new controller! 🎉

---

## 🎓 Protocol Details

### **LG Protocol (28-bit)**

**Message Structure**:
```
[Address:8][Command:16][Checksum:4]
    0x88     Mode+Temp+Fan    Sum of nibbles
```

**Timing** (microseconds):
- Header Mark: 8500μs
- Header Space: 4250μs
- Bit Mark: 550μs (fixed for all bits)
- "0" Space: 550μs (short)
- "1" Space: 1600μs (long)

**Command Encoding**:
```swift
command = (fan << 4) | (mode << 12) | (temp << 8) | power
```

**Example**:
```
Cool mode, 24°C, Auto fan, Power ON
→ 0x8809A45
→ Binary: 1000 1000 0000 1001 1010 0100 0101
→ Transmission: ~54ms
```

---

## 🔍 Troubleshooting

### **IR Not Working?**
- ✅ Volume at maximum?
- ✅ IR adapter plugged in and recognized?
- ✅ Audio route showing adapter name?
- ✅ IR LED pointing directly at AC?
- ✅ Try "Test Pulse" in IR Tester tab first
- ✅ Try different carrier frequencies
- ✅ Try square wave vs sine wave

### **Wrong Brand Selected?**
- Switch brand in the top carousel
- Each brand has different protocol constants
- LG won't control Samsung and vice versa

### **App Crashes?**
- Clean build folder (Shift+⌘+K)
- Rebuild (⌘+B)
- Make sure all files are added to target

---

## 📖 Documentation

### **Key Files**

| File | Purpose | Lines |
|------|---------|-------|
| `ACProtocol.swift` | Universal AC interface | ~120 |
| `LGACController.swift` | LG implementation | ~200 |
| `ACControllerFactory.swift` | Controller factory | ~100 |
| `UniversalACControlView.swift` | Universal UI | ~400 |
| `IRAudioPlayer.swift` | Audio IR engine | ~350 |

### **Total LOC**: ~1,200 lines of well-documented Swift code

---

## 🙏 Credits

- **IRremoteESP8266**: Reference library for IR protocols
- **Community**: Protocol reverse engineering
- **You**: For using this app! ❤️

---

## 📜 License

Based on IRremoteESP8266 library:
- Copyright (c) 2015-2021 Contributors
- See individual protocol files for specific copyrights

---

## 🚀 Roadmap

- [x] Universal protocol interface
- [x] LG AC support
- [x] Brand selection UI
- [ ] Daikin AC support
- [ ] Mitsubishi AC support
- [ ] Panasonic AC support
- [ ] Samsung AC support
- [ ] IR learning/recording
- [ ] Saved presets per brand
- [ ] Widget support
- [ ] Siri shortcuts

---

**Ready to control ANY AC with your iPhone!** ❄️🔥💨

*Contributions welcome! Add your brand's protocol and submit a PR!*
