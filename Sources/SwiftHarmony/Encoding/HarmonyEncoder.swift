//  HarmonyEncoder.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

import Foundation
import OrderedCollections

// MARK: - ParsedHeader

struct ParsedHeader: Codable, Sendable {
  let author: Author
  let recipient: String?
  let channel: String?
  let contentType: String?

  private enum CodingKeys: String, CodingKey {
    case author
    case recipient
    case channel
    case contentType = "content_type"
  }
}

// MARK: - HarmonyEncoder

/// Converts conversations to and from the Harmony token format.
///
/// `HarmonyEncoder` handles the serialization of structured conversations into
/// token sequences that language models can process, and parsing of token
/// streams back into structured messages.
///
/// ```swift
/// let encoder = try HarmonyEncoder(.harmonyGptOss)
/// let tokens = try encoder.renderConversation(messages)
/// ```
public final class HarmonyEncoder: Sendable {
  /// The name identifier for this encoder.
  public let name: String
  /// Maximum tokens in the model's context window.
  public let contextWindowSize: Int
  /// Maximum tokens allowed per message.
  public let maxMessageTokens: Int
  /// Maximum length of a single action/tool call.
  public let maxActionLength: Int
  /// The underlying tokenizer encoding name.
  public let tokenizerName: String

  let tokenizer: BytePairEncoder

  private let formatTokenMapping: [FormattingToken: String]
  private let stopFormattingTokens: Set<FormattingToken>
  private let stopFormattingTokensForAssistantActions: Set<FormattingToken>

  init(
    name: String,
    contextWindowSize: Int = 200000,
    maxMessageTokens: Int = 100000,
    maxActionLength: Int = 100000,
    tokenizerName: String,
    tokenizer: BytePairEncoder,
    formatTokenMapping: [FormattingToken: String],
    stopFormattingTokens: Set<FormattingToken>,
    stopFormattingTokensForAssistantActions: Set<FormattingToken>
  ) {
    self.name = name
    self.contextWindowSize = contextWindowSize
    self.maxMessageTokens = maxMessageTokens
    self.maxActionLength = maxActionLength
    self.tokenizerName = tokenizerName
    self.tokenizer = tokenizer
    self.formatTokenMapping = formatTokenMapping
    self.stopFormattingTokens = stopFormattingTokens
    self.stopFormattingTokensForAssistantActions = stopFormattingTokensForAssistantActions
  }

  /// Creates a Harmony encoder with the specified format.
  ///
  /// - Parameter name: The format to use.
  /// - Throws: `TikTokenError` if the underlying tokenizer cannot be loaded.
  public convenience init(_ name: HarmonyFormat) throws {
    switch name {
    case .harmonyGptOss:
      let contextWindowSize = 1_048_576
      let maxActionLength = 524_288
      let tokenizer = try BytePairEncoder(encoding: .o200kHarmony)

      let formatTokenMapping: [FormattingToken: String] = [
        .start: "<|start|>",
        .message: "<|message|>",
        .endMessage: "<|end|>",
        .endMessageDoneSampling: "<|return|>",
        .refusal: "<|refusal|>",
        .constrainedFormat: "<|constrain|>",
        .channel: "<|channel|>",
        .endMessageAssistantToTool: "<|call|>",
        .beginUntrusted: "<|untrusted|>",
        .endUntrusted: "<|end_untrusted|>",
      ]

      let stopFormattingTokens: Set<FormattingToken> = [
        .endMessageDoneSampling,
        .endMessageAssistantToTool,
        .endMessage,
      ]

      let stopFormattingTokensForAssistantActions: Set<FormattingToken> = [
        .endMessageDoneSampling,
        .endMessageAssistantToTool,
      ]

      self.init(
        name: name.rawValue,
        contextWindowSize: contextWindowSize,
        maxMessageTokens: contextWindowSize - maxActionLength,
        maxActionLength: maxActionLength,
        tokenizerName: TokenEncoding.o200kHarmony.name,
        tokenizer: tokenizer,
        formatTokenMapping: formatTokenMapping,
        stopFormattingTokens: stopFormattingTokens,
        stopFormattingTokensForAssistantActions: stopFormattingTokensForAssistantActions
      )
    }
  }

