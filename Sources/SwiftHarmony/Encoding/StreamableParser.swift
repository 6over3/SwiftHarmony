//  StreamableParser.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

import Foundation

/// Incrementally parses a stream of tokens into structured messages.
///
/// Use `StreamableParser` to process tokens as they arrive from a language model,
/// converting them back into ``ChatMessage`` objects. The parser handles incomplete
/// UTF-8 sequences and maintains state across multiple `process(_:)` calls.
///
/// ```swift
/// let parser = try StreamableParser(encoder: encoder, role: .assistant)
/// for token in tokenStream {
///     try parser.process(token)
///     if let delta = parser.currentContentDelta {
///         print(delta, terminator: "")
///     }
/// }
/// try parser.processEndOfStream()
/// let messages = parser.allMessages
/// ```
public final class StreamableParser {
  private let encoder: HarmonyEncoder
  private var nextRole: Role?
  private var tokens: [Rank] = []
  private var messages: [ChatMessage] = []
  private var state: StreamState
  private let stopTokens: Set<Rank>
  private var lastContentDelta: String?
  private var undecodedTokens: [Rank] = []
  private var undecodedBytes: [UInt8] = []
  private var decodedContent: String = ""
  private let strict: Bool

  /// The possible states of the stream parser.
  enum StreamState {
    case expectStart
    case header(headerTokens: [Rank])
    case content(header: ParsedHeader)
  }

  /// Creates a parser for streaming token sequences into messages.
  ///
  /// - Parameters:
  ///   - encoder: The Harmony encoder to use for parsing.
  ///   - role: The expected role for the first message, if known ahead of time.
  ///   - strict: When `true`, throws on unexpected tokens instead of recovering.
  public init(encoder: HarmonyEncoder, role: Role? = nil, strict: Bool = false) throws {
    self.encoder = encoder
    self.stopTokens = try encoder.stopTokens()
    self.strict = strict

    if let role = role {
      self.nextRole = role
      self.state = .header(headerTokens: [])
    } else {
      self.nextRole = nil
      self.state = .expectStart
    }
  }

  /// Processes a single token from the stream.
  public func process(_ token: Rank) throws {
    try processNext(token)
  }

  /// Signals the end of the token stream and finalizes parsing.
  public func processEndOfStream() throws {
    try processNext(nil)
  }

