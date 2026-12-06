import SwiftUI

struct DockKnowledgeBody: View {
    let model: DockHostedModel

    var body: some View {
        if model.isActive[.knowledge, default: false] {
            KnowledgePanelView()
        } else {
            EmptyView()
        }
    }
}
