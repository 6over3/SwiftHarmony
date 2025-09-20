//  HarmonyFormat.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

/// The available Harmony formats.
@frozen
public enum HarmonyFormat: String, CaseIterable, Sendable {
  case harmonyGptOss = "HarmonyGptOss"

  public var description: String { rawValue }
}
