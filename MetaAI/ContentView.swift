//
//  ContentView.swift
//  MetaAI
//
//  Created by ManikandanSureshbau on 12/15/25.
//

import SwiftUI
import MWDATCore
import MWDATCamera

struct CameraView: View {
    let deviceId: String
    
    @State private var currentFrame: UIImage?
    @State private var status = "Initializing..."
    
    // We need to hold a reference to the session so it doesn't get destroyed
    @State private var session: StreamSession?

    var body: some View {
        VStack {
            if let image = currentFrame {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(height: 400)
                    .cornerRadius(12)
            } else {
                Rectangle()
                    .fill(Color.gray.opacity(0.3))
                    .frame(height: 300)
                    .overlay(Text(status).foregroundColor(.white))
            }
        }
        .onAppear {
            startSession()
        }
        .onDisappear {
            stopSession()
        }
    }

    func startSession() {
            // 1. Create a Task to handle the background work
            Task {
                print("🚀 Starting Camera Session...")
                
                // UI updates should happen on the Main Actor
                await MainActor.run { status = "Configuring Session..." }
                
                do {
                    let deviceSelector = AutoDeviceSelector(wearables: Wearables.shared)
                    
                    let config = StreamSessionConfig(
                        videoCodec: .raw,
                        resolution: .medium,
                        frameRate: 15
                    )
                    
                    let newSession = StreamSession(
                        streamSessionConfig: config,
                        deviceSelector: deviceSelector
                    )
                    
                    // 2. IMPORTANT: Save the session to @State *before* starting
                    // We use MainActor.run because 'session' is a UI State variable
                    await MainActor.run {
                        self.session = newSession
                    }
                    
                    _ = newSession.videoFramePublisher.listen { frame in
                        if let image = frame.makeUIImage() {
                            DispatchQueue.main.async {
                                self.currentFrame = image
                                self.status = "Live"
                            }
                        }
                    }
                    
                    // 3. Now we can call 'await start()' safely inside the Task
                    print("Waiting for stream to start...")
                    try await newSession.start()
                    
                } catch {
                    print("❌ Session Error: \(error)")
                    await MainActor.run {
                        status = "Error: \(error.localizedDescription)"
                    }
                }
            }
        }
    
    func stopSession() {
        Task {
            print("🛑 Stopping Session")
                    
                    // 2. Wait for the session to close cleanly
                    // We use 'try?' so the app doesn't crash if it's already stopped
                    try? await session?.stop()
                    
                    // 3. Clear the variable on the Main Thread (UI update)
                    await MainActor.run {
                        self.session = nil
                        self.status = "Stopped"
                    }
        }
    }
}

struct ContentView: View {
    @State private var status = "Disconnected"
        @State private var connectedDeviceId: String? // 👈 Store the ID here

        var body: some View {
            VStack(spacing: 20) {
                
                // If we have an ID, show the Camera. Otherwise show the Connect button.
                if let deviceId = connectedDeviceId {
                    Text("Connected!")
                        .foregroundColor(.green)
                    
                    // 👇 This is where we show the video
                    CameraView(deviceId: deviceId)
                    
                } else {
                    Text(status)
                    Button("Connect to Glasses") {
                        startConnection()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .onAppear {
                configureSDK()
            }
        }
    
    func configureSDK() {
        do {
            // 1. Initialize the SDK
            try Wearables.configure()
            print("SDK Configured")
        } catch {
            print("Failed to configure SDK: \(error)")
        }
    }
    
    func startConnection() {
        Task {
            do {
                status = "Opening Meta View App..."
                try Wearables.shared.startRegistration()
                
                for await devices in Wearables.shared.devicesStream() {
                    if let id = devices.first {
                        connectedDeviceId = id
                        print("✅ Connection Success: \(id)")
                    }
                }
            } catch {
                status = "Error: \(error.localizedDescription)"
                print("Error: \(error.localizedDescription)")
            }
        }
    }
}

#Preview {
    ContentView()
}
