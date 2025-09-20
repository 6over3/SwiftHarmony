//  Author.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

/// The author of a message in a conversation.
public struct Author: Codable, Sendable, Equatable {
  public let role: Role
  public let name: String?

  public init(role: Role, name: String? = nil) {
    self.role = role
    self.name = name
  }

  public init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    self.role = try container.decode(Role.self, forKey: .role)
    self.name = try container.decodeIfPresent(String.self, forKey: .name)
  }

  public func encode(to encoder: Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(role, forKey: .role)
    if let name {
      try container.encode(name, forKey: .name)
    }
  }

  private enum CodingKeys: String, CodingKey {
    case role
    case name
  }
}
