//  JSONValue+Convenience.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

extension JSONValue {
  /// An empty JSON object.
  public static let emptyObject = JSONValue.object([:])

  /// Returns `true` if this value is `.null`.
  @inlinable
  public var isNull: Bool {
    if case .null = self { return true }
    return false
  }
}

extension JSONValue {
  /// Returns a new object by merging with another, keeping existing values.
  public func mergingObject(with other: JSONValue) throws -> JSONValue {
    guard case .object(let lhs) = self, case .object(let rhs) = other else {
      throw JSONError.failedToDecodeObject
    }
    return .object(lhs.merging(rhs) { existing, _ in existing })
  }

  /// Merges another JSON object into this object in place.
  public mutating func formMergeObject(with other: JSONValue) throws {
    self = try mergingObject(with: other)
  }
}