  private func processNext(_ token: Rank?) throws {
    if let token = token {
      tokens.append(token)
    }

    switch state {
    case .expectStart:
      let start = try encoder.renderToken(.start)
      if let token = token {
        if token == start {
          state = .header(headerTokens: [])
        } else {
          throw HarmonyEncoderError.unexpectedToken(
            expected: "start token \(start)",
            got: "\(token)"
          )
        }
      }

    case .header(var headerTokens):
      let msgTok = try encoder.renderToken(.message)
      if let token = token {
        if token == msgTok {
          let header = try parseHeaderFromTokens(headerTokens, role: nextRole)
          nextRole = nil
          decodedContent = ""
          state = .content(header: header)
        } else if stopTokens.contains(token) {
          // Stop token without message token - handle missing <|message|>
          if strict {
            throw HarmonyEncoderError.unexpectedHeaderTokens(["missing <|message|> token"])
          }
          // In non-strict mode, parse header with parseRecipientAndType=false
          // so that remaining text becomes content, not recipient/contentType
          guard let role = nextRole else {
            throw HarmonyEncoderError.missingRole
          }
          let decoded = try encoder.tokenizer.decodeLossy(headerTokens)
          let (header, remainingContent) = try parseHeaderFromString(
            decoded,
            role: role,
            parseRecipientAndType: false
          )
          let text = remainingContent ?? ""
          let message = ChatMessage(
            author: header.author,
            recipient: header.recipient,
            content: [.text(TextContent(text: text))],
            channel: header.channel,
            contentType: header.contentType
          )
          messages.append(message)
          nextRole = nil
          state = .expectStart
        } else {
          headerTokens.append(token)
          state = .header(headerTokens: headerTokens)
        }
      } else {
        throw HarmonyEncoderError.unexpectedEOS(
          "while waiting for message header to complete"
        )
      }

    case .content(let header):
      let isEOS: Bool

      if let token = token {
        if stopTokens.contains(token) {
          isEOS = true
        } else {
          undecodedTokens.append(token)

          // Try to decode the accumulated undecoded tokens to bytes
          if let decodedBytes = try? encoder.tokenizer.decodeBytes(undecodedTokens) {
            // Successfully got bytes - add to byte buffer
            undecodedBytes.append(contentsOf: decodedBytes)

            // Try strict UTF-8 decoding of all accumulated bytes
            if let decodedStr = String(bytes: undecodedBytes, encoding: .utf8) {
              // Complete valid UTF-8 sequence
              lastContentDelta = decodedStr
              decodedContent += decodedStr
              undecodedBytes.removeAll()
            } else {
              // Invalid or incomplete UTF-8 - find the valid portion
              let (validUpTo, errorLen) = try findUtf8Boundary(undecodedBytes)

              var contentDelta = ""

              // Emit valid prefix if any
              if validUpTo > 0 {
                let validBytes = Array(undecodedBytes.prefix(validUpTo))
                if let validStr = String(bytes: validBytes, encoding: .utf8) {
                  contentDelta = validStr
                }
                undecodedBytes.removeFirst(validUpTo)
              }

              // Handle error vs incomplete
              if let errorLen = errorLen {
                // Invalid byte sequence - emit replacement character
                contentDelta += "\u{FFFD}"
                undecodedBytes.removeFirst(errorLen)
              } else {
                // Incomplete sequence - wait for more bytes
                if contentDelta.isEmpty {
                  lastContentDelta = nil
                }
              }

              if !contentDelta.isEmpty {
                lastContentDelta = contentDelta
                decodedContent += contentDelta
              }
            }

            // Always clear undecoded tokens after successful decode_bytes
            undecodedTokens.removeAll()
          } else {
            // Bytes not yet valid, wait for the next token
            lastContentDelta = nil
          }

          isEOS = false
        }
      } else {
        isEOS = true
      }

      if isEOS {
        // Handle any remaining undecoded tokens/bytes
        var remainingText = ""
        if !undecodedTokens.isEmpty {
          remainingText = (try? encoder.tokenizer.decodeLossy(undecodedTokens)) ?? "\u{FFFD}"
        }
        if !undecodedBytes.isEmpty {
          // Remaining incomplete bytes - decode lossily
          remainingText += String(decoding: undecodedBytes, as: UTF8.self)
        }

        let text = decodedContent + remainingText
        let message = ChatMessage(
          author: header.author,
          recipient: header.recipient,
          content: [.text(TextContent(text: text))],
          channel: header.channel,
          contentType: header.contentType
        )
        messages.append(message)
        state = .expectStart
        lastContentDelta = nil
        decodedContent = ""
        undecodedTokens.removeAll()
        undecodedBytes.removeAll()
      } else {
        state = .content(header: header)
      }
    }
  }

  /// Finds the UTF-8 boundary in the given bytes.
  ///
  /// - Returns: A tuple of (validUpTo, errorLen) where:
  ///   - validUpTo: number of bytes that form valid UTF-8
  ///   - errorLen: if non-nil, number of invalid bytes at position validUpTo; if nil, incomplete sequence
  private func findUtf8Boundary(_ bytes: [UInt8]) throws -> (Int, Int?) {
    if #available(macOS 26.0, iOS 26.0, tvOS 26.0, watchOS 26.0, visionOS 26.0, *) {
      do {
        _ = try UTF8Span(validating: bytes.span)
        return (bytes.count, nil)
      } catch let error  {
        let validUpTo = error.byteOffsets.lowerBound
        let errorLength = error.byteOffsets.count

        // truncatedScalar at end means incomplete sequence - need more bytes
        if error.kind == .truncatedScalar && error.byteOffsets.upperBound == bytes.count {
          return (validUpTo, nil)
        }
        return (validUpTo, errorLength)
      }
    }

