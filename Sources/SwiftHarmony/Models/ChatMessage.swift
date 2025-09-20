//  ChatMessage.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

/// A single message in a conversation.
///
/// Messages have an author, content, and optional routing metadata like
/// recipient (for tool calls) and channel (for output routing).
public struct ChatMessage: Codable, Sendable, Equatable {
  /// Who sent this message.
  public let author: Author
  /// The target of this message (e.g., a tool name for function calls).
  public let recipient: String?
  /// The message content, which may include multiple parts.
  public let content: [ChatContent]
  /// The output channel (e.g., `"analysis"`, `"final"`).
  public let channel: String?
  /// MIME type or format identifier for the content.
  public let contentType: String?

  public init(
    author: Author,
    recipient: String? = nil,
    content: [ChatContent],
    channel: String? = nil,
    contentType: String? = nil
  ) {
    self.author = author
    self.recipient = recipient
    self.content = content
    self.channel = channel
    self.contentType = contentType
  }

  public init(role: Role, content: ChatContent) {
    self.init(author: Author(role: role), content: [content])
  }

  public init(role: Role, text: String) {
    self.init(role: role, content: .text(text))
  }

  public init(author: Author, content: ChatContent) {
    self.init(author: author, content: [content])
  }

  /// Returns a copy of this message with additional content appended.
  public func addingContent(_ content: ChatContent) -> ChatMessage {
    ChatMessage(
      author: author,
      recipient: recipient,
      content: self.content + [content],
      channel: channel,
      contentType: contentType
    )
  }

  /// Returns a copy of this message with the specified channel.
  public func withChannel(_ channel: String) -> ChatMessage {
    ChatMessage(
      author: author,
      recipient: recipient,
      content: content,
      channel: channel,
      contentType: contentType
    )
  }

  /// Returns a copy of this message with the specified recipient.
  public func withRecipient(_ recipient: String) -> ChatMessage {
    ChatMessage(
      author: author,
      recipient: recipient,
      content: content,
      channel: channel,
      contentType: contentType
    )
  }

  /// Returns a copy of this message with the specified content type.
  public func withContentType(_ contentType: String) -> ChatMessage {
    ChatMessage(
      author: author,
      recipient: recipient,
      content: content,
      channel: channel,
      contentType: contentType
    )
  }

  public init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)

    let role = try container.decode(Role.self, forKey: .role)
    let name = try container.decodeIfPresent(String.self, forKey: .name)
    self.author = Author(role: role, name: name)

    self.recipient = try container.decodeIfPresent(String.self, forKey: .recipient)
    self.channel = try container.decodeIfPresent(String.self, forKey: .channel)
    self.contentType = try container.decodeIfPresent(String.self, forKey: .contentType)

    if let contentString = try? container.decode(String.self, forKey: .content) {
      self.content = [.text(TextContent(text: contentString))]
    } else {
      self.content = try container.decode([ChatContent].self, forKey: .content)
    }
  }

  public func encode(to encoder: Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)

    try container.encode(author.role, forKey: .role)
    if let name = author.name {
      try container.encode(name, forKey: .name)
    }

    if let recipient {
      try container.encode(recipient, forKey: .recipient)
    }

    if content.count == 1, case .text(let textContent) = content[0] {
      try container.encode(textContent.text, forKey: .content)
    } else {
      try container.encode(content, forKey: .content)
    }

    if let channel {
      try container.encode(channel, forKey: .channel)
    }

    if let contentType {
      try container.encode(contentType, forKey: .contentType)
    }
  }

  private enum CodingKeys: String, CodingKey {
    case role
    case name
    case recipient
    case content
    case channel
    case contentType = "content_type"
  }
}
