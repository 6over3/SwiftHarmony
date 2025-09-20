import Benchmark
import Foundation
import SwiftHarmony

let benchmarks: @Sendable () -> Void = {
    // Setup test data
    let shortText = "Hello, world!"
    let mediumText = "The quick brown fox jumps over the lazy dog. " +
                     "This is a medium length text for testing tokenization performance."
    let longText = String(repeating: "This is a longer text that repeats many times. ", count: 100)

    let encoder = try! HarmonyEncoder(.harmonyGptOss)

    // Simple message for testing
    let simpleMessage = ChatMessage(role: .user, text: "What is 2 + 2?")

    let conversation = [
        ChatMessage(role: .system, content: .systemContent(
            SystemContent(modelIdentity: "You are a helpful assistant.")
        )),
        ChatMessage(role: .user, text: "What's the weather like?"),
        ChatMessage(role: .assistant, text: "I don't have access to real-time weather data."),
        ChatMessage(role: .user, text: "Can you help me write Python code?"),
        ChatMessage(role: .assistant, text: "Sure! What would you like help with?")
    ]

    // Pre-encode tokens for decoding benchmarks
    let shortTokens = encoder.encode(shortText)
    let mediumTokens = encoder.encode(mediumText)
    let longTokens = encoder.encode(longText)

    // Conversation tokens for parsing
    let conversationTokens = try! encoder.renderConversation(conversation)

    // MARK: - Encoding Benchmarks

    Benchmark("Encode Short Text") { benchmark in
        for _ in benchmark.scaledIterations {
            blackHole(encoder.encode(shortText))
        }
    }

    Benchmark("Encode Medium Text") { benchmark in
        for _ in benchmark.scaledIterations {
            blackHole(encoder.encode(mediumText))
        }
    }

    Benchmark("Encode Long Text") { benchmark in
        for _ in benchmark.scaledIterations {
            blackHole(encoder.encode(longText))
        }
    }

    Benchmark("Encode With Special Tokens") { benchmark in
        let textWithSpecial = "<|start|>Hello world<|end|>"
        for _ in benchmark.scaledIterations {
            blackHole(encoder.encodeWithSpecialTokens(textWithSpecial))
        }
    }

    // MARK: - Decoding Benchmarks

    Benchmark("Decode Short Tokens") { benchmark in
        for _ in benchmark.scaledIterations {
            blackHole(try! encoder.decode(shortTokens))
        }
    }

    Benchmark("Decode Medium Tokens") { benchmark in
        for _ in benchmark.scaledIterations {
            blackHole(try! encoder.decode(mediumTokens))
        }
    }

    Benchmark("Decode Long Tokens") { benchmark in
        for _ in benchmark.scaledIterations {
            blackHole(try! encoder.decode(longTokens))
        }
    }

    // MARK: - Message Rendering Benchmarks

    Benchmark("Render Single Message") { benchmark in
        for _ in benchmark.scaledIterations {
            blackHole(try! encoder.renderMessage(simpleMessage))
        }
    }

    Benchmark("Render Conversation") { benchmark in
        for _ in benchmark.scaledIterations {
            blackHole(try! encoder.renderConversation(conversation))
        }
    }

    Benchmark("Render Conversation for Completion") { benchmark in
        for _ in benchmark.scaledIterations {
            blackHole(try! encoder.renderConversationForCompletion(
                conversation,
                nextTurnRole: .assistant
            ))
        }
    }

    // MARK: - Streaming Parser Benchmarks

    Benchmark("Parse Token Stream") { benchmark in
        for _ in benchmark.scaledIterations {
            let parser = try! StreamableParser(encoder: encoder, role: nil)
            for token in conversationTokens {
                try! parser.process(token)
            }
            blackHole(parser.allMessages)
        }
    }

    Benchmark("Parse Single Message Stream") { benchmark in
        let messageTokens = try! encoder.renderMessage(simpleMessage)
        for _ in benchmark.scaledIterations {
            let parser = try! StreamableParser(encoder: encoder, role: nil)
            for token in messageTokens {
                try! parser.process(token)
            }
            blackHole(parser.allMessages)
        }
    }

    // MARK: - Tool Rendering Benchmark

    Benchmark("Render Function Tools") { benchmark in
        var dev = DeveloperContent()
        dev.addFunctionTools([
            ToolDescription(
                name: "get_weather",
                description: "Gets weather for a location",
                parameters: .object([
                    "type": "object",
                    "properties": .object([
                        "location": .object(["type": "string"])
                    ]),
                    "required": .array([.string("location")])
                ])
            )
        ])

        let messageWithTools = ChatMessage(role: .developer, content: .developerContent(dev))

        for _ in benchmark.scaledIterations {
            blackHole(try! encoder.renderMessage(messageWithTools))
        }
    }

    // MARK: - Round-trip Benchmark

    Benchmark("Encode-Decode Round Trip") { benchmark in
        let testText = "This is a test of the round-trip encoding and decoding process."
        for _ in benchmark.scaledIterations {
            let tokens = encoder.encode(testText)
            let decoded = try! encoder.decode(tokens)
            blackHole(decoded)
        }
    }
}