  // MARK: - Text Encoding

  /// Encodes text to tokens, treating all content as literal.
  public func encode(_ text: String) -> [Rank] {
    tokenizer.encodeOrdinary(text)
  }

  /// Encodes text to tokens, recognizing special tokens in the text.
  public func encodeWithSpecialTokens(_ text: String) -> [Rank] {
    tokenizer.encodeWithSpecialTokens(text)
  }

  /// Decodes tokens to a string.
  public func decode(_ tokens: [Rank]) throws -> String {
    try tokenizer.decode(tokens)
  }

  /// Decodes tokens to a string, replacing invalid UTF-8 with U+FFFD.
  public func decodeLossy(_ tokens: [Rank]) throws -> String {
    try tokenizer.decodeLossy(tokens)
  }

  // MARK: - Parsing Methods

  /// Parses messages from completion tokens.
  public func parseMessagesFromCompletionTokens(
    _ tokens: [Rank],
    role: Role?
  ) throws -> [ChatMessage] {
    let parser = try StreamableParser(encoder: self, role: role)
    for token in tokens {
      try parser.process(token)
    }
    try parser.processEndOfStream()
    return parser.allMessages
  }

  // MARK: - Stop Tokens

  /// Returns the set of token IDs that signal message completion.
  public func stopTokens() throws -> Set<Rank> {
    var result = Set<Rank>()
    for token in stopFormattingTokens {
      let rank = try renderToken(token)
      result.insert(rank)
    }
    return result
  }

  /// Returns stop tokens for assistant actions (excludes generic end token).
  public func stopTokensForAssistantActions() throws -> Set<Rank> {
    var result = Set<Rank>()
    for token in stopFormattingTokensForAssistantActions {
      let rank = try renderToken(token)
      result.insert(rank)
    }
    return result
  }

  // MARK: - Rendering Methods

  /// Renders a conversation to tokens.
  public func renderConversation(
    _ messages: [ChatMessage],
    config: RenderConversationConfig? = nil
  ) throws -> [Rank] {
    var result: [Rank] = []
    try renderConversationInto(messages, into: &result, config: config)
    return result
  }

  /// Renders a conversation for completion, including the next turn prompt.
  public func renderConversationForCompletion(
    _ messages: [ChatMessage],
    nextTurnRole: Role,
    config: RenderConversationConfig? = nil
  ) throws -> [Rank] {
    var result: [Rank] = []
    try renderConversationForCompletionInto(
      messages,
      nextTurnRole: nextTurnRole,
      into: &result,
      config: config
    )
    return result
  }

  /// Renders a conversation for training with proper end tokens.
  public func renderConversationForTraining(
    _ messages: [ChatMessage],
    config: RenderConversationConfig? = nil
  ) throws -> [Rank] {
    var result: [Rank] = []
    try renderConversationInto(messages, into: &result, config: config)

    if let last = messages.last,
       last.author.role == .assistant,
       last.channel == "final",
       !result.isEmpty
    {
      result[result.count - 1] = try renderToken(.endMessageDoneSampling)
    }

    return result
  }

  /// Renders a conversation, appending tokens to an existing array.
  public func renderConversationInto(
    _ messages: [ChatMessage],
    into result: inout [Rank],
    config: RenderConversationConfig? = nil
  ) throws {
    let config = config ?? RenderConversationConfig()

    let hasFunctionTools = messages.contains { message in
      message.content.contains { content in
        if case .developerContent(let dev) = content,
           let tools = dev.tools,
           let functions = tools["functions"]
        {
          return !functions.tools.isEmpty
        }
        return false
      }
    }

    let renderOptions = RenderOptions(hasFunctionTools: hasFunctionTools)

    let lastAssistantIsFinal = messages.reversed().first { msg in
      msg.author.role == .assistant
    }?.channel == "final"

    let shouldDropAnalysis = config.dropsAnalysisAutomatically && lastAssistantIsFinal
    let firstFinalIdx = messages.firstIndex { $0.channel == "final" }

    for (idx, message) in messages.enumerated() {
      if shouldDropAnalysis,
         let firstIdx = firstFinalIdx,
         idx < firstIdx,
         message.channel == "analysis"
      {
        continue
      }

      try renderMessageInto(message, into: &result, options: renderOptions)
    }
  }

