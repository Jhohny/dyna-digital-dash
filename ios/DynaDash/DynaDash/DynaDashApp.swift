import SwiftUI

@main
struct DynaDashApp: App {
    @StateObject private var ble = BLEManager()
    @StateObject private var logger = DashLogger()
    @StateObject private var location = LocationProvider()

    var body: some Scene {
        WindowGroup {
            DashView()
                .environmentObject(ble)
                .environmentObject(logger)
                .environmentObject(location)
                .preferredColorScheme(.dark)
                .onAppear {
                    ble.onPacket = { [weak logger, weak location] t in
                        logger?.log(t, location: location?.last)
                    }
                }
        }
    }
}
