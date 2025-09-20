//  DeveloperContent.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

import OrderedCollections

/// Instructions and tools provided by the application developer.
///
/// Developer content is separate from system content and allows applications
/// to add their own instructions and function definitions.
public struct DeveloperContent: Codable, Sendable, Equatable {
  /// Custom instructions for the model from the developer.
  public var instructions: String?
  /// Additional tool namespaces defined by the developer.
  public var tools: OrderedDictionary<String, ToolNamespaceConfig>?

  public init(
    instructions: String? = nil,
    tools: OrderedDictionary<String, ToolNamespaceConfig>? = nil
  ) {
    self.instructions = instructions
    self.tools = tools
  }

  /// Adds a tool namespace to this configuration.
  public mutating func addTool(_ config: ToolNamespaceConfig) {
    if tools == nil {
      tools = OrderedDictionary()
    }
    tools?[config.name] = config
  }

  /// Adds function tools under the `"functions"` namespace.
  public mutating func addFunctionTools(_ functionTools: [ToolDescription]) {
    let config = ToolNamespaceConfig(name: "functions", tools: functionTools)
    addTool(config)
  }
}
