//  HarmonyEncoderError.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

import Foundation

/// Errors that can occur when rendering formatting tokens.
public enum RenderTokenError: Error, LocalizedError {
  case unmappedToken(FormattingToken)
  case invalidEncoding(token: FormattingToken, encoding: [Rank])

  public var errorDescription: String? {
    switch self {
    case .unmappedToken(let token):
      return "Tried to render unmapped formatting token \(token)"
    case .invalidEncoding(let token, let encoding):
      return "Expected encoding of formatting token \(token) to be a single token, " +
        "but got \(encoding)"
    }
  }
}

/// Errors that can occur during Harmony encoding operations.
public enum HarmonyEncoderError: Error, LocalizedError {
  case toolMissingName
  case unexpectedToken(expected: String, got: String)
  case unexpectedEOS(String)
  case missingRole
  case unknownRole(String)
  case unexpectedHeaderTokens([String])

  public var errorDescription: String? {
    switch self {
    case .toolMissingName:
      return "Tools should have a name"
    case .unexpectedToken(let expected, let got):
      return "Unexpected token \(got) while expecting \(expected)"
    case .unexpectedEOS(let context):
      return "Unexpected EOS \(context)"
    case .missingRole:
      return "Message header did not contain a role"
    case .unknownRole(let role):
      return "Unknown role: \(role)"
    case .unexpectedHeaderTokens(let tokens):
      return "Unexpected tokens remaining in message header: \(tokens)"
    }
  }
}
