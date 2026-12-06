import SwiftUI

@available(iOS 17.2, *)
@main
struct SpatialSCANIOBenchApp: App {
    @StateObject private var model: IOBenchViewModel

    init() {
        let controller: any IOBenchControlling = MetaDATBootstrap.configureAtLaunch()
            ? MetaDATIOBenchAdapter()
            : UnavailableIOBenchController(failureCode: .configurationFailed)
        _model = StateObject(wrappedValue: IOBenchViewModel(controller: controller))
    }

    var body: some Scene {
        WindowGroup {
            IOBenchHomeView(model: model)
                .onOpenURL { url in
                    // Keep unrelated deep links out of the DAT callback path.
                    guard MetaDATCallback.isMetaWearablesAction(url) else { return }
                    model.handleOpenURL(url)
                }
        }
    }
}
