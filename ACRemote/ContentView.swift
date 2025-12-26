//
//  ContentView.swift
//  ACRemote
//
//  Main AC Control Interface
//  Connected to ACDatabase and IRAudioPlayer
//

import SwiftUI

struct ContentView: View {
    // Controller with database integration
    @StateObject private var audioPlayer = IRAudioPlayer()
    @StateObject private var controller: ACController
    
    init() {
        let player = IRAudioPlayer()
        let initialBrand = ACDatabase.shared.panasonic
        _audioPlayer = StateObject(wrappedValue: player)
        _controller = StateObject(wrappedValue: ACController(brand: initialBrand, audioPlayer: player))
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    
                    // BRAND SELECTION
                    brandSelectionSection
                    
                    // AUDIO STATUS
                    audioStatusSection
                    
                    // POWER SECTION
                    powerSection
                    
                    if controller.state.power {
                        Divider()
                        
                        // MODE SELECTION
                        modeSection
                        
                        Divider()
                        
                        // TEMPERATURE CONTROL
                        temperatureSection
                        
                        Divider()
                        
                        // FAN SPEED
                        fanSpeedSection
                        
                        Divider()
                        
                        // ADDITIONAL FEATURES (Swing, Turbo, Quiet)
                        additionalFeaturesSection
                        
                        Divider()
                        
                        // QUICK PRESETS
                        presetsSection
                    }
                    
                    Divider()
                    
                    // ADVANCED SETTINGS (always visible)
                    advancedSettingsSection
                }
                .padding()
            }
            .navigationTitle(controller.currentBrand.name)
            .background(Color(.systemGroupedBackground))
        }
    }
    
    // MARK: - Brand Selection Section
    
    private var brandSelectionSection: some View {
        VStack(spacing: 12) {
            Text("Select Brand")
                .font(.headline)
                .foregroundColor(.secondary)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(ACDatabase.shared.allBrands, id: \.id) { brand in
                        BrandCard(
                            brand: brand,
                            isSelected: controller.currentBrand.id == brand.id
                        ) {
                            withAnimation(.spring(response: 0.3)) {
                                controller.switchBrand(brand)
                            }
                        }
                    }
                }
                .padding(.horizontal, 4)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
    }
    
    // MARK: - Audio Status Section
    
    private var audioStatusSection: some View {
        VStack(spacing: 8) {
            HStack {
                Image(systemName: "speaker.wave.2.fill")
                    .foregroundColor(.blue)
                Text(audioPlayer.audioRoute)
                    .font(.subheadline)
                    .foregroundColor(.primary)
            }
            
            Text(audioPlayer.status)
                .font(.caption)
                .foregroundColor(.secondary)
            
            HStack(spacing: 16) {
                Label("\(audioPlayer.carrierFrequency / 1000)kHz", systemImage: "waveform")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                
                Label(audioPlayer.useSquareWave ? "Square" : "Sine", systemImage: "waveform.path")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color.blue.opacity(0.1))
        .cornerRadius(12)
    }
    
    // MARK: - Power Section
    
    private var powerSection: some View {
        VStack(spacing: 16) {
            Text("Power")
                .font(.headline)
                .foregroundColor(.secondary)
            
            HStack(spacing: 16) {
                // ON Button
                Button {
                    withAnimation(.spring(response: 0.3)) {
                        controller.setPower(true)
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "power")
                            .font(.title2)
                        Text("ON")
                            .font(.title3)
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 80)
                    .background(
                        LinearGradient(
                            colors: controller.state.power ? [.green, .green.opacity(0.8)] : [.gray.opacity(0.3), .gray.opacity(0.2)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .foregroundColor(.white)
                    .cornerRadius(16)
                    .shadow(color: controller.state.power ? .green.opacity(0.3) : .clear, radius: 8, x: 0, y: 4)
                }
                
                // OFF Button
                Button {
                    withAnimation(.spring(response: 0.3)) {
                        controller.setPower(false)
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "power")
                            .font(.title2)
                        Text("OFF")
                            .font(.title3)
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 80)
                    .background(
                        LinearGradient(
                            colors: !controller.state.power ? [.red, .red.opacity(0.8)] : [.gray.opacity(0.3), .gray.opacity(0.2)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .foregroundColor(.white)
                    .cornerRadius(16)
                    .shadow(color: !controller.state.power ? .red.opacity(0.3) : .clear, radius: 8, x: 0, y: 4)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
    }
    
    // MARK: - Mode Section
    
    private var modeSection: some View {
        VStack(spacing: 16) {
            Text("Mode")
                .font(.headline)
                .foregroundColor(.secondary)
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(controller.currentBrand.supportedModes, id: \.self) { mode in
                    ModeButton(
                        mode: mode,
                        icon: modeIcon(for: mode),
                        color: modeColor(for: mode),
                        isSelected: controller.state.mode == mode
                    ) {
                        withAnimation(.spring(response: 0.3)) {
                            controller.setMode(mode)
                        }
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
    }
    
    private func modeIcon(for mode: ACMode) -> String {
        switch mode {
        case .cool: return "snowflake"
        case .heat: return "flame.fill"
        case .fan: return "fan.fill"
        case .dry: return "drop.fill"
        case .auto: return "circle.hexagongrid.fill"
        }
    }
    
    private func modeColor(for mode: ACMode) -> Color {
        switch mode {
        case .cool: return .blue
        case .heat: return .orange
        case .fan: return .green
        case .dry: return .purple
        case .auto: return .gray
        }
    }
    
    // MARK: - Temperature Section
    
    private var temperatureSection: some View {
        VStack(spacing: 16) {
            Text("Temperature")
                .font(.headline)
                .foregroundColor(.secondary)
            
            HStack(spacing: 24) {
                // Minus Button
                Button {
                    withAnimation(.spring(response: 0.2)) {
                        controller.temperatureDown()
                    }
                } label: {
                    Image(systemName: "minus.circle.fill")
                        .font(.system(size: 50))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.blue, .cyan],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
                .disabled(controller.state.temperature <= controller.currentBrand.temperatureRange.lowerBound)
                .opacity(controller.state.temperature <= controller.currentBrand.temperatureRange.lowerBound ? 0.3 : 1.0)
                
                // Temperature Display
                VStack(spacing: 4) {
                    Text("\(controller.state.temperature)")
                        .font(.system(size: 72, weight: .bold, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.primary, .primary.opacity(0.7)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    Text("°C")
                        .font(.title)
                        .foregroundColor(.secondary)
                }
                .frame(minWidth: 140)
                
                // Plus Button
                Button {
                    withAnimation(.spring(response: 0.2)) {
                        controller.temperatureUp()
                    }
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 50))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.red, .orange],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
                .disabled(controller.state.temperature >= controller.currentBrand.temperatureRange.upperBound)
                .opacity(controller.state.temperature >= controller.currentBrand.temperatureRange.upperBound ? 0.3 : 1.0)
            }
            
            Text("Range: \(controller.currentBrand.temperatureRange.lowerBound)°C - \(controller.currentBrand.temperatureRange.upperBound)°C")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
    }
    
    // MARK: - Fan Speed Section
    
    private var fanSpeedSection: some View {
        VStack(spacing: 16) {
            Text("Fan Speed")
                .font(.headline)
                .foregroundColor(.secondary)
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(controller.currentBrand.supportedFanSpeeds) { speed in
                    FanSpeedButton(
                        speed: speed,
                        isSelected: controller.state.fanSpeed == speed
                    ) {
                        withAnimation(.spring(response: 0.3)) {
                            controller.setFanSpeed(speed)
                        }
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
    }
    
    // MARK: - Additional Features Section
    
    private var additionalFeaturesSection: some View {
        VStack(spacing: 16) {
            Text("Additional Features")
                .font(.headline)
                .foregroundColor(.secondary)
            
            VStack(spacing: 12) {
                // Swing Control
                if controller.currentBrand.hasSwing {
                    FeatureToggle(
                        icon: "arrow.up.arrow.down",
                        title: "Swing",
                        subtitle: "Vertical air direction",
                        isOn: controller.state.swing,
                        color: .cyan
                    ) {
                        withAnimation(.spring(response: 0.3)) {
                            controller.setSwing(!controller.state.swing)
                        }
                    }
                }
                
                // Turbo Mode
                if controller.currentBrand.hasTurbo {
                    FeatureToggle(
                        icon: "bolt.fill",
                        title: "Turbo",
                        subtitle: "Maximum cooling/heating",
                        isOn: controller.state.turbo,
                        color: .yellow
                    ) {
                        withAnimation(.spring(response: 0.3)) {
                            controller.state.turbo.toggle()
                            if controller.state.power {
                                // Re-send command with turbo enabled/disabled
                                // This will be handled by the encoder
                            }
                        }
                    }
                }
                
                // Quiet Mode
                if controller.currentBrand.hasQuiet {
                    FeatureToggle(
                        icon: "moon.zzz.fill",
                        title: "Quiet",
                        subtitle: "Silent operation",
                        isOn: controller.state.quiet,
                        color: .indigo
                    ) {
                        withAnimation(.spring(response: 0.3)) {
                            controller.state.quiet.toggle()
                            if controller.state.power {
                                // Re-send command with quiet enabled/disabled
                                // This will be handled by the encoder
                            }
                        }
                    }
                }
                
                // Display Light
                FeatureToggle(
                    icon: "lightbulb.fill",
                    title: "Display Light",
                    subtitle: "LED screen brightness",
                    isOn: controller.state.light,
                    color: .orange
                ) {
                    withAnimation(.spring(response: 0.3)) {
                        controller.state.light.toggle()
                        if controller.state.power {
                            // Re-send command with light setting
                            // This will be handled by the encoder
                        }
                    }
                }
                
                // Sleep Mode
                FeatureToggle(
                    icon: "bed.double.fill",
                    title: "Sleep Mode",
                    subtitle: "Energy saving overnight",
                    isOn: controller.state.sleep,
                    color: .purple
                ) {
                    withAnimation(.spring(response: 0.3)) {
                        controller.state.sleep.toggle()
                        if controller.state.power {
                            // Re-send command with sleep mode
                            // This will be handled by the encoder
                        }
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
    }
    
    // MARK: - Presets Section
    
    private var presetsSection: some View {
        VStack(spacing: 16) {
            Text("Quick Presets")
                .font(.headline)
                .foregroundColor(.secondary)
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                PresetButton(
                    icon: "snowflake",
                    title: "Cool 24°C",
                    subtitle: "Perfect comfort",
                    color: .blue
                ) {
                    withAnimation(.spring(response: 0.3)) {
                        controller.applyCoolPreset()
                    }
                }
                
                PresetButton(
                    icon: "flame.fill",
                    title: "Heat 26°C",
                    subtitle: "Warm & cozy",
                    color: .orange
                ) {
                    withAnimation(.spring(response: 0.3)) {
                        controller.applyHeatPreset()
                    }
                }
                
                PresetButton(
                    icon: "drop.fill",
                    title: "Dry Mode",
                    subtitle: "Dehumidify",
                    color: .purple
                ) {
                    withAnimation(.spring(response: 0.3)) {
                        controller.applyDryPreset()
                    }
                }
                
                PresetButton(
                    icon: "moon.stars.fill",
                    title: "Sleep Mode",
                    subtitle: "Quiet & cool",
                    color: .indigo
                ) {
                    withAnimation(.spring(response: 0.3)) {
                        controller.applySleepPreset()
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
    }
    
    // MARK: - Advanced Settings Section
    
    private var advancedSettingsSection: some View {
        VStack(spacing: 16) {
            HStack {
                Image(systemName: "gearshape.fill")
                    .foregroundColor(.blue)
                Text("Advanced Settings")
                    .font(.headline)
                Spacer()
            }
            
            // Carrier Frequency
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "waveform")
                        .foregroundColor(.orange)
                        .frame(width: 24)
                    Text("Carrier Frequency")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    Spacer()
                    Text("\(audioPlayer.carrierFrequency / 1000).\(audioPlayer.carrierFrequency % 1000 / 100) kHz")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                HStack(spacing: 12) {
                    ForEach([36700, 38000, 40000, 56000], id: \.self) { frequency in
                        Button {
                            audioPlayer.carrierFrequency = frequency
                        } label: {
                            VStack(spacing: 4) {
                                Text("\(frequency / 1000)")
                                    .font(.headline)
                                Text("kHz")
                                    .font(.caption2)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(
                                audioPlayer.carrierFrequency == frequency ?
                                Color.orange.opacity(0.2) :
                                Color.gray.opacity(0.1)
                            )
                            .foregroundColor(
                                audioPlayer.carrierFrequency == frequency ?
                                .orange :
                                .primary
                            )
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(
                                        audioPlayer.carrierFrequency == frequency ?
                                        Color.orange :
                                        Color.clear,
                                        lineWidth: 2
                                    )
                            )
                        }
                    }
                }
                
                Text("Most AC remotes use 38kHz. Try 36.7kHz for Panasonic.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding()
            .background(Color.orange.opacity(0.05))
            .cornerRadius(12)
            
            // Waveform Type
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "waveform.path")
                        .foregroundColor(.purple)
                        .frame(width: 24)
                    Text("Waveform Type")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    Spacer()
                }
                
                HStack(spacing: 12) {
                    Button {
                        audioPlayer.useSquareWave = true
                    } label: {
                        VStack(spacing: 8) {
                            Image(systemName: "square.fill")
                                .font(.title2)
                            Text("Square Wave")
                                .font(.caption)
                                .fontWeight(.medium)
                            Text("Recommended")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 80)
                        .background(
                            Group {
                                if audioPlayer.useSquareWave {
                                    LinearGradient(
                                        colors: [.purple, .purple.opacity(0.7)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                } else {
                                    LinearGradient(
                                        colors: [Color.gray.opacity(0.1), Color.gray.opacity(0.1)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                }
                            }
                        )
                        .foregroundColor(audioPlayer.useSquareWave ? .white : .primary)
                        .cornerRadius(12)
                        .shadow(
                            color: audioPlayer.useSquareWave ? .purple.opacity(0.3) : .clear,
                            radius: 6,
                            x: 0,
                            y: 3
                        )
                    }
                    
                    Button {
                        audioPlayer.useSquareWave = false
                    } label: {
                        VStack(spacing: 8) {
                            Image(systemName: "waveform")
                                .font(.title2)
                            Text("Sine Wave")
                                .font(.caption)
                                .fontWeight(.medium)
                            Text("Smoother")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 80)
                        .background(
                            Group {
                                if !audioPlayer.useSquareWave {
                                    LinearGradient(
                                        colors: [.purple, .purple.opacity(0.7)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                } else {
                                    LinearGradient(
                                        colors: [Color.gray.opacity(0.1), Color.gray.opacity(0.1)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                }
                            }
                        )
                        .foregroundColor(!audioPlayer.useSquareWave ? .white : .primary)
                        .cornerRadius(12)
                        .shadow(
                            color: !audioPlayer.useSquareWave ? .purple.opacity(0.3) : .clear,
                            radius: 6,
                            x: 0,
                            y: 3
                        )
                    }
                }
                
                Text(audioPlayer.useSquareWave ?
                    "Square waves have sharp transitions, often better for IR transmission." :
                    "Sine waves are smooth and continuous, may work for some devices."
                )
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding()
            .background(Color.purple.opacity(0.05))
            .cornerRadius(12)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
    }
}

// MARK: - Custom UI Components

struct BrandCard: View {
    let brand: ACBrand
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(brand.name)
                .font(.subheadline)
                .fontWeight(isSelected ? .semibold : .regular)
                .frame(minWidth: 80)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(
                    Group {
                        if isSelected {
                            LinearGradient(
                                colors: [.blue.opacity(0.2), .blue.opacity(0.1)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        } else {
                            LinearGradient(
                                colors: [Color.gray.opacity(0.1), Color.gray.opacity(0.1)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        }
                    }
                )
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 2)
                )
        }
    }
}

struct ModeButton: View {
    let mode: ACMode
    let icon: String
    let color: Color
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title2)
                Text(mode.rawValue)
                    .font(.caption)
                    .fontWeight(.medium)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 80)
            .background(
                LinearGradient(
                    colors: isSelected ? [color, color.opacity(0.7)] : [Color.gray.opacity(0.15), Color.gray.opacity(0.1)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .foregroundColor(isSelected ? .white : .primary)
            .cornerRadius(12)
            .shadow(color: isSelected ? color.opacity(0.3) : .clear, radius: 6, x: 0, y: 3)
        }
    }
}

struct FanSpeedButton: View {
    let speed: FanSpeed
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: fanIcon)
                    .font(.title3)
                Text(speed.rawValue)
                    .font(.caption)
                    .fontWeight(.medium)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 70)
            .background(
                isSelected ?
                LinearGradient(
                    colors: [.blue, .blue.opacity(0.7)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ) :
                LinearGradient(
                    colors: [Color.gray.opacity(0.15), Color.gray.opacity(0.1)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .foregroundColor(isSelected ? .white : .primary)
            .cornerRadius(12)
            .shadow(color: isSelected ? .blue.opacity(0.3) : .clear, radius: 6, x: 0, y: 3)
        }
    }
    
    var fanIcon: String {
        switch speed {
        case .auto: return "fan.badge.automatic"
        case .low: return "fan"
        case .medium: return "fan.fill"
        case .high: return "tornado"
        }
    }
}

struct PresetButton: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title)
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Text(subtitle)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 100)
            .background(
                LinearGradient(
                    colors: [color.opacity(0.2), color.opacity(0.1)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .foregroundColor(color)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(color.opacity(0.3), lineWidth: 1)
            )
        }
    }
}

struct FeatureToggle: View {
    let icon: String
    let title: String
    let subtitle: String
    let isOn: Bool
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                // Icon
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(isOn ? color : .gray)
                    .frame(width: 40, height: 40)
                    .background(
                        Circle()
                            .fill(isOn ? color.opacity(0.15) : Color.gray.opacity(0.1))
                    )
                
                // Text
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Toggle indicator
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(isOn ? color : Color.gray.opacity(0.3))
                        .frame(width: 51, height: 31)
                    
                    Circle()
                        .fill(.white)
                        .frame(width: 27, height: 27)
                        .offset(x: isOn ? 10 : -10)
                        .shadow(color: .black.opacity(0.15), radius: 2, x: 0, y: 1)
                }
            }
            .padding()
            .background(Color.gray.opacity(0.05))
            .cornerRadius(12)
        }
    }
}

#Preview {
    ContentView()
}