  /// Renders a conversation for completion, appending tokens to an existing array.
  public func renderConversationForCompletionInto(
    _ messages: [ChatMessage],
    nextTurnRole: Role,
    into result: inout [Rank],
    config: RenderConversationConfig? = nil
  ) throws {
    try renderConversationInto(messages, into: &result, config: config)
    try renderTokenInto(.start, into: &result)
    try renderTextInto(nextTurnRole.stringValue, into: &result)
  }

  /// Renders a message to tokens.
  public func renderMessage(
    _ message: ChatMessage,
    options: RenderOptions? = nil
  ) throws -> [Rank] {
    var result: [Rank] = []
    try renderMessageInto(message, into: &result, options: options)
    return result
  }

  /// Renders a message, appending tokens to an existing array.
  public func renderMessageInto(
    _ message: ChatMessage,
    into result: inout [Rank],
    options: RenderOptions? = nil
  ) throws {
    let options = options ?? RenderOptions()

    try renderTokenInto(.start, into: &result)

    if message.author.role == .tool {
      guard let name = message.author.name else {
        throw HarmonyEncoderError.toolMissingName
      }
      try renderTextInto(name, into: &result)
    } else {
      try renderTextInto(message.author.role.stringValue, into: &result)
      if let name = message.author.name {
        try renderTextInto(":\(name)", into: &result)
      }
    }

    if let recipient = message.recipient, recipient != "all" {
      try renderTextInto(" to=\(recipient)", into: &result)
    }

    if let channel = message.channel {
      try renderTokenInto(.channel, into: &result)
      try renderTextInto(channel, into: &result)
    }

    if let contentType = message.contentType {
      if let constrainMarker = mappedFormatToken(.constrainedFormat),
         let rest = contentType.stripPrefix(constrainMarker)
      {
        try renderTextInto(" ", into: &result)
        try renderTokenInto(.constrainedFormat, into: &result)
        if !rest.isEmpty {
          try renderTextInto(rest, into: &result)
        }
      } else {
        try renderTextInto(" \(contentType)", into: &result)
      }
    }

    try renderTokenInto(.message, into: &result)

    for content in message.content {
      try renderContentInto(content, into: &result, options: options)
    }

    if message.author.role == .assistant && message.recipient != nil {
      try renderTokenInto(.endMessageAssistantToTool, into: &result)
    } else {
      try renderTokenInto(.endMessage, into: &result)
    }
  }

  private func renderContentInto(
    _ content: ChatContent,
    into result: inout [Rank],
    options: RenderOptions
  ) throws {
    switch content {
    case .text(let text):
      try renderTextInto(text.text, into: &result)
    case .systemContent(let sys):
      try renderSystemContentInto(sys, into: &result, options: options)
    case .developerContent(let dev):
      try renderDeveloperContentInto(dev, into: &result, options: options)
    }
  }

