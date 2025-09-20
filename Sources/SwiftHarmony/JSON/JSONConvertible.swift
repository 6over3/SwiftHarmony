//  JSONConvertible.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

/// A type that can be converted to and from ``JSONValue``.
///
/// Conform to this protocol to enable your types to be stored in JSON
/// structures and extracted with type safety.
public protocol JSONConvertible {
  /// Converts this value to its JSON representation.
  var json: JSONValue { get }

  /// Creates an instance from a JSON value, returning `nil` if the conversion fails.
  init?(json: JSONValue)
}
