import SwiftUI
import WidgetKit

/// 脚本库：列出用户已保存的 JSX 脚本，支持新建 / 重命名 / 复制 / 删除，
/// 点击进入 `ScriptEditorView` 编辑。首次进入会自动播种示例脚本。
struct ScriptLibraryView: View {
    @State private var scripts: [ScriptModel] = []
    @State private var searchText: String = ""

    @State private var showCreateAlert = false
    @State private var newScriptName: String = ""

    @State private var renamingScript: ScriptModel?
    @State private var renameText: String = ""

    private var filtered: [ScriptModel] {
        guard !searchText.isEmpty else { return scripts }
        let q = searchText.lowercased()
        return scripts.filter { $0.name.lowercased().contains(q) }
    }

    var body: some View {
        List {
            if filtered.isEmpty {
                emptyState
            } else {
                ForEach(filtered, id: \.name) { script in
                    NavigationLink {
                        ScriptEditorView(scriptName: script.name)
                    } label: {
                        ScriptRow(script: script)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            delete(script)
                        } label: {
                            Label("删除", systemImage: "trash")
                        }
                    }
                    .swipeActions(edge: .leading) {
                        Button {
                            duplicate(script)
                        } label: {
                            Label("复制", systemImage: "doc.on.doc")
                        }
                        .tint(.blue)
                    }
                    .contextMenu {
                        Button { rename(script) } label: { Label("重命名", systemImage: "pencil") }
                        Button { duplicate(script) } label: { Label("复制", systemImage: "doc.on.doc") }
                        Button(role: .destructive) { delete(script) } label: { Label("删除", systemImage: "trash") }
                    }
                }
            }
        }
        .navigationTitle("脚本工坊")
        .searchable(text: $searchText, prompt: "搜索脚本")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button { newScriptName = ""; showCreateAlert = true } label: { Label("新建脚本", systemImage: "plus") }
                } label: {
                    Image(systemName: "plus.circle.fill")
                }
            }
        }
        .onAppear { refresh() }
        .alert("新建脚本", isPresented: $showCreateAlert) {
            TextField("脚本名称", text: $newScriptName)
            Button("取消", role: .cancel) { }
            Button("创建") { createNew() }
        } message: {
            Text("将以默认模板创建一个新脚本，可在编辑器中修改。")
        }
        .alert("重命名", isPresented: Binding(
            get: { renamingScript != nil },
            set: { if !$0 { renamingScript = nil } }
        )) {
            TextField("新名称", text: $renameText)
            Button("取消", role: .cancel) { renamingScript = nil }
            Button("确定") { confirmRename() }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "curlybraces")
                .font(.system(size: 40, weight: .semibold))
                .foregroundColor(.accentColor)
            Text("还没有脚本")
                .font(.headline)
            Text("点击右上角「+」新建一个脚本，用 JavaScript 描述你想要的小组件界面。")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
        .listRowBackground(Color.clear)
    }

    // MARK: - Actions
    private func refresh() {
        ScriptWidgetStore.ensureDefaultScripts()
        scripts = ScriptWidgetStore.listScripts()
    }

    private func createNew() {
        let name = newScriptName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        let (ok, _) = ScriptWidgetStore.create(name: name, content: ScriptWidgetStore.defaultTemplate())
        if ok { refresh() }
    }

    private func delete(_ script: ScriptModel) {
        ScriptWidgetStore.delete(name: script.name)
        refresh()
    }

    private func duplicate(_ script: ScriptModel) {
        _ = ScriptWidgetStore.duplicate(name: script.name)
        refresh()
    }

    private func rename(_ script: ScriptModel) {
        renamingScript = script
        renameText = script.name
    }

    private func confirmRename() {
        guard let script = renamingScript else { return }
        let newName = renameText.trimmingCharacters(in: .whitespaces)
        guard !newName.isEmpty, newName != script.name else {
            renamingScript = nil
            return
        }
        _ = ScriptWidgetStore.rename(old: script.name, new: newName)
        renamingScript = nil
        refresh()
    }
}

private struct ScriptRow: View {
    let script: ScriptModel

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(LinearGradient(colors: [.blue, .purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                Image(systemName: "curlybraces")
                    .font(.headline)
                    .foregroundColor(.white)
            }
            .frame(width: 44, height: 44)

            VStack(alignment: .leading, spacing: 3) {
                Text(script.name)
                    .font(.body.weight(.semibold))
                Text(script.summary ?? "JSX 脚本")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 4)
    }
}

/// 首页「组件」标签下方的脚本工坊入口卡片。
struct ScriptWorkshopEntryCard: View {
    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(LinearGradient(colors: [Color(red: 0.04, green: 0.51, blue: 1.0), Color(red: 0.55, green: 0.35, blue: 0.97)], startPoint: .topLeading, endPoint: .bottomTrailing))
                Image(systemName: "curlybraces")
                    .font(.title2.weight(.bold))
                    .foregroundColor(.white)
            }
            .frame(width: 52, height: 52)

            VStack(alignment: .leading, spacing: 3) {
                Text("脚本工坊")
                    .font(.headline)
                Text("用 JavaScript 自定义你的小组件界面")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundColor(.secondary)
        }
        .padding(14)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.primary.opacity(0.06), lineWidth: 1))
    }
}
