//
//  ScriptWidgetStore.swift
//  WigPlay
//
//  Thin facade over the migrated ScriptWidget runtime storage. Keeps WigPlay's
//  own UI / widget code decoupled from ScriptManager's internals and owns the
//  first-launch seeding of example scripts + the default template shown in the
//  in-app editor.
//

import Foundation
import WidgetKit

/// Unified kind identifier for WigPlay's JS-driven widget, referenced by the
/// button/reload AppIntents and the widget configuration.
let WigPlayScriptWidgetKind = "com.wigplay.widget.script"

enum ScriptWidgetStore {

    // MARK: - Listing
    static func listScripts() -> [ScriptModel] {
        return sharedScriptManager.listScripts()
    }

    static func listScriptNames() -> [String] {
        let names = listScripts().map { $0.name }
        if !names.isEmpty {
            return names
        }
        // Fallback: ScriptManager is a lazy global `let` that caches its
        // directory at first access. If the App Group container was briefly
        // unavailable at that moment it would have cached a per-process path,
        // making the widget picker miss scripts the app wrote. Read the shared
        // container fresh so the picker is always in sync with the app.
        return listScriptNamesFromSharedContainer()
    }

    private static func listScriptNamesFromSharedContainer() -> [String] {
        guard let root = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: WidgetConstants.appGroupID)?
            .appendingPathComponent("Documents") else {
            return []
        }
        guard let items = try? FileManager.default.contentsOfDirectory(atPath: root.path) else {
            return []
        }
        return items.filter { name in
            let path = root.appendingPathComponent(name)
            return (try? path.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true
        }.sorted()
    }

    static func hasScripts() -> Bool {
        return sharedScriptManager.scriptCount() > 0
    }

    // MARK: - Package access
    static func getPackage(_ name: String) -> ScriptWidgetPackage {
        return sharedScriptManager.getScriptPackage(packageName: name)
    }

    static func exists(_ name: String) -> Bool {
        return sharedScriptManager.isExist(packageName: name)
    }

    // MARK: - Mutation
    @discardableResult
    static func create(name: String, content: String) -> (Bool, String) {
        let result = sharedScriptManager.createScript(content: content,
                                                       recommendPackageName: name,
                                                       imageCopyPath: nil)
        reloadWidget()
        return result
    }

    @discardableResult
    static func save(name: String, content: String) -> (Bool, String) {
        let result = sharedScriptManager.saveScript(packageName: name,
                                                    content: content,
                                                    imageCopyPath: nil)
        reloadWidget()
        return result
    }

    @discardableResult
    static func rename(old: String, new: String) -> (Bool, String) {
        let result = sharedScriptManager.renameScript(srcPackageName: old, destPackageName: new)
        reloadWidget()
        return result
    }

    @discardableResult
    static func duplicate(name: String) -> (Bool, String) {
        let result = sharedScriptManager.duplicateScript(sourcePackageName: name)
        reloadWidget()
        return result
    }

    @discardableResult
    static func delete(name: String) -> Bool {
        let ok = sharedScriptManager.deleteScript(packageName: name)
        reloadWidget()
        return ok
    }

    static func reloadWidget() {
        WidgetCenter.shared.reloadTimelines(ofKind: WigPlayScriptWidgetKind)
    }

    // MARK: - Default template shown when the user taps "New Script"
    static let defaultTemplateName = "我的脚本"

    static func defaultTemplate() -> String {
        return """
// WigPlay 脚本组件 —— 用 JSX 描述你的小组件界面
// 可用组件: vstack / hstack / zstack / text / image / date / rect / circle /
//           roundedrect / capsule / ellipse / gauge / chart / link / spacer /
//           divider / line / icon / label / progress / ring / badge / chip / stat
// 可用 API: $device / $storage / $file / $fetch / $system / $widget / console
// 环境变量: $env["widget-size"] (small/medium/large/extraLarge)

let now = new Date();
let hour = now.getHours();
let greeting = hour < 6 ? "夜深了" : hour < 12 ? "早上好" : hour < 18 ? "下午好" : "晚上好";

$render(
  <zstack>
    <rect frame="max" color="#0A84FF" />
    <vstack frame="max" alignment="center" spacing={4}>
      <text font="title" color="white">{greeting}</text>
      <date font="largeTitle" color="white" format="HH:mm" />
      <text font="caption" color="white" opacity={0.8}>WigPlay 自定义组件</text>
    </vstack>
  </zstack>
);
"""
    }

    // MARK: - First-launch seeding
    /// Ensures the built-in example scripts exist in the *current* App Group
    /// container. Uses an existence check instead of a version flag so that
    /// switching App Group containers (or a fresh install) always re-seeds:
    /// any example missing from the active container is (re)created with the
    /// latest content. User-edited examples are preserved — we only create
    /// what's missing, never overwrite.
    static func ensureDefaultScripts() {
        var created = false
        for example in Self.builtinExamples {
            if !sharedScriptManager.isExist(packageName: example.name) {
                _ = sharedScriptManager.createScript(content: example.content,
                                                      recommendPackageName: example.name,
                                                      imageCopyPath: nil)
                created = true
            }
        }
        if created {
            reloadWidget()
        }
    }

