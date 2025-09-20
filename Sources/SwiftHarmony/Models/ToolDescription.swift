//  ToolDescription.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

/// Describes a tool that the model can invoke.
///
/// Tools enable the model to perform actions like searching, browsing,
/// or executing code. Each tool has a name, description, and optional
/// JSON Schema defining its parameters.
public struct ToolDescription: Codable, Sendable, Equatable {
  /// The tool's identifier used in function calls.
  public let name: String
  /// A description of what the tool does, shown to the model.
  public let description: String
  /// JSON Schema defining the tool's accepted parameters.
  public let parameters: JSONValue?

  public init(name: String, description: String, parameters: JSONValue? = nil) {
    self.name = name
    self.description = description
    self.parameters = parameters
  }
}

/// Groups related tools under a namespace.
///
/// Tool namespaces organize tools by category (e.g., `"browser"`, `"python"`, `"functions"`).
/// The namespace name is used as a prefix when the model calls tools.
public struct ToolNamespaceConfig: Codable, Sendable, Equatable {
  /// The namespace identifier (e.g., `"browser"`, `"functions"`).
  public let name: String
  /// Instructions shown to the model about how to use tools in this namespace.
  public let description: String?
  /// The tools available in this namespace.
  public let tools: [ToolDescription]

  public init(name: String, description: String? = nil, tools: [ToolDescription]) {
    self.name = name
    self.description = description
    self.tools = tools
  }

  /// A preset browser tool namespace configuration.
  public static var browser: Self {
    ToolNamespaceConfig(
      name: "browser",
      description: """
        Tool for browsing.
        The `cursor` appears in brackets before each browsing display: `[{cursor}]`.
        Cite information from the tool using the following format:
        `【{cursor}†L{line_start}(-L{line_end})?】`, for example: `【6†L9-L11】` or `【8†L3】`.
        Do not quote more than 10 words directly from the tool output.
        sources=web (default: web)
        """,
      tools: [
        ToolDescription(
          name: "search",
          description: "Searches for information related to `query` and displays `topn` results.",
          parameters: .object([
            "type": "object",
            "properties": .object([
              "query": .object(["type": "string"]),
              "topn": .object(["type": "number", "default": 10]),
              "source": .object(["type": "string"]),
            ]),
            "required": .array(["query"]),
          ])
        ),
        ToolDescription(
          name: "open",
          description: """
            Opens the link `id` from the page indicated by `cursor` starting at line number \
            `loc`, showing `num_lines` lines.
            Valid link ids are displayed with the formatting: `【{id}†.*】`.
            If `cursor` is not provided, the most recent page is implied.
            If `id` is a string, it is treated as a fully qualified URL associated with `source`.
            If `loc` is not provided, the viewport will be positioned at the beginning of the \
            document or centered on the most relevant passage, if available.
            Use this function without `id` to scroll to a new location of an opened page.
            """,
          parameters: .object([
            "type": "object",
            "properties": .object([
              "id": .object([
                "type": .array(["number", "string"]),
                "default": -1,
              ]),
              "cursor": .object(["type": "number", "default": -1]),
              "loc": .object(["type": "number", "default": -1]),
              "num_lines": .object(["type": "number", "default": -1]),
              "view_source": .object(["type": "boolean", "default": false]),
              "source": .object(["type": "string"]),
            ]),
          ])
        ),
        ToolDescription(
          name: "find",
          description:
            "Finds exact matches of `pattern` in the current page, or the page given by `cursor`.",
          parameters: .object([
            "type": "object",
            "properties": .object([
              "pattern": .object(["type": "string"]),
              "cursor": .object(["type": "number", "default": -1]),
            ]),
            "required": .array(["pattern"]),
          ])
        ),
      ]
    )
  }

  /// A preset Python tool namespace configuration.
  public static var python: Self {
    ToolNamespaceConfig(
      name: "python",
      description: """
        Use this tool to execute Python code in your chain of thought. The code will not be \
        shown to the user. This tool should be used for internal reasoning, but not for code \
        that is intended to be visible to the user (e.g. when creating plots, tables, or files).

        When you send a message containing Python code to python, it will be executed in a \
        stateful Jupyter notebook environment. python will respond with the output of the \
        execution or time out after 120.0 seconds. The drive at '/mnt/data' can be used to \
        save and persist user files. Internet access for this session is UNKNOWN. Depends on \
        the cluster.
        """,
      tools: []
    )
  }
}
