//  JSONValue+Subscripts.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

import OrderedCollections

extension JSONValue {
  /// Accesses the value for a key in a JSON object.
  @inlinable
  public subscript(_ key: String) -> JSONValue? {
    guard case .object(let dict) = self else { return self }
    return dict[key]
  }

  /// Accesses the value for a key, returning `nil` if not an object.
  @inlinable
  public subscript(nilIfNotObject key: String) -> JSONValue? {
    guard case .object(let dict) = self else { return nil }
    return dict[key]
  }

  /// Accesses an element at an index in a JSON array.
  @inlinable
  public subscript(_ index: Int) -> JSONValue {
    guard case .array(let arr) = self else { return self }
    return arr[index]
  }

  /// Safely accesses an element at an index.
  @inlinable
  public subscript(safely index: Int) -> JSONValue? {
    guard case .array(let arr) = self else { return self }
    guard arr.indices.contains(index) else { return nil }
    return arr[index]
  }

  /// Safely accesses an element, returning `nil` if not an array.
  @inlinable
  public subscript(safelyNilIfNotArray index: Int) -> JSONValue? {
    guard case .array(let arr) = self else { return nil }
    guard arr.indices.contains(index) else { return nil }
    return arr[index]
  }

  /// Accesses an element, returning `nil` if not an array.
  @inlinable
  public subscript(nilIfNotArray index: Int) -> JSONValue? {
    guard case .array(let arr) = self else { return nil }
    return arr[index]
  }
}
