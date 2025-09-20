//  TokenEncoding.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

/// BPE token encodings compatible with OpenAI's tiktoken library.
///
/// Each encoding uses a different vocabulary optimized for specific models:
/// - `o200kBase`: The 200k token vocabulary for GPT-4o models.
/// - `o200kHarmony`: Extended o200k vocabulary with Harmony formatting tokens (used by GPT-OSS).
/// - `cl100kBase`: The 100k token vocabulary for GPT-4 and GPT-3.5-turbo.
@frozen
public enum TokenEncoding: String, CaseIterable, Sendable {
  /// The 200k vocabulary for GPT-4o models.
  case o200kBase = "o200k_base"
  /// Extended 200k vocabulary with Harmony formatting tokens.
  ///
  /// This is the encoding used by GPT-OSS.
  case o200kHarmony = "o200k_harmony"
  /// The 100k vocabulary for GPT-4 and GPT-3.5-turbo.
  case cl100kBase = "cl100k_base"

  /// The string identifier for this encoding.
  public var name: String { rawValue }

  /// Creates an encoding from its string name.
  public init?(name: String) {
    self.init(rawValue: name)
  }

  var vocabFileName: String {
    switch self {
    case .o200kBase, .o200kHarmony:
      return "o200k_base.tiktoken"
    case .cl100kBase:
      return "cl100k_base.tiktoken"
    }
  }

  var expectedHash: String {
    switch self {
    case .o200kBase, .o200kHarmony:
      return "446a9538cb6c348e3516120d7c08b09f57c36495e2acfffe59a5bf8b0cfb1a2d"
    case .cl100kBase:
      return "223921b76ee99bde995b7ff738513eef100fb51d18c93597a113bcffe865b2a7"
    }
  }

  var specialTokensList: [(String, Rank)] {
    switch self {
    case .o200kBase:
      return []
    case .o200kHarmony:
      return [
        ("<|startoftext|>", 199998),
        ("<|endoftext|>", 199999),
        ("<|reserved_200000|>", 200000),
        ("<|reserved_200001|>", 200001),
        ("<|return|>", 200002),
        ("<|constrain|>", 200003),
        ("<|reserved_200004|>", 200004),
        ("<|channel|>", 200005),
        ("<|start|>", 200006),
        ("<|end|>", 200007),
        ("<|message|>", 200008),
        ("<|reserved_200009|>", 200009),
        ("<|reserved_200010|>", 200010),
        ("<|reserved_200011|>", 200011),
        ("<|call|>", 200012),
        ("<|reserved_200013|>", 200013),
      ]
    case .cl100kBase:
      return [
        ("<|endoftext|>", 100257),
        ("<|fim_prefix|>", 100258),
        ("<|fim_middle|>", 100259),
        ("<|fim_suffix|>", 100260),
        ("<|endofprompt|>", 100276),
      ]
    }
  }

  var pattern: String {
    switch self {
    case .o200kBase, .o200kHarmony:
      return [
        #"[^\r\n\p{L}\p{N}]?[\p{Lu}\p{Lt}\p{Lm}\p{Lo}\p{M}]*[\p{Ll}\p{Lm}\p{Lo}\p{M}]+(?i:'s|'t|'re|'ve|'m|'ll|'d)?"#,
        #"[^\r\n\p{L}\p{N}]?[\p{Lu}\p{Lt}\p{Lm}\p{Lo}\p{M}]+[\p{Ll}\p{Lm}\p{Lo}\p{M}]*(?i:'s|'t|'re|'ve|'m|'ll|'d)?"#,
        #"\p{N}{1,3}"#,
        #" ?[^\s\p{L}\p{N}]+[\r\n/]*"#,
        #"\s*[\r\n]+"#,
        #"\s+(?!\S)"#,
        #"\s+"#,
      ].joined(separator: "|")
    case .cl100kBase:
      return [
        #"(?i:'s|'t|'re|'ve|'m|'ll|'d)"#,
        #"[^\r\n\p{L}\p{N}]?\p{L}+"#,
        #"\p{N}{1,3}"#,
        #" ?[^\s\p{L}\p{N}]+[\r\n]*"#,
        #"\s*[\r\n]+"#,
        #"\s+(?!\S)"#,
        #"\s+"#,
      ].joined(separator: "|")
    }
  }
}
