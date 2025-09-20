//  SystemContent.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

import OrderedCollections

/// The level of reasoning effort for the model.
@frozen
public enum ReasoningEffort: String, Codable, CaseIterable, Sendable {
  case low
  case medium
  case high
}

/// Controls which message channels are valid in a conversation.
///
/// Channels allow messages to be routed to different processing streams,
/// such as `"analysis"` for chain-of-thought reasoning or `"final"` for
/// user-visible output.
public struct ChannelConfig: Codable, Sendable, Equatable {
  /// The list of allowed channel names.
  public var validChannels: [String]
  /// Whether every message must specify a channel.
  public var isChannelRequired: Bool

  public init(validChannels: [String] = [], isChannelRequired: Bool = false) {
    self.validChannels = validChannels
    self.isChannelRequired = isChannelRequired
  }

  /// Creates a configuration that requires one of the specified channels.
  public static func requiring(_ channels: String...) -> Self {
    ChannelConfig(validChannels: channels, isChannelRequired: true)
  }

  private enum CodingKeys: String, CodingKey {
    case validChannels = "valid_channels"
    case isChannelRequired = "channel_required"
  }
}

/// Configuration passed in the system message to initialize the model.
///
/// System content defines the model's identity, available tools, and behavioral
/// parameters. It appears at the start of a conversation.
public struct SystemContent: Codable, Sendable, Equatable {
  /// The model's identity prompt (e.g., "You are a helpful assistant.").
  public var modelIdentity: String?
  /// How much effort the model should spend on reasoning.
  public var reasoningEffort: ReasoningEffort?
  /// Tool namespaces available to the model, keyed by namespace name.
  public var tools: OrderedDictionary<String, ToolNamespaceConfig>?
  /// The current date shown to the model (ISO 8601 format).
  public var conversationStartDate: String?
  /// The model's knowledge cutoff date (e.g., "2024-06").
  public var knowledgeCutoff: String?
  /// Configuration for message channels.
  public var channelConfig: ChannelConfig?

  public init(
    modelIdentity: String? = "You are ChatGPT, a large language model trained by OpenAI.",
    reasoningEffort: ReasoningEffort? = .medium,
    tools: OrderedDictionary<String, ToolNamespaceConfig>? = nil,
    conversationStartDate: String? = nil,
    knowledgeCutoff: String? = "2024-06",
    channelConfig: ChannelConfig? = .requiring("analysis", "commentary", "final")
  ) {
    self.modelIdentity = modelIdentity
    self.reasoningEffort = reasoningEffort
    self.tools = tools
    self.conversationStartDate = conversationStartDate
    self.knowledgeCutoff = knowledgeCutoff
    self.channelConfig = channelConfig
  }

  /// Adds a tool namespace to this configuration.
  public mutating func addTool(_ config: ToolNamespaceConfig) {
    if tools == nil {
      tools = OrderedDictionary()
    }
    tools?[config.name] = config
  }

  private enum CodingKeys: String, CodingKey {
    case modelIdentity = "model_identity"
    case reasoningEffort = "reasoning_effort"
    case tools
    case conversationStartDate = "conversation_start_date"
    case knowledgeCutoff = "knowledge_cutoff"
    case channelConfig = "channel_config"
  }
}
