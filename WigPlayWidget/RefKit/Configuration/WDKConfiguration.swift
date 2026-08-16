// WDKConfiguration.swift
// 迁移自 iOS-Widget-Development-Kit 的以下源（已统一到 RefKit/Configuration）：
//   - Sources/Configuration/WidgetConfiguration.swift  （配置选项 / 配色 / 刷新 / 配置存储 / 深链 / 迁移 / Color hex 扩展）
//   - Sources/WidgetDevelopmentKit/Core/WidgetCore.swift（WidgetDevKit 版本信息 + WidgetDataSource 协议）
//
// 重要：参考工程中 Sources/Widgets 所依赖的 WidgetConfiguration / WidgetDefinition /
// WidgetType / WidgetCustomization / WidgetSettings 在编译源中并未统一定义（仅在文档里），
// 且 Core/WidgetCore.swift 的 WidgetConfiguration 与 WidgetTemplate.swift 的用法冲突，
// 无法直接编译。此处重建一套命名空间为 WDK 的一致配置模型（WDKWidgetConfiguration 等），
// 既消除冲突，又让模板小组件可以正确编译。App Group 由 group.widget.configuration 改为
// wigplay 的 group.com.wigplay。

import SwiftUI
import WidgetKit

// MARK: - 重建的模板配置模型（WDK 命名空间，避免与 wigplay 自身的 WidgetTemplate / WidgetConfiguration 冲突）
public enum WDKWidgetType: String, CaseIterable {
    case weather, calendar, fitness, news, social, productivity, entertainment, finance, health, travel
}

public struct WDKWidgetCustomization {
    public let backgroundColor: Color
    public let textColor: Color
    public let accentColor: Color
    public let cornerRadius: CGFloat
    public let padding: EdgeInsets

