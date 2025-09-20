//  JSONValue+DebugDescription.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

import Foundation

extension JSONValue: CustomDebugStringConvertible {
  public var debugDescription: String {
    guard let data = try? JSONEncoder().encode(self),
          let string = String(data: data, encoding: .utf8)
    else {
      return String(describing: self)
    }
    return string
  }
}
