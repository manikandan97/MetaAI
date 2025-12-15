//
//  MetaAIApp.swift
//  MetaAI
//
//  Created by ManikandanSureshbau on 12/15/25.
//

import SwiftUI
import MWDATCore // Import this!

@main
struct MetaAIApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                // 👇 THIS BLOCK IS MISSING OR BROKEN
                .onOpenURL { url in
                    print("Received Callback URL: \(url)") // Debug print
                    
                    Task {
                        do {
                            // Tell the SDK: "Hey, we are back! Here is the URL."
                            _ = try await Wearables.shared.handleUrl(url)
                            print("SDK successfully handled the URL")
                        } catch {
                            print("SDK failed to handle URL: \(error)")
                        }
                    }
                }
        }
    }
}
