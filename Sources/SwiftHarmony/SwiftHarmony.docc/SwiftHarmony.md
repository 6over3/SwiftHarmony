# ``SwiftHarmony``

Encode conversations as tokens for language model inference.

## Overview

Use SwiftHarmony to convert structured conversations into token sequences that language models consume, and to parse token streams back into messages.

```swift
let encoder = try HarmonyEncoder(.harmonyGptOss)

let messages = [
    ChatMessage(role: .system, text: "You are a helpful assistant."),
    ChatMessage(role: .user, text: "What is the capital of France?")
]

let tokens = try encoder.renderConversationForCompletion(
    messages,
    nextTurnRole: .assistant
)
```

Parse streaming responses with ``StreamableParser``:

```swift
let parser = try StreamableParser(encoder: encoder, role: .assistant)

for token in responseTokens {
    try parser.process(token)
    if let delta = parser.currentContentDelta {
        print(delta, terminator: "")
    }
}

let messages = parser.allMessages
```

## Topics

### Essentials

- ``HarmonyEncoder``
- ``ChatMessage``
- ``Role``

### Conversations

- ``Conversation``
- ``ChatMessage``
- ``ChatContent``
- ``Author``

### Content

- ``TextContent``
- ``SystemContent``
- ``DeveloperContent``

### Tools

- ``ToolDescription``
- ``ToolNamespaceConfig``

### Streaming

- ``StreamableParser``

### Tokenization

- ``TokenEncoding``
- ``Rank``

### Configuration

- ``RenderOptions``
- ``RenderConversationConfig``
- ``ChannelConfig``
- ``ReasoningEffort``

### Format Tokens

- ``HarmonyFormat``
- ``FormattingToken``

### JSON

- ``JSONValue``
- ``JSONConvertible``
- ``JSONInterpolatable``
- ``JSONError``

### Errors

- ``TikTokenError``
- ``HarmonyEncoderError``
- ``RenderTokenError``