    public init(
        backgroundColor: Color = Color.clear,
        textColor: Color = .primary,
        accentColor: Color = .blue,
        cornerRadius: CGFloat = 16,
        padding: EdgeInsets = EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16)
    ) {
        self.backgroundColor = backgroundColor
        self.textColor = textColor
        self.accentColor = accentColor
        self.cornerRadius = cornerRadius
        self.padding = padding
    }

    public static let weather = WDKWidgetCustomization(backgroundColor: Color.blue.opacity(0.1), textColor: .primary, accentColor: .blue, cornerRadius: 16, padding: EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
    public static let calendar = WDKWidgetCustomization(backgroundColor: Color.green.opacity(0.1), textColor: .primary, accentColor: .green, cornerRadius: 16, padding: EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
    public static let fitness = WDKWidgetCustomization(backgroundColor: Color.orange.opacity(0.1), textColor: .primary, accentColor: .orange, cornerRadius: 16, padding: EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
    public static let news = WDKWidgetCustomization(backgroundColor: Color.purple.opacity(0.1), textColor: .primary, accentColor: .purple, cornerRadius: 16, padding: EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
    public static let social = WDKWidgetCustomization(backgroundColor: Color.pink.opacity(0.1), textColor: .primary, accentColor: .pink, cornerRadius: 16, padding: EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
    public static let productivity = WDKWidgetCustomization(backgroundColor: Color.indigo.opacity(0.1), textColor: .primary, accentColor: .indigo, cornerRadius: 16, padding: EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
    public static let entertainment = WDKWidgetCustomization(backgroundColor: Color.red.opacity(0.1), textColor: .primary, accentColor: .red, cornerRadius: 16, padding: EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
    public static let finance = WDKWidgetCustomization(backgroundColor: Color.green.opacity(0.1), textColor: .primary, accentColor: .green, cornerRadius: 16, padding: EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
    public static let health = WDKWidgetCustomization(backgroundColor: Color.teal.opacity(0.1), textColor: .primary, accentColor: .teal, cornerRadius: 16, padding: EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
    public static let travel = WDKWidgetCustomization(backgroundColor: Color.cyan.opacity(0.1), textColor: .primary, accentColor: .cyan, cornerRadius: 16, padding: EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
}

public struct WDKWidgetDefinition {
    public let id: String
    public let type: WDKWidgetType
    public let dataSourceIdentifier: String
    public let customization: WDKWidgetCustomization

    public init(id: String, type: WDKWidgetType, dataSourceIdentifier: String, customization: WDKWidgetCustomization) {
        self.id = id
        self.type = type
        self.dataSourceIdentifier = dataSourceIdentifier
        self.customization = customization
    }
}

public struct WDKWidgetSettings {
    public let refreshInterval: TimeInterval
    public let enableAnimations: Bool

    public init(refreshInterval: TimeInterval = 3600, enableAnimations: Bool = true) {
        self.refreshInterval = refreshInterval
        self.enableAnimations = enableAnimations
    }
}

public struct WDKWidgetConfiguration {
    public let id: String
    public let templateIdentifier: String
    public let widgets: [WDKWidgetDefinition]
    public let settings: WDKWidgetSettings

    public init(id: String, templateIdentifier: String, widgets: [WDKWidgetDefinition], settings: WDKWidgetSettings) {
        self.id = id
        self.templateIdentifier = templateIdentifier
        self.widgets = widgets
        self.settings = settings
    }
}

// MARK: - Widget Development Kit 元信息 + 数据源协议（来自 Core/WidgetCore.swift）
public enum WidgetDevKit {
    public static let version = "1.0.0"
    public static let buildNumber = "100"
    public static let supportedWidgetFamilies: [WidgetFamily] = [
        .systemSmall, .systemMedium, .systemLarge,
        .accessoryCircular, .accessoryRectangular, .accessoryInline
    ]
}

public protocol WidgetDataSource {
    func fetchWidgetData(identifier: String) async throws -> Data
}

// MARK: - Widget Configuration Options
public struct WidgetConfigurationOptions {
    public enum AnimationOption: String, CaseIterable { case none, spring, easeInOut, custom }
    public enum InteractionOption: String, CaseIterable { case tap, longPress, swipe, deepLink }
    public enum RefreshPolicy: String, CaseIterable { case manual, timed, intelligent }
    public enum FallbackOption: String, CaseIterable { case empty, lastKnown, placeholder }

    public var animations: AnimationOption
    public var interactions: [InteractionOption]
    public var refreshPolicy: RefreshPolicy
    public var fallbackBehavior: FallbackOption

    public init(
        animations: AnimationOption = .spring,
        interactions: [InteractionOption] = [.tap, .deepLink],
        refreshPolicy: RefreshPolicy = .intelligent,
        fallbackBehavior: FallbackOption = .lastKnown
    ) {
        self.animations = animations
        self.interactions = interactions
        self.refreshPolicy = refreshPolicy
        self.fallbackBehavior = fallbackBehavior
    }

    public static let `default` = WidgetConfigurationOptions()
    public static let standard = WidgetConfigurationOptions(animations: .spring, interactions: [.tap, .deepLink], refreshPolicy: .timed, fallbackBehavior: .lastKnown)
    public static let performance = WidgetConfigurationOptions(animations: .none, interactions: [.tap], refreshPolicy: .manual, fallbackBehavior: .empty)
}

// MARK: - Color Configuration
public struct ColorConfiguration {
    public let primary: Color
    public let secondary: Color
    public let accent: Color
    public let gradient: [Color]

    public init(
        primary: Color = .blue,
        secondary: Color = .gray,
        accent: Color = .orange,
        gradient: [Color] = [.blue, .purple]
    ) {
        self.primary = primary
        self.secondary = secondary
        self.accent = accent
        self.gradient = gradient
    }
}

// MARK: - Refresh Interval Configuration
public struct RefreshIntervalConfiguration {
    public let minimum: TimeInterval
    public let maximum: TimeInterval
    public let recommended: TimeInterval
    public let autoRefresh: Bool
    public let batteryAware: Bool

    public init(
        minimum: TimeInterval = 15,
        maximum: TimeInterval = 3600,
        recommended: TimeInterval = 300,
        autoRefresh: Bool = true,
        batteryAware: Bool = true
    ) {
        self.minimum = minimum
        self.maximum = maximum
        self.recommended = recommended
        self.autoRefresh = autoRefresh
        self.batteryAware = batteryAware
    }

    public static let `default` = RefreshIntervalConfiguration()
}

// MARK: - Configuration Storage（App Group 适配为 wigplay 的 group.com.wigplay）
public actor WidgetConfigurationStorage {
    private let userDefaults: UserDefaults?

    public init() {
        self.userDefaults = UserDefaults(suiteName: "group.com.wigplay")
    }

    public func save(_ config: WidgetConfigurationOptions, for key: String) async {
        userDefaults?.set(config.animations.rawValue, forKey: "\(key)_animations")
        userDefaults?.set(config.interactions.map { $0.rawValue }, forKey: "\(key)_interactions")
        userDefaults?.set(config.refreshPolicy.rawValue, forKey: "\(key)_refreshPolicy")
        userDefaults?.set(config.fallbackBehavior.rawValue, forKey: "\(key)_fallbackBehavior")
    }

    public func load(for key: String) async -> WidgetConfigurationOptions? {
        guard let animationsRaw = userDefaults?.string(forKey: "\(key)_animations"),
              let animations = WidgetConfigurationOptions.AnimationOption(rawValue: animationsRaw) else {
            return nil
        }

        let interactionsRaw = userDefaults?.array(forKey: "\(key)_interactions") as? [String] ?? []
        let interactions = interactionsRaw.compactMap { WidgetConfigurationOptions.InteractionOption(rawValue: $0) }
        let refreshPolicyRaw = userDefaults?.string(forKey: "\(key)_refreshPolicy") ?? ""
        let refreshPolicy = WidgetConfigurationOptions.RefreshPolicy(rawValue: refreshPolicyRaw) ?? .intelligent
        let fallbackRaw = userDefaults?.string(forKey: "\(key)_fallbackBehavior") ?? ""
        let fallbackBehavior = WidgetConfigurationOptions.FallbackOption(rawValue: fallbackRaw) ?? .lastKnown

        return WidgetConfigurationOptions(
            animations: animations,
            interactions: interactions,
            refreshPolicy: refreshPolicy,
            fallbackBehavior: fallbackBehavior
        )
    }

    public func remove(for key: String) async {
        userDefaults?.removeObject(forKey: "\(key)_animations")
        userDefaults?.removeObject(forKey: "\(key)_interactions")
        userDefaults?.removeObject(forKey: "\(key)_refreshPolicy")
        userDefaults?.removeObject(forKey: "\(key)_fallbackBehavior")
    }

    public func clearAll() async {
        let keys = userDefaults?.dictionaryRepresentation().keys.filter {
            $0.contains("_animations") || $0.contains("_interactions") || $0.contains("_refreshPolicy") || $0.contains("_fallbackBehavior")
        } ?? []
        keys.forEach { userDefaults?.removeObject(forKey: $0) }
    }
}

// MARK: - Deep Link Manager
@MainActor
public class WidgetDeepLinkManager {
    public static let shared = WidgetDeepLinkManager()

    private init() {}

    @discardableResult
    public func handle(_ url: URL) -> Bool {
        guard let scheme = WidgetURLHandler(url: url) else {
            return false
        }
        return scheme.handle()
    }
}

// MARK: - URL Handler
public struct WidgetURLHandler {
    public let scheme: String
    public let host: String?
    public let path: String?
    public let queryParameters: [String: String]

    public init?(url: URL) {
        guard let scheme = url.scheme else { return nil }
        self.scheme = scheme
        self.host = url.host
        self.path = url.path.isEmpty ? nil : url.path
        self.queryParameters = WidgetURLHandler.parseQuery(url)
    }

    public func handle() -> Bool {
        switch (scheme, host) {
        case ("widget", "refresh"):
            WidgetCenter.shared.reloadAllTimelines()
            return true
        case ("widget", "open"):
            return true
        case ("widget", "deeplink"):
            return true
        default:
            return false
        }
    }

    private static func parseQuery(_ url: URL) -> [String: String] {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let queryItems = components.queryItems else {
            return [:]
        }
        return Dictionary(uniqueKeysWithValues: queryItems.compactMap { item in
            guard let value = item.value else { return nil }
            return (item.name, value)
        })
    }
}

// MARK: - Widget Link Builder
public struct WidgetLinkBuilder {
    public enum LinkType: String, CaseIterable { case refresh, open, deeplink }

    public let baseURL = "widget://"

    public func buildURL(type: LinkType, parameters: [String: String] = [:]) -> URL? {
        var components = URLComponents(string: baseURL + type.rawValue)
        if !parameters.isEmpty {
            components?.queryItems = parameters.map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        return components?.url
    }

    public func buildRefreshURL(widgetId: String) -> URL? {
        buildURL(type: .refresh, parameters: ["widgetId": widgetId])
    }

    public func buildOpenURL(path: String) -> URL? {
        buildURL(type: .open, parameters: ["path": path])
    }

    public func buildDeepLinkURL(target: String) -> URL? {
        buildURL(type: .deeplink, parameters: ["target": target])
    }
}

// MARK: - Configurable Widget Protocol
public protocol ConfigurableWidgetProtocol {
    var configuration: WidgetConfigurationOptions { get set }
}

// MARK: - Configuration Migration
public enum ConfigurationMigrationManager {
    public static func migrate(from version: String, to currentVersion: String = WidgetDevKit.version) async -> Bool {
        let fromParts = version.split(separator: ".").compactMap { Int($0) }
        let toParts = currentVersion.split(separator: ".").compactMap { Int($0) }

        guard fromParts.count == 3, toParts.count == 3 else {
            return false
        }

        return fromParts.lexicographicallyPrecedes(toParts)
    }
}

// MARK: - Color Extension
public extension Color {
    init?(hex: String) {
        let hex = hex.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "#", with: "")
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)

        let r, g, b, a: UInt64
        switch hex.count {
        case 6:
            r = (int >> 16) & 0xFF
            g = (int >> 8) & 0xFF
            b = int & 0xFF
            a = 255
        case 8:
            r = (int >> 24) & 0xFF
            g = (int >> 16) & 0xFF
            b = (int >> 8) & 0xFF
            a = int & 0xFF
        default:
            return nil
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
