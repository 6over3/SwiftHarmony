//  RenderOptions.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

/// Options that affect how individual messages are rendered to tokens.
public struct RenderOptions: Sendable {
  /// Whether function tools are available, which affects header formatting.
  public let hasFunctionTools: Bool

  public init(hasFunctionTools: Bool = false) {
    self.hasFunctionTools = hasFunctionTools
  }
}

/// Options that affect how entire conversations are rendered to tokens.
public struct RenderConversationConfig: Sendable {
  /// When `true`, drops analysis channel messages once a final message exists.
  public let dropsAnalysisAutomatically: Bool

  public init(dropsAnalysisAutomatically: Bool = true) {
    self.dropsAnalysisAutomatically = dropsAnalysisAutomatically
  }
}
