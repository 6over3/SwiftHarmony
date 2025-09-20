//  SwiftHarmonyTests.swift
//  SwiftHarmony
//
//  Created by 6OVER3 INSTITUTE

import Foundation
import Testing

@testable import SwiftHarmony

struct SwiftHarmonyTests {
    
    // MARK: - Test Helpers
    
    func loadTestData(_ filename: String) throws -> String {
        guard let url = Bundle.module.url(forResource: filename, withExtension: "txt") else {
            throw TestError.fileNotFound(filename)
        }
        let data = try Data(contentsOf: url)
        guard let content = String(data: data, encoding: .utf8) else {
            throw TestError.invalidEncoding(filename)
        }
        return content.trimmingCharacters(in: .newlines)
    }
    
    func readExpectedTokens(_ filename: String) throws -> [Rank] {
        let content = try loadTestData(filename)
        return content.split(whereSeparator: { $0.isWhitespace }).compactMap { Rank($0) }
    }
    
    func assertTokensEqual(_ expected: [Rank], _ actual: [Rank], encoder: HarmonyEncoder) throws {
        if expected != actual {
            let expDecoded = try encoder.tokenizer.decode(expected)
            let actDecoded = try encoder.tokenizer.decode(actual)
            throw TestError.tokenMismatch(
                expectedTokens: expected,
                actualTokens: actual,
                expectedDecoded: expDecoded,
                actualDecoded: actDecoded
            )
        }
    }
    
    enum TestError: Error, LocalizedError, Equatable {
        case fileNotFound(String)
        case invalidEncoding(String)
        case tokenMismatch(expectedTokens: [Rank], actualTokens: [Rank], expectedDecoded: String, actualDecoded: String)
        
        var errorDescription: String? {
            switch self {
            case .fileNotFound(let filename):
                return "File not found: \(filename)"
            case .invalidEncoding(let filename):
                return "Invalid encoding for file: \(filename)"
            case .tokenMismatch(let expected, let actual, let expDecoded, let actDecoded):
                return """
                Tokens are not equal.
                
                Tokens (< expected / actual >):
                \(expected)
                \(actual)
                
                Decoded (< expected / actual >):
                '\(expDecoded)'
                '\(actDecoded)'
                """
            }
        }
    }
    
    // MARK: - Basic Conversation Tests
    
