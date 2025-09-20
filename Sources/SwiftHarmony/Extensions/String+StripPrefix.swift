//  String+StripPrefix.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

extension String {
  func stripPrefix(_ prefix: String) -> String? {
    guard hasPrefix(prefix) else { return nil }
    return String(dropFirst(prefix.count))
  }
}
