import SwiftUI
import SpriteKit

struct ContentView: View {
    @StateObject private var viewModel = GameViewModel()
    @State private var scene: BattleScene?

    var body: some View {
        ZStack {
            if viewModel.isInBattle {
                if let battleScene = scene {
                    SpriteView(scene: battleScene)
                        .ignoresSafeArea()
                    BattleHUDView(vm: viewModel)
                }
            } else {
                TitleMenuView(viewModel: viewModel)
            }
        }
        .statusBarHidden(true)
        .onAppear {
            if scene == nil {
                let s = BattleScene(size: CGSize(width: 960, height: 540))
                s.scaleMode = .aspectFill
                s.viewModel = viewModel
                scene = s
                viewModel.runDemoSequenceIfRequested()
            }
        }
    }
}
