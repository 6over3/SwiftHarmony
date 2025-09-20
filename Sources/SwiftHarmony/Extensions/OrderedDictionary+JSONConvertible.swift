//  OrderedDictionary+JSONConvertible.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

import OrderedCollections

extension OrderedDictionary: JSONConvertible where Key == String, Value == JSONValue {
  @inlinable
  public var json: JSONValue { .object(self) }

  @inlinable
  public init?(json: JSONValue) {
    guard case .object(let dict) = json else { return nil }
    self = dict
  }
}
