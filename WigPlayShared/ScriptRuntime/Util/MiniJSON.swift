//
//  MiniJSON.swift
//  WigPlay
//
//  A minimal SwiftyJSON-compatible wrapper backed by JSONSerialization.
//  ScriptWidget's component builders (gradient / grid / gauge / animation)
//  parse user-supplied JSON config via SwiftyJSON's fluent subscripts. WigPlay
//  ships zero third-party dependencies, so this tiny stand-in reimplements the
//  exact subset those builders use: JSON(data:), ["key"], .stringValue,
//  .doubleValue, .arrayValue (plus optional variants for the animation path).
//  Because it lives in the same module, callers just drop `import SwiftyJSON`.
//

import Foundation

struct JSON {
    let object: Any?

    init(data: Data) throws {
        self.object = try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
    }

    init(_ object: Any?) {
        self.object = object
    }

    subscript(key: String) -> JSON {
        if let dict = object as? [String: Any], let value = dict[key] {
            return JSON(value)
        }
        return JSON(nil)
    }

    subscript(index: Int) -> JSON {
        if let array = object as? [Any], index < array.count {
            return JSON(array[index])
        }
        return JSON(nil)
    }

    var stringValue: String {
        if let string = object as? String { return string }
        if let number = object as? NSNumber { return number.stringValue }
        if let bool = object as? Bool { return bool ? "true" : "false" }
        return ""
    }

    var doubleValue: Double {
        if let number = object as? NSNumber { return number.doubleValue }
        if let string = object as? String { return Double(string) ?? 0 }
        return 0
    }

    var arrayValue: [JSON] {
        if let array = object as? [Any] { return array.map { JSON($0) } }
        return []
    }

    // Optional variants (used by the animation modifier's full impl).
    var string: String? {
        if let string = object as? String { return string }
        if let number = object as? NSNumber { return number.stringValue }
        return nil
    }

    var double: Double? {
        if let number = object as? NSNumber { return number.doubleValue }
        if let string = object as? String { return Double(string) }
        return nil
    }

    var bool: Bool? {
        if let bool = object as? Bool { return bool }
        if let number = object as? NSNumber { return number.boolValue }
        return nil
    }
}