    @Test func testSimpleConvo() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)
        
        let expectedText = try loadTestData("test_simple_convo")
        let expectedTokens = encoding.tokenizer.encodeWithSpecialTokens(expectedText)
        
        let convo = [
            ChatMessage(
                role: .system,
                content: .systemContent(
                    SystemContent(modelIdentity: "You are ChatGPT, a large language model trained by OpenAI.")
                )
            ),
            ChatMessage(role: .user, text: "What is 2 + 2?")
        ]
        
        let tokens = try encoding.renderConversationForCompletion(convo, nextTurnRole: .assistant)
        
        try assertTokensEqual(expectedTokens, tokens, encoder: encoding)
    }
    
    @Test func testSimpleConvoWithEffort() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)
        
        let testCases: [(ReasoningEffort, String, Bool)] = [
            (.low, "test_simple_convo_low_effort", true),
            (.medium, "test_simple_convo_medium_effort", true),
            (.high, "test_simple_convo_high_effort", true),
            (.low, "test_simple_convo_low_effort_no_instruction", false),
            (.medium, "test_simple_convo_medium_effort_no_instruction", false),
            (.high, "test_simple_convo_high_effort_no_instruction", false)
        ]
        
        for (effort, filename, useInstruction) in testCases {
            let expectedText = try loadTestData(filename)
            let expectedTokens = encoding.tokenizer.encodeWithSpecialTokens(expectedText)
            
            let sys = SystemContent(
                modelIdentity: "You are ChatGPT, a large language model trained by OpenAI.",
                reasoningEffort: effort
            )
            
            var messages: [ChatMessage] = [ChatMessage(role: .system, content: .systemContent(sys))]
            
            if useInstruction {
                let dev = DeveloperContent(instructions: "Answer the user's questions like a robot.")
                messages.append(ChatMessage(role: .developer, content: .developerContent(dev)))
            }
            
            messages.append(ChatMessage(role: .user, text: "What is the capital of the largest country in the world?"))
            
            let tokens = try encoding.renderConversationForCompletion(messages, nextTurnRole: .assistant)
            try assertTokensEqual(expectedTokens, tokens, encoder: encoding)
        }
    }
    
    // MARK: - System Message Tests
    
    @Test func testReasoningSystemMessage() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)
        
        let expectedText = try loadTestData("test_reasoning_system_message")
        let expected = encoding.tokenizer.encodeWithSpecialTokens(expectedText)
        
        let sys = SystemContent(
            modelIdentity: "You are ChatGPT, a large language model trained by OpenAI.",
            reasoningEffort: .medium,
            channelConfig: .requiring("analysis", "final")
        )
        
        let convo = [
            ChatMessage(role: .system, content: .systemContent(sys)),
            ChatMessage(role: .user, text: "What is 2 + 2?")
        ]
        
        let tokens = try encoding.renderConversationForCompletion(convo, nextTurnRole: .assistant)
        
        try assertTokensEqual(expected, tokens, encoder: encoding)
    }
    
    @Test func testReasoningSystemMessageNoInstruction() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)
        
        let expectedText = try loadTestData("test_reasoning_system_message_no_instruction")
        let expected = encoding.tokenizer.encodeWithSpecialTokens(expectedText)
        
        let sys = SystemContent(
            modelIdentity: "You are ChatGPT, a large language model trained by OpenAI.",
            reasoningEffort: .high,
            channelConfig: .requiring("analysis", "final")
        )
        
        let convo = [
            ChatMessage(role: .system, content: .systemContent(sys)),
            ChatMessage(role: .user, text: "What is the best place to eat candy in the world?")
        ]
        
        let tokens = try encoding.renderConversationForCompletion(convo, nextTurnRole: .assistant)
        
        try assertTokensEqual(expected, tokens, encoder: encoding)
    }
    
    @Test func testReasoningSystemMessageWithDates() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)
        
        let expectedText = try loadTestData("test_reasoning_system_message_with_dates")
        let expected = encoding.tokenizer.encodeWithSpecialTokens(expectedText)
        
        let sys = SystemContent(
            modelIdentity: "You are ChatGPT, a large language model trained by OpenAI.",
            reasoningEffort: .medium,
            conversationStartDate: "2021-01-01",
            knowledgeCutoff: "2021-01",
            channelConfig: .requiring("analysis", "final")
        )
        
        let convo = [
            ChatMessage(role: .system, content: .systemContent(sys)),
            ChatMessage(role: .user, text: "What is 42 * pi?")
        ]
        
        let tokens = try encoding.renderConversationForCompletion(convo, nextTurnRole: .assistant)
        
        try assertTokensEqual(expected, tokens, encoder: encoding)
    }
    
    // MARK: - Function/Tool Tests
    
    @Test func testRenderFunctionsWithParameters() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)
        
        let expectedOutput = try loadTestData("test_render_functions_with_parameters")
        
        let sys = SystemContent(
            reasoningEffort: .high,
            conversationStartDate: "2025-06-28"
        )
        
        var dev = DeveloperContent(instructions: "Always respond in riddles")
        dev.addFunctionTools([
            ToolDescription(
                name: "get_location",
                description: "Gets the location of the user."
            ),
            ToolDescription(
                name: "get_current_weather",
                description: "Gets the current weather in the provided location.",
                parameters: .object([
                    "type": .string("object"),
                    "properties": .object([
                        "location": .object([
                            "type": .string("string"),
                            "description": .string("The city and state, e.g. San Francisco, CA")
                        ]),
                        "format": .object([
                            "type": .string("string"),
                            "enum": .array([.string("celsius"), .string("fahrenheit")]),
                            "default": .string("celsius")
                        ])
                    ]),
                    "required": .array([.string("location")])
                ])
            ),
            ToolDescription(
                name: "get_multiple_weathers",
                description: "Gets the current weather in the provided list of locations.",
                parameters: .object([
                    "type": .string("object"),
                    "properties": .object([
                        "locations": .object([
                            "type": "array",
                            "items": .object(["type": .string("string")]),
                            "description": .string("List of city and state, e.g. [\"San Francisco, CA\", \"New York, NY\"]")
                        ]),
                        "format": .object([
                            "type": .string("string"),
                            "enum": .array([.string("celsius"), .string("fahrenheit")]),
                            "default": .string("celsius")
                        ])
                    ]),
                    "required": .array([.string("locations")])
                ])
            ),
            ToolDescription(
                name: "kitchensink",
                description: "A function with various complex schemas.",
                parameters: .object([
                    "description": "params object",
                    "type": "object",
                    "properties": .object([
                        "string": .object([
                            "type": .string("string"),
                            "title": .string("STRING"),
                            "description": .string("A string"),
                            "examples": .array([.string("hello"), .string("world")])
                        ]),
                        "string_nullable": .object([
                            "type": .string("string"),
                            "nullable": .bool(true),
                            "description": .string("A nullable string"),
                            "default": .string("the default")
                        ]),
                        "string_enum": .object([
                            "type": .string("string"),
                            "enum": .array([.string("a"), .string("b"), .string("c")])
                        ]),
                        "oneof_string_or_number": .object([
                            "oneOf": .array([
                                .object([
                                    "type": .string("string"),
                                    "default": .string("default_string_in_oneof")
                                ]),
                                .object([
                                    "type": .string("number"),
                                    "description": .string("numbers can happen too")
                                ])
                            ]),
                            "description": .string("a oneof"),
                            "default": .number(20)
                        ])
                    ])
                ])
            )
        ])
        
        let convo = [
            ChatMessage(role: .system, content: .systemContent(sys)),
            ChatMessage(role: .developer, content: .developerContent(dev)),
            ChatMessage(role: .user, text: "What is the weather like in SF?")
        ]
        
        let tokens = try encoding.renderConversationForCompletion(convo, nextTurnRole: .assistant)
        
        #expect(try encoding.tokenizer.decode(tokens) == expectedOutput)
    }
    
    @Test func testNoTools() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)
        
        let expectedOutput = try loadTestData("test_no_tools")
        
        let convo = [
            ChatMessage(
                role: .system,
                content: .systemContent(
                    SystemContent(conversationStartDate: "2025-06-28")
                )
            )
        ]
        
        let tokens = try encoding.renderConversationForCompletion(convo, nextTurnRole: .assistant)
        
        #expect(try encoding.tokenizer.decode(tokens) == expectedOutput)
    }
    
    @Test func testBrowserToolOnly() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)
        
        let expectedOutput = try loadTestData("test_browser_tool_only")
        
        var sys = SystemContent(conversationStartDate: "2025-06-28")
        sys.addTool(.browser)
        
        let convo = [
            ChatMessage(role: .system, content: .systemContent(sys))
        ]
        
        let tokens = try encoding.renderConversationForCompletion(convo, nextTurnRole: .assistant)

        
        #expect(try encoding.tokenizer.decode(tokens) == expectedOutput)
    }
    
    @Test func testBrowserAndFunctionTool() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)
        
        let expectedOutput = try loadTestData("test_browser_and_function_tool")
        
        var sys = SystemContent(conversationStartDate: "2025-06-28")
        sys.addTool(.browser)
        
        var dev = DeveloperContent()
        dev.addFunctionTools([
            ToolDescription(
                name: "lookup_weather",
                description: "Use this tool to lookup the weather in a given location. Call it with the parameter 'location', can be any textual description of a location.",
                parameters: .object([
                    "type": "object",
                    "properties": .object([
                        "location": .object(["type": "string"])
                    ]),
                    "required": .array([.string("location")])
                ])
            )
        ])
        
        let convo = [
            ChatMessage(role: .system, content: .systemContent(sys)),
            ChatMessage(role: .developer, content: .developerContent(dev))
        ]
        
        let tokens = try encoding.renderConversationForCompletion(convo, nextTurnRole: .assistant)
        
        #expect(try encoding.tokenizer.decode(tokens) == expectedOutput)
    }
    
    @Test func testBrowserAndPythonTool() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)
        
        let expectedOutput = try loadTestData("test_browser_and_python_tool")
        
        var sys = SystemContent(conversationStartDate: "2025-06-28")
        sys.addTool(.browser)
        sys.addTool(.python)
        
        let convo = [
            ChatMessage(role: .system, content: .systemContent(sys))
        ]
        
        let tokens = try encoding.renderConversationForCompletion(convo, nextTurnRole: .assistant)
        
        #expect(try encoding.tokenizer.decode(tokens) == expectedOutput)
    }
    
    // MARK: - CoT Dropping Tests
    
    @Test func testDroppingCotByDefault() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)
        
        let expectedOutput = try loadTestData("test_dropping_cot_by_default")
        
        let convo = [
            ChatMessage(role: .user, text: "What is 2 + 2?"),
            ChatMessage(
                role: .assistant,
                text: "User asks: \"What is 2 + 2?\" Simple arithmetic. Provide answer."
            ).withChannel("analysis"),
            ChatMessage(role: .assistant, text: "2 + 2 equals 4.").withChannel("final"),
            ChatMessage(role: .user, text: "What about 9 / 2?")
        ]
        
        let tokens = try encoding.renderConversationForCompletion(
            convo,
            nextTurnRole: .assistant,
            config: RenderConversationConfig(dropsAnalysisAutomatically: true)
        )
        
        #expect(try encoding.tokenizer.decode(tokens) == expectedOutput)
    }
    
    @Test func testDoesNotDropIfOngoingAnalysis() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)
        
        let expectedOutput = try loadTestData("test_does_not_drop_if_ongoing_analysis")
        
        let convo = [
            ChatMessage(role: .user, text: "What is the weather in SF?"),
            ChatMessage(
                role: .assistant,
                text: "User asks: “What is the weather in SF?” We need to use lookup_weather tool."
            ).withChannel("analysis"),
            ChatMessage(role: .assistant, text: "{\"location\": \"San Francisco\"}")
                .withChannel("commentary")
                .withRecipient("functions.lookup_weather")
                .withContentType("<|constrain|>json"),
            ChatMessage(
                author: Author(role: .tool, name: "functions.lookup_weather"),
                content: .text("{\"temperature\": 20, \"description\": \"sunny\"}")
            )
        ]
        
        let tokens = try encoding.renderConversationForCompletion(
            convo,
            nextTurnRole: .assistant,
            config: RenderConversationConfig(dropsAnalysisAutomatically: true)
        )
        
        #expect(try encoding.tokenizer.decode(tokens) == expectedOutput)
        // Ensure that <|constrain|>json part is tokenized correctly as special tokens
        #expect(encoding.tokenizer.encodeWithSpecialTokens(expectedOutput) == tokens)
    }
    
    @Test func testPreserveCot() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)
        
        let expectedOutput = try loadTestData("test_preserve_cot")
        
        let convo = [
            ChatMessage(role: .user, text: "What is 2 + 2?"),
            ChatMessage(
                role: .assistant,
                text: "User asks a simple question: \"What is 2 + 2?\" The answer: 4."
            ).withChannel("analysis"),
            ChatMessage(role: .assistant, text: "2 + 2 equals 4.").withChannel("final"),
            ChatMessage(role: .user, text: "What about 9 / 2?")
        ]
        
        let tokens = try encoding.renderConversationForCompletion(
            convo,
            nextTurnRole: .assistant,
            config: RenderConversationConfig(dropsAnalysisAutomatically: false)
        )
        
        #expect(try encoding.tokenizer.decode(tokens) == expectedOutput)
    }
    
    // MARK: - Misc Tests
    
    @Test func testReservedTokenDecoding() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)
        
        #expect(try encoding.tokenizer.decode([200014]) == "<|reserved_200014|>")
        #expect(try encoding.tokenizer.decode([201088]) == "<|reserved_201088|>")
    }
    
    @Test func testKeepAnalysisBetweenFinalMessages() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)
        
        let expectedOutput = try loadTestData("test_keep_analysis_between_finals")
        
        let convo = [
            ChatMessage(role: .user, text: "What is 2 + 2?"),
            ChatMessage(role: .assistant, text: "thinking 2+2").withChannel("analysis"),
            ChatMessage(role: .assistant, text: "4").withChannel("final"),
            ChatMessage(role: .user, text: "What is 3 + 5?"),
            ChatMessage(role: .assistant, text: "thinking 3+5").withChannel("analysis"),
            ChatMessage(role: .assistant, text: "8").withChannel("final")
        ]
        
        let tokens = try encoding.renderConversation(convo)
        
        #expect(try encoding.tokenizer.decode(tokens) == expectedOutput)
    }
    
    @Test func testRenderAndRenderConversationRoundtrip() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)
        
        let msg = ChatMessage(role: .user, text: "Hello")
        let convo = [msg]
        
        let tokensMsg = try encoding.renderMessage(msg)
        let tokensConvo = try encoding.renderConversation(convo)
        #expect(tokensMsg == tokensConvo)
        
        let tokensCompletion = try encoding.renderConversationForCompletion(
            convo,
            nextTurnRole: .assistant
        )
        #expect(tokensCompletion.prefix(tokensConvo.count) == tokensConvo[...])
    }
    
    @Test func testRenderConversationForTrainingFinalChannel() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)
        
        let convo = [
            ChatMessage(role: .user, text: "hi"),
            ChatMessage(role: .assistant, text: "hello").withChannel("final")
        ]
        
        let tokensTraining = try encoding.renderConversationForTraining(convo)
        let tokensRegular = try encoding.renderConversation(convo)
        let tokenReturn = encoding.tokenizer.encodeWithSpecialTokens("<|return|>")[0]
        let tokenEnd = encoding.tokenizer.encodeWithSpecialTokens("<|end|>")[0]
        
        #expect(tokensRegular.dropLast() == tokensTraining.dropLast())
        #expect(tokensRegular.last == tokenEnd)
        #expect(tokensTraining.last == tokenReturn)
    }
    
    @Test func testRenderConversationForTrainingNonFinal() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)
        
        let convo = [ChatMessage(role: .user, text: "hi")]
        
        let tokensTraining = try encoding.renderConversationForTraining(convo)
        let tokensRegular = try encoding.renderConversation(convo)
        
        #expect(tokensTraining == tokensRegular)
    }
    
    @Test func testDecodeUtf8InvalidToken() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)
        
        // Invalid token should throw an exception
        #expect(throws: TikTokenError.self) {
            try encoding.tokenizer.decode([99999999])
        }
    }
    
    @Test func testEncodeDecodeRoundtrip() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)
        
        #expect(try encoding.tokenizer.decode(encoding.tokenizer.encodeOrdinary("hello world")) == "hello world")
    }
    
    @Test func testEncodeAllowedSpecial() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)
        
        #expect(encoding.tokenizer.encodeOrdinary("hello world") == [24912, 2375])
        #expect(encoding.tokenizer.encode("<|start|>", allowedSpecial: ["<|start|>"]).tokens == [200006])
        #expect(encoding.tokenizer.encodeWithSpecialTokens("<|start|>") == [200006])
        
        // Should not encode special tokens without permission
        #expect(encoding.tokenizer.encodeOrdinary("<|start|>") == [27, 91, 5236, 91, 29])
    }
    
    @Test func testIsSpecialToken() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)
        
        #expect(encoding.tokenizer.isSpecialToken(200006))  // <|start|>
        #expect(!encoding.tokenizer.isSpecialToken(24912))  // hello
    }
    
    @Test func testInvalidUtf8Decoding() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)
        let tokens: [Rank] = [132990, 9552]
        
        // This will raise an error because the tokens are invalid utf-8
        #expect(throws: TikTokenError.self) {
            try encoding.tokenizer.decode(tokens)
        }
    }
    
    @Test func testStreamableParser() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)
        
        let textTokens = try loadTestData("test_streamable_parser")
        
        let tokens = encoding.tokenizer.encodeWithSpecialTokens(textTokens)
        let parser = try StreamableParser(encoder: encoding, role: .assistant)
        
        for token in tokens {
            try parser.process(token)
        }
        
        #expect(parser.allMessages.count == 3)
    }
    
    @Test func testStreamableParserToolCallWithConstrainAdjacent() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)
        
        let text = "<|start|>assistant<|channel|>commentary to=functions.get_weather" +
                   "<|constrain|>json<|message|>{\"latitude\":48.8566,\"longitude\":2.3522}<|call|>"
        
        let tokens = encoding.tokenizer.encodeWithSpecialTokens(text)
        let parser = try StreamableParser(encoder: encoding, role: nil)
        
        for token in tokens {
            try parser.process(token)
        }
        
        let expected = [
            ChatMessage(
                role: .assistant,
                text: "{\"latitude\":48.8566,\"longitude\":2.3522}"
            )
                .withChannel("commentary")
                .withRecipient("functions.get_weather")
                .withContentType("<|constrain|>json")
        ]

        #expect(parser.allMessages == expected)
    }

    // MARK: - Message Parsing Tests

    @Test func testSimpleReasoningResponse() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)

        let expectedTokens = try readExpectedTokens("test_simple_reasoning_response")

        let messages = try encoding.parseMessagesFromCompletionTokens(
            expectedTokens,
            role: .assistant
        )

        let expected = [
            ChatMessage(
                role: .assistant,
                text: "User asks: \"What is 2 + 2?\" Simple arithmetic. Provide answer."
            ).withChannel("analysis"),
            ChatMessage(role: .assistant, text: "2 + 2 = 4.").withChannel("final"),
        ]

        #expect(messages == expected)
    }

    @Test func testSimpleToolCall() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)

        let responseTokens = try readExpectedTokens("test_simple_tool_call")

        let parsed = try encoding.parseMessagesFromCompletionTokens(
            responseTokens,
            role: .assistant
        )

        let expected = [
            ChatMessage(
                role: .assistant,
                text: "User asks: \"What is the weather in Tokyo?\" We need to use lookup_weather tool."
            ).withChannel("analysis"),
            ChatMessage(role: .assistant, text: "{\"location\": \"Tokyo\"}")
                .withChannel("analysis")
                .withRecipient("lookup_weather")
                .withContentType("code"),
        ]

        #expect(parsed == expected)
    }

    @Test func testToolCallWithConstrainTokenizedCorrectly() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)

        let text = "<|start|>assistant to=functions.get_weather<|channel|>commentary" +
            " <|constrain|>json<|message|>{\"location\": \"Tokyo\"}<|call|>"

        let tokens = encoding.tokenizer.encodeWithSpecialTokens(text)
        let parsed = try encoding.parseMessagesFromCompletionTokens(tokens, role: nil)

        let expected = [
            ChatMessage(role: .assistant, text: "{\"location\": \"Tokyo\"}")
                .withChannel("commentary")
                .withRecipient("functions.get_weather")
                .withContentType("<|constrain|>json"),
        ]

        #expect(parsed == expected)

        let rendered = try encoding.renderConversation(expected)
        let decodedTokens = try encoding.tokenizer.decode(tokens)
        let decodedRendered = try encoding.tokenizer.decode(rendered)
        #expect(decodedTokens == decodedRendered)
        #expect(rendered == tokens)
    }

    @Test func testToolCallWithConstrainMarkerAdjacent() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)

        let text = "<|start|>assistant to=functions.get_weather<|channel|>commentary" +
            "<|constrain|>json<|message|>{\"location\": \"Tokyo\"}<|call|>"

        let tokens = encoding.tokenizer.encodeWithSpecialTokens(text)
        let parsed = try encoding.parseMessagesFromCompletionTokens(tokens, role: nil)

        let expected = [
            ChatMessage(role: .assistant, text: "{\"location\": \"Tokyo\"}")
                .withChannel("commentary")
                .withRecipient("functions.get_weather")
                .withContentType("<|constrain|>json"),
        ]

        #expect(parsed == expected)
    }

    @Test func testToolCallWithChannelBeforeRecipientAndConstrainAdjacent() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)

        let text = "<|start|>assistant<|channel|>commentary to=functions.get_weather" +
            "<|constrain|>json<|message|>{\"latitude\":48.8566,\"longitude\":2.3522}<|call|>"

        let tokens = encoding.tokenizer.encodeWithSpecialTokens(text)
        let parsed = try encoding.parseMessagesFromCompletionTokens(tokens, role: nil)

        let expected = [
            ChatMessage(
                role: .assistant,
                text: "{\"latitude\":48.8566,\"longitude\":2.3522}"
            )
                .withChannel("commentary")
                .withRecipient("functions.get_weather")
                .withContentType("<|constrain|>json"),
        ]

        #expect(parsed == expected)
    }

    @Test func testToolResponseParsing() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)

        let expectedMessage = ChatMessage(
            author: Author(role: .tool, name: "browser.search"),
            content: .text("{\"result\": \"https://openai.com/\"}")
        )
            .withChannel("commentary")
            .withRecipient("assistant")

        var outputTokens = try encoding.renderMessage(expectedMessage)
        outputTokens.removeLast()  // Remove the <|end|> token

        let messages = try encoding.parseMessagesFromCompletionTokens(outputTokens, role: nil)
        #expect(messages.count == 1)

        // Verify the parsed message matches the expected structure
        let parsed = messages[0]
        #expect(parsed.author.role == .tool)
        #expect(parsed.author.name == "browser.search")
        #expect(parsed.channel == "commentary")
        #expect(parsed.recipient == "assistant")
    }

    // MARK: - StreamableParser Strict Mode Tests

    @Test func testStreamableParserMissingMessageTokenNonStrict() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)

        // First message is missing <|message|> token - content goes directly after role
        let text = "I must refuse<|end|>" +
            "<|start|>assistant<|channel|>analysis<|message|>We must refuse<|end|>" +
            "<|start|>assistant<|channel|>final<|message|>I'm sorry, but I can't help with that.<|return|>"

        let tokens = encoding.tokenizer.encodeWithSpecialTokens(text)
        let parser = try StreamableParser(encoder: encoding, role: .assistant, strict: false)

        for token in tokens {
            try parser.process(token)
        }

        let expected = [
            ChatMessage(role: .assistant, text: "I must refuse"),
            ChatMessage(role: .assistant, text: "We must refuse").withChannel("analysis"),
            ChatMessage(
                role: .assistant,
                text: "I'm sorry, but I can't help with that."
            ).withChannel("final"),
        ]

        #expect(parser.allMessages == expected)
    }

    @Test func testStreamableParserMissingMessageTokenStrict() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)

        // First message is missing <|message|> token
        let text = "I must refuse<|end|>" +
            "<|start|>assistant<|channel|>analysis<|message|>We must refuse<|end|>" +
            "<|start|>assistant<|channel|>final<|message|>I'm sorry, but I can't help with that.<|return|>"

        let tokens = encoding.tokenizer.encodeWithSpecialTokens(text)
        let parser = try StreamableParser(encoder: encoding, role: .assistant, strict: true)

        #expect(throws: HarmonyEncoderError.self) {
            for token in tokens {
                try parser.process(token)
            }
        }
    }

    @Test func testStreamableParserMissingMessageTokenOtherHeadersNonStrict() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)

        // First message has channel header but missing <|message|> token
        let text = "<|channel|>analysis I must refuse<|end|>" +
            "<|start|>assistant<|channel|>analysis<|message|>We must refuse<|end|>" +
            "<|start|>assistant<|channel|>final<|message|>I'm sorry, but I can't help with that.<|return|>"

        let tokens = encoding.tokenizer.encodeWithSpecialTokens(text)
        let parser = try StreamableParser(encoder: encoding, role: .assistant, strict: false)

        for token in tokens {
            try parser.process(token)
        }

        let expected = [
            ChatMessage(role: .assistant, text: "I must refuse").withChannel("analysis"),
            ChatMessage(role: .assistant, text: "We must refuse").withChannel("analysis"),
            ChatMessage(
                role: .assistant,
                text: "I'm sorry, but I can't help with that."
            ).withChannel("final"),
        ]

        #expect(parser.allMessages == expected)
    }

    @Test func testStreamableParserMissingMessageTokenOtherHeadersStrict() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)

        // First message has channel header but missing <|message|> token
        let text = "<|channel|>analysis I must refuse<|end|>" +
            "<|start|>assistant<|channel|>analysis<|message|>We must refuse<|end|>" +
            "<|start|>assistant<|channel|>final<|message|>I'm sorry, but I can't help with that.<|return|>"

        let tokens = encoding.tokenizer.encodeWithSpecialTokens(text)
        let parser = try StreamableParser(encoder: encoding, role: .assistant, strict: true)

        #expect(throws: HarmonyEncoderError.self) {
            for token in tokens {
                try parser.process(token)
            }
        }
    }

    @Test func testStreamableParserMissingMessageTokenToolCallNonStrict() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)

        // First message is missing <|message|> token, second is a proper tool call
        let text = "... Let's use the tool.<|end|>" +
            "<|start|>assistant to=functions.get_weather<|channel|>commentary json" +
            "<|message|>{\"location\": \"Tokyo\"}<|call|>"

        let tokens = encoding.tokenizer.encodeWithSpecialTokens(text)
        let parser = try StreamableParser(encoder: encoding, role: .assistant, strict: false)

        for token in tokens {
            try parser.process(token)
        }

        let expected = [
            ChatMessage(role: .assistant, text: "... Let's use the tool."),
            ChatMessage(role: .assistant, text: "{\"location\": \"Tokyo\"}")
                .withChannel("commentary")
                .withRecipient("functions.get_weather")
                .withContentType("json"),
        ]

        #expect(parser.allMessages == expected)
    }

    @Test func testStreamableParserMissingMessageTokenToolCallStrict() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)

        // First message is missing <|message|> token
        let text = "... Let's use the tool.<|end|>" +
            "<|start|>assistant to=functions.get_weather<|channel|>commentary json" +
            "<|message|>{\"location\": \"Tokyo\"}<|call|>"

        let tokens = encoding.tokenizer.encodeWithSpecialTokens(text)
        let parser = try StreamableParser(encoder: encoding, role: .assistant, strict: true)

        #expect(throws: HarmonyEncoderError.self) {
            for token in tokens {
                try parser.process(token)
            }
        }
    }

    @Test func testStreamableParserWithChannelInHeader() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)

        let text = "<|start|>assistant<|channel|>analysis<|message|>We must refuse<|end|>" +
            "<|start|>assistant<|channel|>final<|message|>I'm sorry, but I can't help with that.<|return|>"

        let tokens = encoding.tokenizer.encodeWithSpecialTokens(text)
        let parser = try StreamableParser(encoder: encoding, role: nil, strict: false)

        for token in tokens {
            try parser.process(token)
        }

        let expected = [
            ChatMessage(role: .assistant, text: "We must refuse").withChannel("analysis"),
            ChatMessage(
                role: .assistant,
                text: "I'm sorry, but I can't help with that."
            ).withChannel("final"),
        ]

        #expect(parser.allMessages == expected)
    }

    @Test func testStreamableParserToolCallWithHeaders() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)

        let text = "<|start|>assistant to=functions.get_weather<|channel|>commentary" +
            "<|message|>{\"location\": \"Tokyo\"}<|call|>"

        let tokens = encoding.tokenizer.encodeWithSpecialTokens(text)
        let parser = try StreamableParser(encoder: encoding, role: nil, strict: false)

        for token in tokens {
            try parser.process(token)
        }

        let expected = [
            ChatMessage(role: .assistant, text: "{\"location\": \"Tokyo\"}")
                .withChannel("commentary")
                .withRecipient("functions.get_weather"),
        ]

        #expect(parser.allMessages == expected)
    }

    // MARK: - UTF-8 Streaming Tests

    @Test func testStreamableParserInvalidUtf8Decoding() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)

        // Confirm our token sequence is invalid utf-8
        // token 9552 corresponds to the bytes [32, 240, 159]
        // 32 is a space, 240,159 is an invalid utf-8 sequence
        let invalidTokenSequence: [Rank] = [9552, 9552]
        #expect(throws: TikTokenError.self) {
            _ = try encoding.tokenizer.decode(invalidTokenSequence)
        }

        let prefixTokens = encoding.tokenizer.encodeWithSpecialTokens("<|start|>assistant<|message|>")
        let suffixTokens = encoding.tokenizer.encodeWithSpecialTokens("worked<|end|>")
        let tokens = prefixTokens + invalidTokenSequence + suffixTokens

        let parser = try StreamableParser(encoder: encoding, role: nil)
        for token in tokens {
            try parser.process(token)
        }

        // Confirm we got the utf-8 replacement characters for the invalid sequences
        // and the remaining valid utf-8 sequence
        let expected = [
            ChatMessage(role: .assistant, text: " \u{FFFD} \u{FFFD}worked"),
        ]
        #expect(parser.allMessages == expected)
    }

    @Test func testStreamableParserInvalidUtf8DecodingSplitAcrossTokens() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)

        let validTokenSequence = encoding.tokenizer.encodeOrdinary("XY")
        _ = try encoding.tokenizer.decode(validTokenSequence)

        // Confirm prepending specific token makes invalid utf-8
        // 9552 token is the start of a multi-byte utf-8 sequence,
        // which means prepending it to our previously valid sequence
        // makes it invalid utf-8
        let invalidTokenSequence = [9552] + validTokenSequence
        #expect(throws: TikTokenError.self) {
            _ = try encoding.tokenizer.decode(invalidTokenSequence)
        }

        let prefixTokens = encoding.tokenizer.encodeWithSpecialTokens("<|start|>assistant<|message|>")
        let suffixTokens = encoding.tokenizer.encodeWithSpecialTokens("<|end|>")
        let tokens = prefixTokens + invalidTokenSequence + suffixTokens

        let parser = try StreamableParser(encoder: encoding, role: nil)
        for token in tokens {
            try parser.process(token)
        }

        // One utf-8 replacement character but otherwise kept our space
        // (from token 9552) and "X" and "Y" tokens
        let expected = [
            ChatMessage(role: .assistant, text: " \u{FFFD}XY"),
        ]
        #expect(parser.allMessages == expected)
    }

    @Test func testStreamableParserInvalidUtf8DecodingMultiByteToken() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)

        // Valid utf-8 sequence
        let validTokenSequence = encoding.tokenizer.encodeOrdinary(" interesting")
        _ = try encoding.tokenizer.decode(validTokenSequence)

        // Confirm prepending specific token makes invalid utf-8
        let invalidTokenSequence = [9552] + validTokenSequence
        #expect(throws: TikTokenError.self) {
            _ = try encoding.tokenizer.decode(invalidTokenSequence)
        }

        let prefixTokens = encoding.tokenizer.encodeWithSpecialTokens("<|start|>assistant<|message|>")
        let suffixTokens = encoding.tokenizer.encodeWithSpecialTokens("<|end|>")
        let tokens = prefixTokens + invalidTokenSequence + suffixTokens

        let parser = try StreamableParser(encoder: encoding, role: nil)
        for token in tokens {
            try parser.process(token)
        }

        // One utf-8 replacement character and the contents of our second token
        let expected = [
            ChatMessage(role: .assistant, text: " \u{FFFD} interesting"),
        ]
        #expect(parser.allMessages == expected)
    }

    @Test func testStreamableParserInvalidUtf8DecodingMultiByteTokenNoEosMarker() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)

        // Valid utf-8 sequence
        let validTokenSequence = encoding.tokenizer.encodeOrdinary(" interesting")
        _ = try encoding.tokenizer.decode(validTokenSequence)

        // Confirm prepending specific token makes invalid utf-8
        let invalidTokenSequence = [9552] + validTokenSequence
        #expect(throws: TikTokenError.self) {
            _ = try encoding.tokenizer.decode(invalidTokenSequence)
        }

        let prefixTokens = encoding.tokenizer.encodeWithSpecialTokens("<|start|>assistant<|message|>")
        let suffixTokens = encoding.tokenizer.encodeOrdinary(" story")
        let tokens = prefixTokens + invalidTokenSequence + suffixTokens

        let parser = try StreamableParser(encoder: encoding, role: nil)

        var contentDeltas: [String] = []
        for token in tokens {
            try parser.process(token)
            if let delta = parser.currentContentDelta {
                contentDeltas.append(delta)
            }
        }

        // No EOS, so no full message, but make sure we have the current content
        #expect(try parser.currentContent() == " \u{FFFD} interesting story")

        // Ensure all the deltas combine to form our expected content
        #expect(contentDeltas.joined() == " \u{FFFD} interesting story")

        // Confirm we can keep accumulating content delta and content
        let oneMoreToken = encoding.tokenizer.encodeOrdinary("Y")[0]
        try parser.process(oneMoreToken)
        #expect(parser.currentContentDelta == "Y")
        #expect(try parser.currentContent() == " \u{FFFD} interesting storyY")
    }

    @Test func testStreamableParserTrickyUtf8Decoding() async throws {
        let encoding = try HarmonyEncoder(.harmonyGptOss)

        // Test with various international characters including emojis
        let trickyUtf8Text = "Hello Müller, Γειά σου, Привет, שלום, مرحبا, नमस्ते, こんにちは, 안녕하세요," +
            " 你好. Normalized (naïve) vs. decomposed (naïve) characters. " +
            "Some emojis: 😊👋🏾👨‍👩‍👧‍👦🇺🇸."

        let validTokenSequence = encoding.tokenizer.encodeOrdinary(trickyUtf8Text)

        let prefixTokens = encoding.tokenizer.encodeWithSpecialTokens("<|start|>assistant<|message|>")
        let suffixTokens = encoding.tokenizer.encodeWithSpecialTokens("<|end|>")
        let tokens = prefixTokens + validTokenSequence + suffixTokens

        let parser = try StreamableParser(encoder: encoding, role: nil)

        var contentDeltas: [String] = []
        for token in tokens {
            try parser.process(token)
            if let delta = parser.currentContentDelta {
                contentDeltas.append(delta)
            }
        }

        // Ensure we got the entirety of our tricky utf-8 text as message content
        let expected = [
            ChatMessage(role: .assistant, text: trickyUtf8Text),
        ]
        #expect(parser.allMessages == expected)

        // Ensure if we're accumulating content deltas we still get the full utf-8 text
        #expect(contentDeltas.joined() == trickyUtf8Text)
    }
}