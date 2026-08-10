import SwiftUI

/// Lists every registered template and lets the user open it in the host view,
/// which mirrors the on-widget experience and can drive the same shared state.
struct GalleryView: View {
    var body: some View {
        NavigationStack {
            List {
                ForEach(TemplateRegistry.shared.allTemplates) { template in
                    NavigationLink {
                        GameHostView(kind: template.kind)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(template.displayName)
                                .font(.headline)
                                .foregroundStyle(template.accentColor)
                            Text(template.description)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("WigPlay 组件库")
        }
    }
}
