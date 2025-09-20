//  BytePairEncoder.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

import CryptoKit
import Foundation

// MARK: - BytePairEncoder

/// A byte-pair encoding tokenizer for converting text to and from token sequences.
final class BytePairEncoder: @unchecked Sendable {
  private let encoder: [Data: Rank]
  private let specialTokensEncoder: [String: Rank]
  private let decoder: [Rank: Data]
  private let specialTokensDecoder: [Rank: Data]
  private let regex: Regex<AnyRegexOutput>
  private let specialRegex: Regex<AnyRegexOutput>

  /// Creates a new BytePairEncoder tokenizer.
  ///
  /// - Parameters:
  ///   - encoder: The byte sequence to token ID mapping.
  ///   - specialTokensEncoder: The special token string to token ID mapping.
  ///   - pattern: The regex pattern for tokenization.
  /// - Throws: `TikTokenError.encoderCreationFailed` if creation fails.
  init(
    encoder: [Data: Rank],
    specialTokensEncoder: [String: Rank],
    pattern: String
  ) throws {
    self.encoder = encoder
    self.specialTokensEncoder = specialTokensEncoder

    var decoder: [Rank: Data] = [:]
    for (key, value) in encoder {
      decoder[value] = key
    }
    self.decoder = decoder

    var specialDecoder: [Rank: Data] = [:]
    for (key, value) in specialTokensEncoder {
      specialDecoder[value] = Data(key.utf8)
    }
    self.specialTokensDecoder = specialDecoder

    self.regex = try Regex("(?i)" + pattern)

    let specialPattern = specialTokensEncoder.keys
      .map { NSRegularExpression.escapedPattern(for: $0) }
      .joined(separator: "|")

    self.specialRegex = specialPattern.isEmpty
      ? try Regex("(?!.*)")
      : try Regex(specialPattern)

    guard encoder.count == decoder.count else {
      throw TikTokenError.encoderCreationFailed(
        "Encoder and decoder must be of equal length; maybe you had duplicate token indices?"
      )
    }
  }

  /// Creates a tokenizer for the specified encoding.
  ///
  /// Loads the vocabulary from bundled resources and verifies data integrity.
  ///
  /// - Parameter encoding: The encoding to load.
  /// - Throws: `TikTokenError` if the vocabulary cannot be loaded.
  convenience init(encoding: TokenEncoding) throws {
    guard let url = Bundle.module.url(forResource: encoding.vocabFileName, withExtension: nil) else {
      throw TikTokenError.bundleResourceNotFound(encoding.vocabFileName)
    }
    let vocabData = try Data(contentsOf: url)
    let encoder = try loadTikTokenVocab(from: vocabData, expectedHash: encoding.expectedHash)

    var specialTokens: [(String, Rank)] = encoding.specialTokensList

    switch encoding {
    case .o200kHarmony:
      specialTokens.append(contentsOf: (200014...201088).map { id in
        ("<|reserved_\(id)|>", Rank(id))
      })
    case .o200kBase:
      specialTokens.append(contentsOf: (199998...201088).map { id in
        ("<|reserved_\(id)|>", Rank(id))
      })
    case .cl100kBase:
      break
    }

    try self.init(
      encoder: encoder,
      specialTokensEncoder: Dictionary(uniqueKeysWithValues: specialTokens),
      pattern: encoding.pattern
    )
  }

  // MARK: - Encoding

  /// Encodes text into a sequence of token IDs.
  ///
  /// Special tokens in the text are only encoded if they appear in `allowedSpecial`.
  /// Use ``encodeWithSpecialTokens(_:)`` to allow all special tokens, or
  /// ``encodeOrdinary(_:)`` to treat all text as literal (no special tokens).
  ///
  /// - Parameters:
  ///   - text: The text to tokenize.
  ///   - allowedSpecial: Special token strings to recognize (e.g., `["<|endoftext|>"]`).
  /// - Returns: The token IDs and the number of tokens in the final text segment.
  func encode(
    _ text: String,
    allowedSpecial: Set<String> = []
  ) -> (tokens: [Rank], lastPieceTokenLen: Int) {
    var result: [Rank] = []
    var startIndex = text.startIndex
    var lastPieceTokenLen = 0

    while startIndex < text.endIndex {
      var nextSpecialMatch: Regex<AnyRegexOutput>.Match?
      var searchIndex = startIndex

      while searchIndex < text.endIndex {
        if let match = text[searchIndex...].firstMatch(of: specialRegex) {
          let matchText = String(match.output[0].substring!)
          if allowedSpecial.contains(matchText) {
            nextSpecialMatch = match
            break
          }
          searchIndex = text.index(after: match.range.lowerBound)
        } else {
          break
        }
      }

      let endIndex = nextSpecialMatch?.range.lowerBound ?? text.endIndex

      if startIndex < endIndex {
        let searchSubstring = text[startIndex..<endIndex]
        let matches = searchSubstring.matches(of: regex)

        for match in matches {
          let piece = String(match.output[0].substring!)
          let pieceData = Data(piece.utf8)

          if let token = encoder[pieceData] {
            lastPieceTokenLen = 1
            result.append(token)
          } else {
            let tokens = bytePairEncode(pieceData, ranks: encoder)
            lastPieceTokenLen = tokens.count
            result.append(contentsOf: tokens)
          }
        }
      }

      if let specialMatch = nextSpecialMatch {
        let specialText = String(specialMatch.output[0].substring!)
        if let token = specialTokensEncoder[specialText] {
          result.append(token)
          startIndex = specialMatch.range.upperBound
          lastPieceTokenLen = 0
        }
      } else {
        break
      }
    }

    return (result, lastPieceTokenLen)
  }

