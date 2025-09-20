//  Double+JSONConvertible.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

extension Double: JSONConvertible {
  @inlinable
  public var json: JSONValue { .number(self) }

  @inlinable
  public init?(json: JSONValue) {
    guard case .number(let n) = json else { return nil }
    self = n
  }
}
