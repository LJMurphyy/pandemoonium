import SwiftUI

/// PandeMOOnium controller: the phone page from server/public in a full-screen web view,
/// plus native haptics (the page calls window.webkit.messageHandlers.haptic).
@main
struct PandeMOOniumApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .onAppear { UIApplication.shared.isIdleTimerDisabled = true } // no screen sleep mid-round
        }
    }
}
