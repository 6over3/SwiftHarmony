//  JSONValue+Codable.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

import Foundation
import OrderedCollections

extension JSONValue: Encodable {
  public func encode(to encoder: Encoder) throws {
    var container = encoder.singleValueContainer()
    switch self {
    case .string(let s): try container.encode(s)
    case .number(let n): try container.encode(n)
    case .bool(let b): try container.encode(b)
    case .object(let o):
      try container.encode(Dictionary<String, JSONValue>(uniqueKeysWithValues: o.map { ($0.key, $0.value) }))
    case .array(let a): try container.encode(a)
    case .null: try container.encodeNil()
    }
  }
}

extension JSONValue: Decodable {
  public init(from decoder: Decoder) throws {
    let container = try decoder.singleValueContainer()

    if let value = try? container.decode([String: JSONValue].self) {
      self = .object(OrderedDictionary(uniqueKeysWithValues: value.map { ($0.key, $0.value) }))
    } else if let value = try? container.decode([JSONValue].self) {
      self = .array(value)
    } else if let value = try? container.decode(Double.self) {
      self = .number(value)
    } else if let value = try? container.decode(Bool.self) {
      self = .bool(value)
    } else if let value = try? container.decode(String.self) {
      self = .string(value)
    } else if container.decodeNil() {
      self = .null
    } else {
      throw DecodingError.typeMismatch(
        JSONValue.self,
        DecodingError.Context(codingPath: container.codingPath, debugDescription: "Not a JSON value"))
    }
  }
}

extension JSONValue {
  /// Decodes this value as the specified type.
  public func decoded<T: Decodable>(as type: T.Type) throws -> T {
    let data = try JSONEncoder().encode(self)
    return try JSONDecoder().decode(T.self, from: data)
  }

  /// Creates a JSONValue by encoding the given value.
  public init<T: Encodable>(encoding value: T) throws {
    let data = try JSONEncoder().encode(value)
    self = try JSONDecoder().decode(JSONValue.self, from: data)
  }
}
