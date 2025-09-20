//  JSONInterpolatable.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

/// A type that converts to ``JSONValue`` through an intermediate representation.
///
/// Use this protocol when your type can be represented by a simpler JSON-compatible
/// type. For example, `Int` converts through `Double`, and `Substring` through `String`.
public protocol JSONInterpolatable: JSONConvertible {
  /// The intermediate type used for JSON conversion.
  associatedtype CoreJSONValue: JSONConvertible

  /// The value converted to its intermediate representation.
  var coreJSON: CoreJSONValue { get }

  /// Creates an instance from the intermediate representation.
  init?(coreJSON: CoreJSONValue)
}

extension JSONInterpolatable {
  @inlinable
  public var json: JSONValue { coreJSON.json }

  @inlinable
  public init?(json: JSONValue) {
    guard let core = CoreJSONValue(json: json) else { return nil }
    self.init(coreJSON: core)
  }
}
