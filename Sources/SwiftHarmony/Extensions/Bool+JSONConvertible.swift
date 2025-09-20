//  Bool+JSONConvertible.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

extension Bool: JSONConvertible {
  @inlinable
  public var json: JSONValue { .bool(self) }

  @inlinable
  public init?(json: JSONValue) {
    guard case .bool(let b) = json else { return nil }
    self = b
  }
}
