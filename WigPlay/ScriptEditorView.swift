import SwiftUI
import WidgetKit

/// JSX 脚本编辑器：左侧编辑代码，右侧实时预览渲染结果。
///
/// 预览通过运行时执行 JSX，把生成的元素树用
/// `ScriptWidgetElementView` 渲染出来——和桌面小组件用的是同一套渲染管线，
/// 因此「所见即所得」。
struct ScriptEditorView: View {
    let scriptName: String

    @State private var code: String = ""
    @State private var lastRunCode: String = ""
    @State private var segment: EditorSegment = .code
    @State private var previewFamily: PreviewFamily = .small
    @State private var showReference = false
    @State private var saveResult: String?
    @State private var showSavedToast = false

    private enum EditorSegment: String, CaseIterable, Identifiable {
        case code, preview
        var id: String { rawValue }
        var label: String { self == .code ? "代码" : "预览" }
        var icon: String { self == .code ? "chevron.left.forwardslash.chevron.right" : "play.fill" }
    }

    private enum PreviewFamily: String, CaseIterable, Identifiable {
        case small, medium, large
        var id: String { rawValue }
        var widgetFamily: WidgetFamily {
            switch self {
            case .small: return .systemSmall
            case .medium: return .systemMedium
            case .large: return .systemLarge
            }
        }
        var size: CGSize {
            switch self {
            case .small: return CGSize(width: 160, height: 160)
            case .medium: return CGSize(width: 340, height: 160)
            case .large: return CGSize(width: 340, height: 360)
            }
        }
        var label: String {
            switch self {
            case .small: return "小"
            case .medium: return "中"
            case .large: return "大"
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            segmentPicker

            if segment == .code {
                codeEditor
            } else {
                previewPanel
            }
        }
        .navigationTitle(scriptName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                Button { showReference = true } label: {
                    Image(systemName: "book")
                }
                if segment == .code {
                    Button { runPreview() } label: {
                        Label("运行", systemImage: "play.fill")
                    }
                }
                Button { save() } label: {
                    Label("保存", systemImage: "tray.and.arrow.down.fill")
                }
            }
        }
        .onAppear { load() }
        .alert("已保存", isPresented: $showSavedToast) {
            Button("好") { }
        } message: {
            Text(saveResult ?? "脚本已保存到小组件可读取的共享目录。")
        }
        .sheet(isPresented: $showReference) {
            ScriptReferenceView()
        }
    }

    // MARK: - Code
    private var segmentPicker: some View {
        Picker("", selection: $segment) {
            ForEach(EditorSegment.allCases) { seg in
                Label(seg.label, systemImage: seg.icon).tag(seg)
            }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private var codeEditor: some View {
        TextEditor(text: $code)
            .font(.system(.body, design: .monospaced))
            .autocorrectionDisabled(true)
            .textInputAutocapitalization(.never)
            .scrollContentBackground(.hidden)
            .background(Color(.systemBackground))
            .overlay(alignment: .bottom) {
                if !lastRunCode.isEmpty && segment == .code {
                    Text("上次预览代码可能与当前不一致，切换到「预览」可重新运行")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .padding(.bottom, 6)
                        .opacity(code != lastRunCode ? 1 : 0)
                }
            }
            .padding(.horizontal, 8)
    }

    // MARK: - Preview
    private var previewPanel: some View {
        VStack(spacing: 12) {
            Picker("尺寸", selection: $previewFamily) {
                ForEach(PreviewFamily.allCases) { f in
                    Text(f.label).tag(f)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 200)

            ScrollView {
                WigPlayScriptPreviewRunner(jsx: lastRunCode, widgetFamily: previewFamily.widgetFamily)
                    .id("\(previewFamily.rawValue)-\(lastRunCode.count)")
                    .frame(width: previewFamily.size.width, height: previewFamily.size.height)
                    .clipShape(RoundedRectangle(cornerRadius: 22))
                    .shadow(color: .black.opacity(0.12), radius: 8, y: 4)
                    .padding(.top, 8)
            }
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Actions
    private func load() {
        if code.isEmpty {
            let (content, _) = ScriptWidgetStore.getPackage(scriptName).readMainFile()
            code = content ?? ScriptWidgetStore.defaultTemplate()
            lastRunCode = code
        }
    }

    private func runPreview() {
        lastRunCode = code
        segment = .preview
    }

    private func save() {
        let (ok, message) = ScriptWidgetStore.save(name: scriptName, content: code)
        saveResult = ok ? nil : (message.isEmpty ? "保存失败" : message)
        showSavedToast = true
    }
}

/// 静态 API / 组件速查表，帮助用户记忆可用标签。
struct ScriptReferenceView: View {
    @Environment(\.dismiss) private var dismiss

    private let sections: [(title: String, icon: String, items: [String])] = [
        ("布局组件", "square.stack.3d.up.fill", ["vstack - 垂直排列", "hstack - 水平排列", "zstack - 层叠", "hgrid / vgrid - 网格", "spacer - 弹性留白", "divider - 分隔线"]),
        ("内容组件", "text.alignleft", ["text - 文本", "date - 日期", "image - 图片", "icon - 系统图标", "label - 图标+文字", "link - 可点击链接"]),
        ("形状组件", "circle.dashed", ["rect - 矩形", "roundedrect - 圆角矩形", "circle - 圆形", "ellipse - 椭圆", "capsule - 胶囊", "line - 线条"]),
        ("数据组件", "chart.bar.fill", ["gauge - 仪表", "chart - 图表", "progress - 进度", "ring - 环形进度", "stat - 统计", "badge - 徽标", "chip - 标签"]),
        ("交互组件", "hand.tap.fill", ["button - 按钮（触发脚本函数）", "toggle - 开关"]),
        ("内置 API", "gearshape.fill", ["$device - 设备信息", "$storage - 本地存储", "$file - 文件读写", "$fetch - 网络请求", "$system - 系统服务", "$widget - 组件信息", "console.log() - 日志"]),
        ("环境变量", "wind", ["$env[\"widget-size\"] - small/medium/large/extraLarge", "$env[\"widget-param\"] - 编辑组件时填入的参数"]),
    ]

    var body: some View {
        NavigationStack {
            List {
                ForEach(sections, id: \.title) { section in
                    Section {
                        ForEach(section.items, id: \.self) { item in
                            Text(item)
                                .font(.system(.subheadline, design: .monospaced))
                        }
                    } header: {
                        Label(section.title, systemImage: section.icon)
                    }
                }
                Section {
                    Text("入口函数：$render(<你的组件树 />)；组件用小写标签，属性用驼峰命名（如 cornerRadius、fontSize）。")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("组件与 API 速查")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}