    var index = 0

    while index < bytes.count {
      let byte = bytes[index]

      // Determine expected sequence length from lead byte
      let sequenceLength: Int
      switch byte {
      case 0x00...0x7F: sequenceLength = 1  // ASCII
      case 0xC2...0xDF: sequenceLength = 2  // 2-byte sequence
      case 0xE0...0xEF: sequenceLength = 3  // 3-byte sequence
      case 0xF0...0xF4: sequenceLength = 4  // 4-byte sequence
      default:
        // Invalid lead byte (includes C0, C1, F5-FF, and continuation bytes 80-BF)
        return (index, 1)
      }

      // Check if we have enough bytes for the sequence
      if index + sequenceLength > bytes.count {
        return (index, nil)  // Incomplete sequence, need more bytes
      }

      // Validate continuation bytes
      var validContinuations = 0
      for i in 1..<sequenceLength {
        if UTF8.isContinuation(bytes[index + i]) {
          validContinuations += 1
        } else {
          break
        }
      }

      if validContinuations < sequenceLength - 1 {
        return (index, 1 + validContinuations)  // Missing continuation byte
      }

      // Verify the sequence decodes to a valid scalar (catches overlong encodings, surrogates)
      let sequenceBytes = Array(bytes[index..<(index + sequenceLength)])
      if String(bytes: sequenceBytes, encoding: .utf8) != nil {
        index += sequenceLength
      } else {
        return (index, sequenceLength)  // Invalid sequence
      }
    }

