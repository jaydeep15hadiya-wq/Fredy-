import SwiftUI
import SwiftData

import SwiftUI

@main
struct FredyApp: App {
    @State private var isLoading = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                if isLoading {
                    LoadingScreenView()
                        .transition(.opacity)
                } else {
                    FredyIntroView() // This is your main dashboard
                        .transition(.opacity)
                }
            }
            .onAppear {
                // Start the J.A.R.V.I.S. voice sequence
                FredyVoice.say("System boot sequence initiated.")

                // Wait for loading to finish
                DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) {
                    withAnimation(.easeInOut(duration: 1.0)) {
                        self.isLoading = false
                    }
                    
                    // Welcome message once dashboard is visible
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        FredyVoice.say("Welcome back, Sir. All systems are now Activated.")
                    }
                }
            }
        }
    }
}