  /// Encodes text, treating all content as literal (special tokens are not recognized).
  func encodeOrdinary(_ text: String) -> [Rank] {
    var result: [Rank] = []
    let matches = text.matches(of: regex)

    for match in matches {
      let piece = String(match.output[0].substring!)
      let pieceData = Data(piece.utf8)

      if let token = encoder[pieceData] {
        result.append(token)
      } else {
        result.append(contentsOf: bytePairEncode(pieceData, ranks: encoder))
      }
    }

    return result
  }

  /// Encodes text, recognizing and encoding all special tokens.
  func encodeWithSpecialTokens(_ text: String) -> [Rank] {
    let allowedSpecial = Set(specialTokensEncoder.keys)
    return encode(text, allowedSpecial: allowedSpecial).tokens
  }

  // MARK: - Decoding

  /// Decodes token IDs to their raw byte representation.
  func decodeBytes(_ tokens: [Rank]) throws -> Data {
    var result = Data()

    for token in tokens {
      if let bytes = decoder[token] {
        result.append(bytes)
      } else if let bytes = specialTokensDecoder[token] {
        result.append(bytes)
      } else {
        throw TikTokenError.decodeKeyError(token: token)
      }
    }

    return result
  }

  /// Decodes tokens to a string. Throws if the result is not valid UTF-8.
  func decode(_ tokens: [Rank]) throws -> String {
    let bytes = try decodeBytes(tokens)
    guard let string = String(data: bytes, encoding: .utf8) else {
      throw TikTokenError.decodeError(message: "Invalid UTF-8 sequence")
    }
    return string
  }

  /// Decodes tokens to a string, replacing invalid UTF-8 with U+FFFD.
  func decodeLossy(_ tokens: [Rank]) throws -> String {
    let bytes = try decodeBytes(tokens)
    return String(decoding: bytes, as: UTF8.self)
  }

  // MARK: - Special Tokens

  /// The set of special token strings recognized by this tokenizer.
  var specialTokens: Set<String> {
    Set(specialTokensEncoder.keys)
  }

  /// Returns whether the given token ID represents a special token.
  func isSpecialToken(_ token: Rank) -> Bool {
    specialTokensDecoder[token] != nil
  }
}

// MARK: - Byte Pair Encoding

private func bytePairEncode(_ piece: Data, ranks: [Data: Rank]) -> [Rank] {
  if piece.count == 1 {
    return [ranks[piece]!]
  }

  let parts = bytePairMerge(ranks: ranks, piece: piece)
  var result: [Rank] = []

  for i in 0..<(parts.count - 1) {
    let start = parts[i].0
    let end = parts[i + 1].0
    let subdata = piece[start..<end]
    result.append(ranks[subdata]!)
  }

  return result
}

private func bytePairMerge(ranks: [Data: Rank], piece: Data) -> [(Int, Rank)] {
  var parts: [(Int, Rank)] = []
  var minRank = (rank: Rank.max, index: Int.max)

  for i in 0..<(piece.count - 1) {
    let pair = piece[i..<(i + 2)]
    let rank = ranks[pair] ?? Rank.max
    if rank < minRank.rank {
      minRank = (rank, i)
    }
    parts.append((i, rank))
  }
  parts.append((piece.count - 1, Rank.max))
  parts.append((piece.count, Rank.max))

  func getRank(at index: Int) -> Rank {
    guard index + 3 < parts.count else { return Rank.max }
    let start = parts[index].0
    let end = parts[index + 3].0
    let subdata = piece[start..<end]
    return ranks[subdata] ?? Rank.max
  }

  while minRank.rank != Rank.max {
    let i = minRank.index

    if i > 0 {
      parts[i - 1].1 = getRank(at: i - 1)
    }
    parts[i].1 = getRank(at: i)
    parts.remove(at: i + 1)

    minRank = (Rank.max, Int.max)
    for (idx, part) in parts[..<(parts.count - 1)].enumerated() {
      if part.1 < minRank.rank {
        minRank = (part.1, idx)
      }
    }
  }

  return parts
}

// MARK: - Vocab Loading

private func loadTikTokenVocab(from data: Data, expectedHash: String?) throws -> [Data: Rank] {
  var hasher: SHA256?
  if expectedHash != nil {
    hasher = SHA256()
  }

  var bpeRanks: [Data: Rank] = [:]
  let lines = String(data: data, encoding: .utf8)?.components(separatedBy: .newlines) ?? []

  for (lineNo, line) in lines.enumerated() {
    guard !line.isEmpty else { continue }

    if var h = hasher {
      h.update(data: Data((line + "\n").utf8))
      hasher = h
    }

    let parts = line.split(separator: " ", maxSplits: 1)
    guard parts.count == 2 else {
      throw TikTokenError.invalidVocabFile(
        "Expected token and rank at line \(lineNo + 1)"
      )
    }

    guard let tokenBytes = Data(base64Encoded: String(parts[0])) else {
      throw TikTokenError.invalidVocabFile(
        "Failed to decode base64 token at line \(lineNo + 1)"
      )
    }

    guard let rank = Rank(parts[1]) else {
      throw TikTokenError.invalidVocabFile(
        "Failed to parse rank at line \(lineNo + 1)"
      )
    }

    bpeRanks[tokenBytes] = rank
  }

  if let expectedHash = expectedHash, let hasher = hasher {
    let computedHash = hasher.finalize().map { String(format: "%02x", $0) }.joined()
    guard computedHash == expectedHash else {
      throw TikTokenError.hashMismatch(expected: expectedHash, computed: computedHash)
    }
  }

  return bpeRanks
}
