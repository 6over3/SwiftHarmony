//  Array+JSONConvertible.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

extension Array: JSONConvertible where Element: JSONConvertible {
  @inlinable
  public var json: JSONValue { .array(map(\.json)) }

  @inlinable
  public init?(json: JSONValue) {
    guard case .array(let arr) = json else { return nil }
    let converted = arr.compactMap(Element.init(json:))
    guard converted.count == arr.count else { return nil }
    self = converted
  }
}
