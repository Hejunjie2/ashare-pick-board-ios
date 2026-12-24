import SwiftUI

@main
struct XuanGuApp: App {
    @StateObject private var model = BoardModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            BoardView(model: model)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { model.handleForeground() }
        }
    }
}
