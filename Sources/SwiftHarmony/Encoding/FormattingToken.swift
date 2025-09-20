//  FormattingToken.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

/// Control tokens that structure the Harmony message format.
///
/// These tokens delimit message boundaries, headers, and special content
/// regions in the tokenized conversation format.
@frozen
public enum FormattingToken: CaseIterable, Sendable {
  /// Marks the beginning of a message header.
  case start
  /// Separates the header from message content.
  case message
  /// Ends a message (generic).
  case endMessage
  /// Ends an assistant message that completed normally.
  case endMessageDoneSampling
  /// Ends an assistant message that's calling a tool.
  case endMessageAssistantToTool
  /// Indicates the model refused the request.
  case refusal
  /// Marks constrained/structured output.
  case constrainedFormat
  /// Separates channel metadata.
  case channel
  /// Begins untrusted (user-provided) content.
  case beginUntrusted
  /// Ends untrusted content region.
  case endUntrusted
  /// Metadata separator.
  case metaSep
  /// End of metadata section.
  case metaEnd

  /// The string representation of this formatting token.
  public var stringValue: String {
    switch self {
    case .start: return "<|start|>"
    case .message: return "<|message|>"
    case .endMessage: return "<|end|>"
    case .endMessageDoneSampling: return "<|return|>"
    case .endMessageAssistantToTool: return "<|call|>"
    case .refusal: return "<|refusal|>"
    case .constrainedFormat: return "<|constrain|>"
    case .channel: return "<|channel|>"
    case .beginUntrusted: return "<|untrusted|>"
    case .endUntrusted: return "<|end_untrusted|>"
    case .metaSep: return "<|channel|>"
    case .metaEnd: return "<|meta_end|>"
    }
  }
}
