//  JSONValue+JSONConvertible.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

extension JSONValue {
  /// Accesses a value and converts it to the specified type.
  @inlinable
  public subscript<T: JSONConvertible>(_ key: String, as type: T.Type) -> T? {
    guard let value = self[nilIfNotObject: key] else { return nil }
    return T(json: value)
  }

  /// Accesses an element and converts it to the specified type.
  @inlinable
  public subscript<T: JSONConvertible>(_ index: Int, as type: T.Type) -> T? {
    guard let value = self[safelyNilIfNotArray: index] else { return nil }
    return T(json: value)
  }
}
