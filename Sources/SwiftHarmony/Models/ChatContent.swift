//  ChatContent.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

/// The content of a chat message.
public enum ChatContent: Codable, Sendable, Equatable {
  case text(TextContent)
  case systemContent(SystemContent)
  case developerContent(DeveloperContent)

  public init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    let type = try container.decode(String.self, forKey: .type)

    switch type {
    case "text":
      self = .text(try TextContent(from: decoder))
    case "system_content":
      self = .systemContent(try SystemContent(from: decoder))
    case "developer_content":
      self = .developerContent(try DeveloperContent(from: decoder))
    default:
      throw DecodingError.dataCorruptedError(
        forKey: .type,
        in: container,
        debugDescription: "Unknown content type: \(type)"
      )
    }
  }

  public func encode(to encoder: Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)

    switch self {
    case .text(let content):
      try container.encode("text", forKey: .type)
      try content.encode(to: encoder)
    case .systemContent(let content):
      try container.encode("system_content", forKey: .type)
      try content.encode(to: encoder)
    case .developerContent(let content):
      try container.encode("developer_content", forKey: .type)
      try content.encode(to: encoder)
    }
  }

  private enum CodingKeys: String, CodingKey {
    case type
  }
}

extension ChatContent: ExpressibleByStringLiteral {
  public init(stringLiteral value: String) {
    self = .text(TextContent(text: value))
  }
}

extension ChatContent {
  /// Creates text content from a string.
  public static func text(_ string: String) -> Self {
    .text(TextContent(text: string))
  }
}

/// Simple text content for a message.
public struct TextContent: Codable, Sendable, Equatable {
  public let text: String

  public init(text: String) {
    self.text = text
  }
}