    static let builtinExamples: [(name: String, content: String)] = [
        ("Hello WigPlay", defaultTemplate()),
        ("今日步数仪表", """
// 一个展示进度仪表的示例
let progress = $storage.getString("steps") || 6532;
let goal = 10000;

$render(
  <vstack frame="max" alignment="center" spacing={8}>
    <text font="headline">今日步数</text>
    <gauge value={progress} max={goal} />
    <text font="caption" color="secondary">{progress} / {goal}</text>
  </vstack>
);
"""),
        ("彩色卡片", """
// 用 zstack + 圆角矩形拼一张渐变卡片
$render(
  <zstack frame="max">
    <roundedrect frame="max" cornerRadius={24} color="#FF375F" />
    <vstack frame="max" alignment="center" spacing={6}>
      <icon systemName="heart.fill" font="largeTitle" color="white" />
      <text font="title2" color="white">收藏</text>
      <text font="caption" color="white" opacity={0.85}>28 个项目</text>
    </vstack>
  </zstack>
);
"""),
        ("倒数纪念日", """
// 距离新年的倒计时卡片
let target = new Date("2026-12-31T00:00:00");
let now = new Date();
let days = Math.ceil((target - now) / (1000*60*60*24));
$render(
  <zstack>
    <rect frame="max" color="#FF2D55" />
    <vstack frame="max" alignment="center" spacing={2}>
      <text font="caption" color="white" opacity={0.85}>距离新年还有</text>
      <text font="largeTitle" color="white">{days}</text>
      <text font="caption" color="white" opacity={0.85}>天</text>
    </vstack>
  </zstack>
);
"""),
        ("番茄专注钟", """
// 25 分钟番茄钟，圆环背景 + 倒计时
$render(
  <zstack frame="max">
    <circle frame="120,120" color="#FFE5E5" />
    <vstack alignment="center" spacing={2}>
      <text font="title" color="red">25:00</text>
      <text font="caption2" color="secondary">专注中</text>
    </vstack>
  </zstack>
);
"""),
        ("天气卡片", """
// 天气信息卡片（模拟数据）
$render(
  <zstack>
    <rect frame="max" color="#00C7BE" />
    <vstack frame="max,topLeading" alignment="leading" spacing={6}>
      <text font="title" color="white">上海</text>
      <text font="largeTitle" color="white">23°</text>
      <hstack spacing={4}>
        <icon systemName="cloud.sun.fill" color="white" />
        <text font="caption" color="white">多云转晴</text>
      </hstack>
      <text font="caption2" color="white" opacity={0.8}>最高 26° · 最低 18°</text>
    </vstack>
  </zstack>
);
"""),
        ("每日一句", """
// 按日期轮换的励志金句
let quotes = ["相信相信的力量", "日拱一卒功不唐捐", "种树最好的时间是十年前", "你只管努力时间会回答", "保持热爱奔赴山海"];
let idx = new Date().getDate() % quotes.length;
$render(
  <zstack>
    <rect frame="max" color="#5856D6" />
    <vstack frame="max" alignment="center" spacing={10}>
      <icon systemName="quote.bubble.fill" font="title" color="white" opacity={0.6} />
      <text font="body" color="white">{quotes[idx]}</text>
    </vstack>
  </zstack>
);
"""),
        ("待办进度", """
// 今日任务完成进度
let done = 3, total = 5;
let pct = Math.round(done / total * 100);
$render(
  <vstack frame="max,leading" alignment="leading" spacing={12}>
    <hstack>
      <text font="headline">今日待办</text>
      <spacer />
      <text font="caption" color="secondary">{done} / {total}</text>
    </hstack>
    <gauge value={done} max={total} />
    <text font="title" color="blue">已完成 {pct}%</text>
  </vstack>
);
"""),
        ("心情打卡", """
// 每日心情表情，按日期轮换
let moods = ["😀", "😌", "😎", "🤔", "😴"];
let mood = moods[new Date().getDate() % moods.length];
$render(
  <zstack frame="max">
    <circle frame="max" color="#FFCC00" />
    <vstack alignment="center" spacing={4}>
      <text font="largeTitle">{mood}</text>
      <text font="caption" color="gray">今日心情</text>
    </vstack>
  </zstack>
);
"""),
        ("数据看板", """
// 三栏数据指标卡
$render(
  <vstack frame="max,leading" alignment="leading" spacing={12}>
    <text font="headline">数据概览</text>
    <hstack spacing={16}>
      <vstack alignment="center" spacing={2}>
        <text font="title" color="blue">1.2k</text>
        <text font="caption2" color="secondary">访问</text>
      </vstack>
      <vstack alignment="center" spacing={2}>
        <text font="title" color="green">86%</text>
        <text font="caption2" color="secondary">留存</text>
      </vstack>
      <vstack alignment="center" spacing={2}>
        <text font="title" color="orange">¥32</text>
        <text font="caption2" color="secondary">ARPU</text>
      </vstack>
    </hstack>
    <divider />
    <hstack>
      <text font="caption" color="secondary">较昨日</text>
      <spacer />
      <text font="caption" color="green">↑ 12.4%</text>
    </hstack>
  </vstack>
);
"""),
    ]
}
