//
//  WigPlayScriptWidgetSupport.swift
//  WigPlay
//
//  Bridge between the migrated ScriptWidget runtime and WigPlay's widget target.
//  Mirrors ScriptWidget's ScriptWidgetDataObject + ScriptWidgetWidgetElementRootView
//  but drops the iCloud code paths (WigPlay keeps scripts only in the App Group).
//

import Foundation
import SwiftUI
import WidgetKit
import Combine

// MARK: - Execution data object

/// Runs a user script and holds the resulting element tree. Used both by the
/// widget extension (to render the home-screen widget) and by the in-app editor
/// (to render the live preview), so it lives in the shared layer.
final class WigPlayScriptDataObject: ObservableObject {

    let scriptName: String
    let scriptParameter: String
    let widgetFamily: WidgetFamily
    let package: ScriptWidgetPackage

    @Published var rootElement: ScriptWidgetRuntimeElement
    @Published var errorMessage: String?
    var runtime: ScriptWidgetRuntime?

    init(scriptName: String, scriptParameter: String, widgetFamily: WidgetFamily) {
        self.scriptName = scriptName
        self.scriptParameter = scriptParameter
        self.widgetFamily = widgetFamily
        self.package = sharedScriptManager.getScriptPackage(packageName: scriptName)
        self.rootElement = Self.makeTextElement(".")
    }

    private static func makeTextElement(_ text: String) -> ScriptWidgetRuntimeElement {
        return ScriptWidgetRuntimeElement(tagString: "text", props: nil, children: [text])
    }

    /// Synchronously execute the script and update `rootElement`.
    /// On the home screen this is called from the widget's view init (allowed:
    /// timeline provider already ran off the main thread); in the app it is
    /// called from a background queue by the editor's preview.
    func runScriptSync() {
        self.errorMessage = nil

        guard !scriptName.isEmpty else {
            self.rootElement = Self.makeTextElement("未选择脚本")
            return
        }

        let readResult = package.readMainFileResult()
        guard let jsx = readResult.content else {
            self.rootElement = Self.makeTextElement("读取脚本失败：\(readResult.message)")
            return
        }

        let runtime = ScriptWidgetRuntime(package: package, environments: [
            "widget-size": WigPlayScriptDataObject.widgetSizeString(widgetFamily),
            "widget-param": scriptParameter,
        ])

        let result = runtime.executeJSXSyncForWidget(jsx)
        if let element = result.0 {
            self.rootElement = element
            self.runtime = runtime
        } else {
            self.runtime = nil
            let message = result.1?.displayMessage ?? "未知错误"
            self.errorMessage = message
            self.rootElement = Self.makeTextElement(message)
        }
    }

    static func widgetSizeString(_ family: WidgetFamily) -> String {
        switch family {
        case .systemSmall: return "small"
        case .systemMedium: return "medium"
        case .systemLarge: return "large"
        case .systemExtraLarge: return "extraLarge"
        case .accessoryInline: return "accessoryInline"
        case .accessoryCircular: return "accessoryCircular"
        case .accessoryRectangular: return "accessoryRectangular"
        default: return "small"
        }
    }
}

// MARK: - Rendering

/// Renders the executed element tree with the runtime context the component
/// builders expect. Used directly inside the widget's entry view.
struct WigPlayScriptWidgetRootView: View {
    @ObservedObject var data: WigPlayScriptDataObject

    var body: some View {
        ScriptWidgetElementView(
            element: data.rootElement,
            context: ScriptWidgetElementContext(
                runtime: data.runtime,
                debugMode: false,
                scriptName: data.scriptName,
                scriptParameter: data.scriptParameter,
                package: data.package
            )
        )
    }
}

/// Convenience preview for the in-app editor: runs a raw JSX string (not a
/// saved package) and renders the result, surfacing errors inline.
struct WigPlayScriptPreviewRunner: View {
    let jsx: String
    let widgetFamily: WidgetFamily

    @State private var rootElement: ScriptWidgetRuntimeElement?
    @State private var runtime: ScriptWidgetRuntime?
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            if let element = rootElement, errorMessage == nil {
                ScriptWidgetElementView(
                    element: element,
                    context: ScriptWidgetElementContext(
                        runtime: runtime,
                        debugMode: true,
                        scriptName: "预览",
                        scriptParameter: "",
                        package: globalScriptWidgetPackage
                    )
                )
            } else if let message = errorMessage {
                VStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.title2)
                        .foregroundColor(.orange)
                    Text("脚本错误")
                        .font(.headline)
                    ScrollView {
                        Text(message)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding()
            } else {
                ProgressView("渲染中…")
            }
        }
        .onAppear { run() }
        .onChange(of: jsx) { _ in run() }
    }

    private func run() {
        let package = globalScriptWidgetPackage
        let rt = ScriptWidgetRuntime(package: package, environments: [
            "widget-size": WigPlayScriptDataObject.widgetSizeString(widgetFamily),
            "widget-param": "",
        ])
        let result = rt.executeJSXSyncForWidget(jsx)
        if let element = result.0 {
            self.rootElement = element
            self.runtime = rt
            self.errorMessage = nil
        } else {
            self.rootElement = nil
            self.runtime = nil
            self.errorMessage = result.1?.displayMessage ?? "未知错误"
        }
    }
}