  private func renderSystemContentInto(
    _ sys: SystemContent,
    into result: inout [Rank],
    options: RenderOptions
  ) throws {
    var sections: [String] = []

    var topSection: [String] = []
    if let modelId = sys.modelIdentity {
      topSection.append(modelId)
    }
    if let knowledgeCutoff = sys.knowledgeCutoff {
      topSection.append("Knowledge cutoff: \(knowledgeCutoff)")
    }
    if let startDate = sys.conversationStartDate {
      topSection.append("Current date: \(startDate)")
    }
    if !topSection.isEmpty {
      sections.append(topSection.joined(separator: "\n"))
    }

    if let effort = sys.reasoningEffort {
      let effortStr: String
      switch effort {
      case .low: effortStr = "low"
      case .medium: effortStr = "medium"
      case .high: effortStr = "high"
      }
      sections.append("Reasoning: \(effortStr)")
    }

    if let tools = sys.tools, !tools.isEmpty {
      sections.append(templateToolsSection(tools))
    }

    if let channelConfig = sys.channelConfig,
       !channelConfig.validChannels.isEmpty
    {
      let channelsStr = channelConfig.validChannels.joined(separator: ", ")
      var channelsHeader = "# Valid channels: \(channelsStr)."
      if channelConfig.isChannelRequired {
        channelsHeader.append(" Channel must be included for every message.")
      }
      if options.hasFunctionTools {
        channelsHeader.append("\n")
        channelsHeader.append(
          "Calls to these tools must go to the commentary channel: 'functions'."
        )
      }
      sections.append(channelsHeader)
    }

    let formatted = sections.joined(separator: "\n\n")
    try renderTextInto(formatted, into: &result)
  }

  private func renderDeveloperContentInto(
    _ dev: DeveloperContent,
    into result: inout [Rank],
    options: RenderOptions
  ) throws {
    var sections: [String] = []

    if let instructions = dev.instructions {
      sections.append("# Instructions")
      sections.append(instructions)
    }

    if let tools = dev.tools, !tools.isEmpty {
      sections.append(templateToolsSection(tools))
    }

    let formatted = sections.joined(separator: "\n\n")
    try renderTextInto(formatted, into: &result)
  }

  // MARK: - Helper Methods

  func mappedFormatToken(_ token: FormattingToken) -> String? {
    formatTokenMapping[token]
  }

  func renderToken(_ token: FormattingToken) throws -> Rank {
    guard let mapped = mappedFormatToken(token) else {
      throw RenderTokenError.unmappedToken(token)
    }

    let encoded = tokenizer.encodeWithSpecialTokens(mapped)
    guard encoded.count == 1 else {
      throw RenderTokenError.invalidEncoding(token: token, encoding: encoded)
    }

    return encoded[0]
  }

  private func renderTokenInto(
    _ token: FormattingToken,
    into result: inout [Rank]
  ) throws {
    let rank = try renderToken(token)
    result.append(rank)
  }

  private func renderTextInto(_ text: String, into result: inout [Rank]) throws {
    result.append(contentsOf: tokenizer.encodeOrdinary(text))
  }

  private func templateToolsSection(
    _ tools: OrderedDictionary<String, ToolNamespaceConfig>
  ) -> String {
    var toolSections: [String] = ["# Tools"]

    for (_, nsConfig) in tools {
      var toolSectionContent: [String] = []
      toolSectionContent.append("## \(nsConfig.name)\n")

      if let desc = nsConfig.description {
        let trimmedDesc = desc.trimmingCharacters(in: .whitespacesAndNewlines)
        for line in trimmedDesc.split(separator: "\n", omittingEmptySubsequences: false) {
          if !nsConfig.tools.isEmpty {
            toolSectionContent.append("// \(line)")
          } else {
            toolSectionContent.append(String(line))
          }
        }
      }

      if !nsConfig.tools.isEmpty {
        toolSectionContent.append("namespace \(nsConfig.name) {\n")

        for tool in nsConfig.tools {
          for line in tool.description.split(separator: "\n") {
            toolSectionContent.append("// \(line)")
          }

          if let params = tool.parameters {
            let paramType = jsonSchemaToTypeScript(params, indent: "")
            toolSectionContent.append("type \(tool.name) = (_: \(paramType)) => any;\n")
          } else {
            toolSectionContent.append("type \(tool.name) = () => any;\n")
          }
        }

        toolSectionContent.append("} // namespace \(nsConfig.name)")
      }

      toolSections.append(toolSectionContent.joined(separator: "\n"))
    }

    return toolSections.joined(separator: "\n\n")
  }