    return (index, nil)  // All bytes valid
  }

  /// Parses header metadata from a string.
  ///
  /// - Parameters:
  ///   - headerString: The header string to parse.
  ///   - role: The expected role, if known.
  ///   - parseRecipientAndType: If `true`, parses recipient and content type from
  ///     whitespace-separated tokens (normal header parsing). If `false`, treats all
  ///     remaining text after extracting channel as content (for malformed messages).
  /// - Returns: A tuple of the parsed header and any remaining content.
  private func parseHeaderFromString(
    _ headerString: String,
    role: Role?,
    parseRecipientAndType: Bool
  ) throws -> (ParsedHeader, String?) {
    var headerString = headerString

    var channel: String?
    if let channelMarker = encoder.mappedFormatToken(.channel),
       let idx = headerString.range(of: channelMarker)
    {
      let afterMarker = String(headerString[idx.upperBound...])
      let channelEnd = afterMarker.firstIndex { $0.isWhitespace || $0 == "<" }
        ?? afterMarker.endIndex
      let channelValue = String(afterMarker[..<channelEnd])

      if !channelValue.isEmpty {
        channel = channelValue
      }

      headerString = String(headerString[..<idx.lowerBound])
        + String(afterMarker[channelEnd...])
    }

    headerString = headerString.trimmingCharacters(in: .whitespaces)

    if let constrainMarker = encoder.mappedFormatToken(.constrainedFormat) {
      headerString = headerString.replacingOccurrences(
        of: constrainMarker,
        with: " \(constrainMarker)"
      ).trimmingCharacters(in: .whitespaces)
    }

    var parts = headerString.split(separator: " ", omittingEmptySubsequences: true)
      .map(String.init)

    let parsedRole: Role
    var roleString: String?

    if let role = role {
      parsedRole = role
      if let first = parts.first, first == role.stringValue {
        parts.removeFirst()
      }
    } else {
      guard let first = parts.first else {
        return (
          ParsedHeader(
            author: Author(role: .assistant),
            recipient: nil,
            channel: channel,
            contentType: nil
          ),
          nil
        )
      }

      roleString = first

      if let role = Role(rawValue: first) {
        parsedRole = role
        parts.removeFirst()
      } else {
        if parts.count > 1 || (parts.count == 1 && parts[0].starts(with: "to=")) {
          parsedRole = .tool
          parts.removeFirst()
        } else {
          // Unknown role - return error via exception
          throw HarmonyEncoderError.unknownRole(first)
        }
      }
    }

    var recipient: String?
    var contentType: String?
    var remainingContent: String?

    if parseRecipientAndType && !parts.isEmpty {
      let lastPart = parts.removeLast()

      if let stripped = lastPart.stripPrefix("to=") {
        // The header contains a recipient but *no* content-type.
        recipient = stripped
      } else if parts.isEmpty {
        // Only one part total (after potential role removal) and it doesn't start
        // with "to=" => interpret it as a standalone recipient.
        recipient = lastPart
      } else {
        // More than one token and the last one is not a recipient -> treat as content-type.
        contentType = lastPart

        // After removing the content-type there may be exactly one token describing the recipient.
        if let rawRecipient = parts.popLast() {
          recipient = rawRecipient.stripPrefix("to=") ?? rawRecipient
        }
      }

      // Any remaining parts are content (not header metadata)
      if !parts.isEmpty {
        remainingContent = parts.joined(separator: " ")
      }
    } else {
      // Treat all remaining parts as content when not parsing recipient and content type
      if !parts.isEmpty {
        remainingContent = parts.joined(separator: " ")
      }
    }

    let author: Author
    if parsedRole == .tool {
      author = Author(role: parsedRole, name: roleString)
    } else {
      author = Author(role: parsedRole)
    }

    return (
      ParsedHeader(
        author: author,
        recipient: recipient,
        channel: channel,
        contentType: contentType
      ),
      remainingContent
    )
  }

  /// Parses header metadata from tokens.
  ///
  /// - Parameters:
  ///   - headerTokens: The header tokens to parse.
  ///   - role: The expected role, if known.
  /// - Returns: The parsed header.
  private func parseHeaderFromTokens(
    _ headerTokens: [Rank],
    role: Role?
  ) throws -> ParsedHeader {
    let headerString = try encoder.tokenizer.decode(headerTokens)
    let (header, remainingContent) = try parseHeaderFromString(
      headerString,
      role: role,
      parseRecipientAndType: true
    )

    if let remaining = remainingContent {
      throw HarmonyEncoderError.unexpectedHeaderTokens([remaining])
    }

    return header
  }

  // MARK: - Public Accessors

  /// Returns the accumulated content text for the current message being parsed.
  public func currentContent() throws -> String {
    switch state {
    case .content:
      var content = decodedContent
      if !undecodedBytes.isEmpty {
        content += String(decoding: undecodedBytes, as: UTF8.self)
      }
      return content
    default:
      return ""
    }
  }

  /// The role of the message currently being parsed.
  public var currentRole: Role? {
    switch state {
    case .content(let header):
      return header.author.role
    default:
      return nextRole
    }
  }

  /// The content type of the message currently being parsed.
  public var currentContentType: String? {
    switch state {
    case .content(let header):
      return header.contentType
    default:
      return nil
    }
  }

  /// The recipient of the message currently being parsed.
  public var currentRecipient: String? {
    switch state {
    case .content(let header):
      return header.recipient
    default:
      return nil
    }
  }

  /// The channel of the message currently being parsed.
  public var currentChannel: String? {
    switch state {
    case .content(let header):
      return header.channel
    default:
      return nil
    }
  }

  /// All messages that have been fully parsed so far.
  public var allMessages: [ChatMessage] { messages }
  /// All tokens that have been processed so far.
  public var allTokens: [Rank] { tokens }
  /// The text decoded from the most recently processed token, if any.
  public var currentContentDelta: String? { lastContentDelta }
}

