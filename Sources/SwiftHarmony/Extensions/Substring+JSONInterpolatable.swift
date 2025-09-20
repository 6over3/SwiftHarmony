//  Substring+JSONInterpolatable.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

extension Substring: JSONInterpolatable {
  @inlinable
  public var coreJSON: String { String(self) }

  @inlinable
  public init?(coreJSON: String) {
    self.init(coreJSON)
  }
}
