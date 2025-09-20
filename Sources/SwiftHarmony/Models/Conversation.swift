//  Conversation.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

/// An ordered sequence of messages forming a conversation.
///
/// Conversations typically start with a system message, followed by
/// alternating user and assistant messages, with optional tool interactions.
public struct Conversation: Codable, Sendable, Equatable {
  public var messages: [ChatMessage]

  public init(messages: [ChatMessage] = []) {
    self.messages = messages
  }

  /// Appends a message to the conversation.
  public mutating func addChatMessage(_ message: ChatMessage) {
    messages.append(message)
  }
}

extension Conversation: Sequence {
  public func makeIterator() -> Array<ChatMessage>.Iterator {
    messages.makeIterator()
  }
}
