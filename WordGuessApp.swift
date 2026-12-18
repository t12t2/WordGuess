import SwiftUI

@main
struct WordGuessApp: App {
    @StateObject private var analytics = AnalyticsManager()
    @StateObject private var urlRouter = URLRouter()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(analytics)
                .environmentObject(urlRouter)
                .onOpenURL { url in
                    #if DEBUG
                    print("📱 App received URL with scheme: \(url.scheme ?? "none")")
                    #endif
                    
                    let urlScheme = url.scheme?.lowercased() ?? ""
                    
                    if urlScheme == "wordguess" {
                        _ = urlRouter.handle(url)
                        return
                    }
                    
                    #if DEBUG
                    // Allow Amplitude preview URLs only in DEBUG builds and only for configured schemes
                    if analytics.canHandlePreviewURL(url) {
                        _ = analytics.handlePreviewURL(url)
                    }
                    #endif
                }
                .alert("URL Navigation", isPresented: $urlRouter.showAlert) {
                    Button("OK") {
                        urlRouter.clearRoute()
                    }
                } message: {
                    Text(urlRouter.alertMessage)
                }
                .onAppear {
                    // Reset userId to null on each app open
                    analytics.setUserId(nil)
                    
                    #if DEBUG
                    // Print URL testing instructions on app launch in debug builds only
                    URLRouter.printTestingInstructions()
                    #endif
                }
        }
    }
}

