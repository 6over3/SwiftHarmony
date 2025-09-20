//  NumericTypes+JSONInterpolatable.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

extension Int: JSONInterpolatable {
  @inlinable
  public var coreJSON: Double { Double(self) }

  @inlinable
  public init(coreJSON: Double) {
    self.init(coreJSON)
  }
}

extension Int8: JSONInterpolatable {
  @inlinable
  public var coreJSON: Double { Double(self) }

  @inlinable
  public init(coreJSON: Double) {
    self.init(coreJSON)
  }
}

extension Int16: JSONInterpolatable {
  @inlinable
  public var coreJSON: Double { Double(self) }

  @inlinable
  public init(coreJSON: Double) {
    self.init(coreJSON)
  }
}

extension UInt: JSONInterpolatable {
  @inlinable
  public var coreJSON: Double { Double(self) }

  @inlinable
  public init(coreJSON: Double) {
    self.init(coreJSON)
  }
}

extension UInt8: JSONInterpolatable {
  @inlinable
  public var coreJSON: Double { Double(self) }

  @inlinable
  public init(coreJSON: Double) {
    self.init(coreJSON)
  }
}

extension UInt16: JSONInterpolatable {
  @inlinable
  public var coreJSON: Double { Double(self) }

  @inlinable
  public init(coreJSON: Double) {
    self.init(coreJSON)
  }
}

extension UInt32: JSONInterpolatable {
  @inlinable
  public var coreJSON: Double { Double(self) }

  @inlinable
  public init(coreJSON: Double) {
    self.init(coreJSON)
  }
}

extension Float: JSONInterpolatable {
  @inlinable
  public var coreJSON: Double { Double(self) }

  @inlinable
  public init(coreJSON: Double) {
    self.init(coreJSON)
  }
}

@available(iOS 14.0, macOS 11.0, tvOS 14.0, watchOS 7.0, *)
extension Float16: JSONInterpolatable {
  @inlinable
  public var coreJSON: Double { Double(self) }

  @inlinable
  public init(coreJSON: Double) {
    self.init(coreJSON)
  }
}
