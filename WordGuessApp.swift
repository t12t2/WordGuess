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
                    if url.scheme?.lowercased() == "wordguess" {
                        urlRouter.handle(url)
                    } else {
                        _ = analytics.handlePreviewURL(url)
                    }
                }
                .alert("URL Navigation", isPresented: $urlRouter.showAlert) {
                    Button("OK") { urlRouter.clearRoute() }
                } message: {
                    Text(urlRouter.alertMessage)
                }
        }
    }
}
