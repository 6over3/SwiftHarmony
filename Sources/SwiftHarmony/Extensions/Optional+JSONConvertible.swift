//  Optional+JSONConvertible.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

extension Optional: JSONConvertible where Wrapped: JSONConvertible {
  @inlinable
  public var json: JSONValue { self?.json ?? .null }

  @inlinable
  public init(json: JSONValue) {
    if case .null = json {
      self = nil
    } else {
      self = Wrapped(json: json)
    }
  }
}
