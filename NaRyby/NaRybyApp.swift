import SwiftUI

@main
struct NaRybyApp: App {
    @StateObject private var spots = SpotStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(spots)
        }
    }
}
