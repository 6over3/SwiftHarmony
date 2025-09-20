//  Set+JSONConvertible.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

extension Set: JSONConvertible where Element: JSONConvertible {
  @inlinable
  public var json: JSONValue { Array(self).json }

  @inlinable
  public init?(json: JSONValue) {
    guard let arr = [Element](json: json) else { return nil }
    self.init(arr)
  }
}
