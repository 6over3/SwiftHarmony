<h1 align="center">SwiftHarmony</h1>
<p align="center">A Swift port of OpenAI's <a href="https://github.com/openai/harmony">harmony</a> for encoding conversations as tokens for language model inference.</p>

---

This library is a complete Swift implementation of the [harmony response format][harmony-format] used by OpenAI's [gpt-oss][gpt-oss] model series. It uses the same test data as the original to validate correctness.

- **Full feature parity** – rendering and parsing matches the reference implementation.
- **Native Swift** – no bridging or FFI, pure Swift with `Sendable` types throughout.
- **All Apple platforms** – macOS, iOS, tvOS, watchOS, and visionOS.

## Installation

Add SwiftHarmony to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/6over3/SwiftHarmony.git", from: "1.0.0")
]
```

Then add it to your target:

```swift
.target(
    name: "YourTarget",
    dependencies: ["SwiftHarmony"]
)
```

## Usage

### Encoding Conversations

```swift
import SwiftHarmony

let encoder = try HarmonyEncoder(.harmonyGptOss)

let messages = [
    ChatMessage(role: .system, text: "You are a helpful assistant."),
    ChatMessage(role: .user, text: "Hello!")
]

let tokens = try encoder.renderConversationForCompletion(
    messages,
    nextTurnRole: .assistant
)
```

### Parsing Streaming Responses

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

### Text Tokenization

```swift
let tokens = encoder.encode("Hello, world!")
let text = try encoder.decode(tokens)
```

## Documentation

Generate documentation locally:

```bash
swift package generate-documentation
```

## License

[MIT](LICENSE) – 6OVER3 INSTITUTE

[harmony-format]: https://cookbook.openai.com/articles/openai-harmony
[gpt-oss]: https://openai.com/open-models
