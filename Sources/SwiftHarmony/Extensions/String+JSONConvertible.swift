//  String+JSONConvertible.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

extension String: JSONConvertible {
  @inlinable
  public var json: JSONValue { .string(self) }

  @inlinable
  public init?(json: JSONValue) {
    guard case .string(let s) = json else { return nil }
    self = s
  }
}
