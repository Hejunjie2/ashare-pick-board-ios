import SwiftUI

final class BoardModel: ObservableObject {
    @Published var offline = false
    @Published var isLoading = true
    var reloadRemote: (() -> Void)?

    func retry() {
        reloadRemote?()
    }

    func handleForeground() {
        if offline { reloadRemote?() }
    }
}
