//  TikTokenError.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

import Foundation

/// Errors that can occur during tokenization operations.
public enum TikTokenError: Error, LocalizedError {
  case unknownEncoding(String)
  case invalidVocabFile(String)
  case encoderCreationFailed(String)
  case decodeKeyError(token: Rank)
  case decodeError(message: String)
  case hashMismatch(expected: String, computed: String)
  case bundleResourceNotFound(String)

  public var errorDescription: String? {
    switch self {
    case .unknownEncoding(let name):
      return "Unknown encoding name: \(name)"
    case .invalidVocabFile(let message):
      return "Invalid tiktoken vocab file: \(message)"
    case .encoderCreationFailed(let message):
      return "Failed to create encoder: \(message)"
    case .decodeKeyError(let token):
      return "Invalid token for decoding: \(token)"
    case .decodeError(let message):
      return "Could not decode tokens: \(message)"
    case .hashMismatch(let expected, let computed):
      return "Hash mismatch - expected: \(expected), computed: \(computed)"
    case .bundleResourceNotFound(let name):
      return "Bundle resource not found: \(name)"
    }
  }
}
