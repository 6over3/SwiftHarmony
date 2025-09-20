//  JSONValue.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

import OrderedCollections

/// A dynamically-typed JSON value.
///
/// `JSONValue` represents any valid JSON value and supports `Codable` for
/// serialization. It preserves object key ordering using `OrderedDictionary`.
///
/// Create values using literals:
/// ```swift
/// let obj: JSONValue = ["name": "Alice", "age": 30]
/// let arr: JSONValue = [1, 2, 3]
/// ```
public enum JSONValue: Sendable, Hashable {
  /// A string value.
  case string(String)
  /// A numeric value (integers are stored as `Double`).
  case number(Double)
  /// A boolean value.
  case bool(Bool)
  /// An object with string keys, preserving insertion order.
  case object(OrderedDictionary<String, JSONValue>)
  /// An ordered array of values.
  case array([JSONValue])
  /// The null value.
  case null
}