  private func jsonSchemaToTypeScript(_ schema: JSONValue, indent: String) -> String {
    func isEnum(_ schema: JSONValue) -> Bool {
      guard case .object(let dict) = schema,
            case .array(let arr)? = dict["enum"],
            !arr.isEmpty
      else {
        return false
      }
      return true
    }

    if case .object(let dict) = schema,
       case .array(let oneOfArray)? = dict["oneOf"]
    {
      var out = ""
      var first = true
      for variant in oneOfArray {
        if !first {
          out.append("\n")
          out.append("\(indent) | ")
        } else {
          out.append("\n\(indent) | ")
          first = false
        }
        var typeStr = jsonSchemaToTypeScript(variant, indent: "\(indent)   ")

        if case .object(let variantDict) = variant,
           case .bool(true)? = variantDict["nullable"],
           !typeStr.contains("null")
        {
          typeStr = "\(typeStr) | null"
        }
        out.append(typeStr)

        var trailingComments: [String] = []
        if case .object(let variantDict) = variant {
          if case .string(let desc)? = variantDict["description"] {
            trailingComments.append(desc)
          }
          if let defaultVal = variantDict["default"] {
            let formattedDefault: String
            if case .string(let str) = defaultVal, !isEnum(variant) {
              formattedDefault = "\"\(str)\""
            } else if case .string(let str) = defaultVal {
              formattedDefault = str
            } else {
              formattedDefault = String(describing: defaultVal)
            }
            trailingComments.append("default: \(formattedDefault)")
          }
        }
        if !trailingComments.isEmpty {
          out.append(" // \(trailingComments.joined(separator: " "))")
        }
      }
      return out
    }

    if case .object(let dict) = schema,
       case .array(let types)? = dict["type"]
    {
      let typeStrings = types.compactMap { type -> String? in
        guard case .string(let typeStr) = type else { return nil }
        return typeStr == "integer" ? "number" : typeStr
      }
      if !typeStrings.isEmpty {
        return typeStrings.joined(separator: " | ")
      }
    }

    guard case .object(let dict) = schema,
          let type = dict["type"]
    else {
      if case .object(let dict) = schema,
         case .array(_)? = dict["oneOf"]
      {
        return "any"
      }
      return "any"
    }

    switch type {
    case .string("object"):
      var out = ""

      if case .string(let desc)? = dict["description"] {
        out.append("\(indent)// \(desc)\n")
      }
      out.append("{\n")

      if case .object(let props)? = dict["properties"] {
        var required = Set<String>()
        if case .array(let reqArray)? = dict["required"] {
          for req in reqArray {
            if case .string(let reqStr) = req {
              required.insert(reqStr)
            }
          }
        }

        for key in props.keys {
          guard let val = props[key] else { continue }

          if case .object(let valDict) = val {
            if case .string(let title)? = valDict["title"] {
              out.append("\(indent)// \(title)\n\(indent)//\n")
            }

            if valDict["oneOf"] == nil {
              if case .string(let desc)? = valDict["description"] {
                out.append("\(indent)// \(desc)\n")
              }
            }

            if case .array(let examples)? = valDict["examples"] {
              if !examples.isEmpty {
                out.append("\(indent)// Examples:\n")
                for ex in examples {
                  if case .string(let exStr) = ex {
                    out.append("\(indent)// - \"\(exStr)\"\n")
                  }
                }
              }
            }
          }

          if case .object(let valDict) = val,
             case .array(let oneOfArray)? = valDict["oneOf"]
          {
            var propertyDesc: String?
            if case .string(let desc)? = valDict["description"] {
              propertyDesc = desc
            }

            var skipPropertyDesc = false
            if let propDescStr = propertyDesc,
               let firstVariant = oneOfArray.first,
               case .object(let firstDict) = firstVariant,
               case .string(let firstDesc)? = firstDict["description"],
               propDescStr == firstDesc
            {
              skipPropertyDesc = true
            }

            var renderedPropertyDescAbove = false
            if !skipPropertyDesc, let propDescStr = propertyDesc {
              out.append("\(indent)// \(propDescStr)\n")
              renderedPropertyDescAbove = true
            }

            if let defaultVal = valDict["default"] {
              let formattedDefault: String
              if case .string(let str) = defaultVal, !isEnum(val) {
                formattedDefault = "\"\(str)\""
              } else if case .string(let str) = defaultVal {
                formattedDefault = str
              } else {
                formattedDefault = String(describing: defaultVal)
              }
              out.append("\(indent)// default: \(formattedDefault)\n")
            }

            let optionalMarker = required.contains(key) ? "" : "?"
            out.append("\(indent)\(key)\(optionalMarker):\n")

            for (i, variant) in oneOfArray.enumerated() {
              out.append("\(indent) | ")
              var typeStr = jsonSchemaToTypeScript(variant, indent: "\(indent)   ")

              if case .object(let variantDict) = variant,
                 case .bool(true)? = variantDict["nullable"],
                 !typeStr.contains("null")
              {
                typeStr = "\(typeStr) | null"
              }
              out.append(typeStr)

              var trailingComments: [String] = []
              if case .object(let variantDict) = variant {
                if i == 0 && renderedPropertyDescAbove {
                  // Skip description for first variant if already rendered above
                } else if case .string(let desc)? = variantDict["description"],
                          desc != propertyDesc
                {
                  trailingComments.append(desc)
                }

                if let defaultVal = variantDict["default"] {
                  let formattedDefault: String
                  if case .string(let str) = defaultVal, !isEnum(variant) {
                    formattedDefault = "\"\(str)\""
                  } else if case .string(let str) = defaultVal {
                    formattedDefault = str
                  } else {
                    formattedDefault = String(describing: defaultVal)
                  }
                  trailingComments.append("default: \(formattedDefault)")
                }
              }
              if !trailingComments.isEmpty {
                out.append(" // \(trailingComments.joined(separator: " "))")
              }
              out.append("\n")
            }
            out.append("\(indent),\n")
            continue
          }

          out.append("\(indent)\(key)")
          out.append(required.contains(key) ? ": " : "?: ")

          var typeStr = jsonSchemaToTypeScript(val, indent: "\(indent)    ")

          if case .object(let valDict) = val,
             case .bool(true)? = valDict["nullable"],
             !typeStr.contains("null")
          {
            typeStr = "\(typeStr) | null"
          }

          out.append(typeStr)
          out.append(",")

          if case .object(let valDict) = val,
             valDict["oneOf"] == nil,
             let defaultVal = valDict["default"]
          {
            let formattedDefault: String
            if case .string(let str) = defaultVal, !isEnum(val) {
              formattedDefault = "\"\(str)\""
            } else if case .string(let str) = defaultVal {
              formattedDefault = str
            } else {
              formattedDefault = String(describing: defaultVal)
            }
            out.append(" // default: \(formattedDefault)")
          }

          out.append("\n")
        }
      }

      out.append("\(indent)}")
      return out

    case .string("string"):
      if case .array(let enumVals)? = dict["enum"] {
        let enums = enumVals.compactMap { val -> String? in
          guard case .string(let str) = val else { return nil }
          return "\"\(str)\""
        }
        if !enums.isEmpty {
          return enums.joined(separator: " | ")
        }
      }
      return "string"

    case .string("number"), .string("integer"):
      return "number"

    case .string("boolean"):
      return "boolean"

    case .string("array"):
      if let items = dict["items"] {
        return "\(jsonSchemaToTypeScript(items, indent: indent))[]"
      }
      return "any[]"

    case .array(let types):
      let typeStrings = types.compactMap { type -> String? in
        guard case .string(let typeStr) = type else { return nil }
        return typeStr == "integer" ? "number" : typeStr
      }
      return typeStrings.isEmpty ? "any" : typeStrings.joined(separator: " | ")

    default:
      return "any"
    }
  }
}
