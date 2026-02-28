import Foundation
import MCP

struct SbtShellMCPServer {
  private let sessionService: SbtSessionService

  init(sessionService: SbtSessionService = SbtSessionService()) {
    self.sessionService = sessionService
  }

  func runStdio() async throws {
    let server = Server(
      name: "tmux-sbt MCP Server Contract",
      version: "0.2.0",
      title: "tmux-sbt MCP Server",
      instructions: "MCP-native contract for persistent sbt execution.",
      capabilities: .init(tools: .init(listChanged: true)),
      configuration: .strict
    )

    await server.withMethodHandler(ListTools.self) { _ in
      .init(tools: ToolCatalog.tools)
    }

    await server.withMethodHandler(CallTool.self) { params in
      try await self.handleToolCall(params)
    }

    let transport = StdioTransport()
    try await server.start(transport: transport)
    await server.waitUntilCompleted()
  }

  func handleToolCall(_ params: CallTool.Parameters) async throws -> CallTool.Result {
    do {
      switch params.name {
      case "new":
        let args = try validatedArguments(
          params.arguments,
          allowed: [
            "sessionId",
            "workdir",
            "startupCommand",
            "waitForPrompt",
            "promptRegex",
            "bootstrapTimeoutSec",
          ]
        )

        let request = EnsureSessionRequest(
          sessionId: try stringArg(args, key: "sessionId", defaultValue: "sbt-main"),
          workdir: try optionalStringArg(args, key: "workdir"),
          startupCommand: try stringArg(args, key: "startupCommand", defaultValue: "sbt"),
          waitForPrompt: try boolArg(args, key: "waitForPrompt", defaultValue: true),
          promptRegex: try stringArg(args, key: "promptRegex", defaultValue: "sbt:[^>]*>"),
          bootstrapTimeoutSec: try intArg(
            args,
            key: "bootstrapTimeoutSec",
            defaultValue: 180,
            range: 5 ... 1800
          )
        )

        let result = try await sessionService.ensureSession(request: request)
        return try successResult(message: "Session ensured: \(result.sessionId)", payload: result)

      case "list":
        let args = try validatedArguments(params.arguments, allowed: ["tailLines"])
        let result = try await sessionService.listSessions(
          tailLines: try intArg(args, key: "tailLines", defaultValue: 5, range: 1 ... 40)
        )
        return try successResult(message: "Listed \(result.count) sessions", payload: result)

      case "dispatch":
        let args = try validatedArguments(
          params.arguments,
          allowed: ["sessionId", "commandBatch", "maxCaptureCount"]
        )
        let request = DispatchRequest(
          sessionId: try stringArg(args, key: "sessionId", defaultValue: "sbt-main"),
          commandBatch: try requiredStringArg(args, key: "commandBatch"),
          maxCaptureCount: try intArg(args, key: "maxCaptureCount", defaultValue: 5000, range: 1 ... 200_000)
        )

        let result = try await sessionService.dispatch(request: request)
        return try successResult(message: "Dispatch completed: \(result.exitState.rawValue)", payload: result)

      case "logs":
        let args = try validatedArguments(params.arguments, allowed: ["sessionId", "maxCaptureCount"])
        let request = LogsRequest(
          sessionId: try stringArg(args, key: "sessionId", defaultValue: "sbt-main"),
          maxCaptureCount: try intArg(args, key: "maxCaptureCount", defaultValue: 5000, range: 1 ... 200_000)
        )
        let result = try await sessionService.logs(request: request)
        return try successResult(message: "Captured \(result.lines.count) lines", payload: result)

      case "stop":
        let args = try validatedArguments(params.arguments, allowed: ["sessionId", "force"])
        let request = StopRequest(
          sessionId: try stringArg(args, key: "sessionId", defaultValue: "sbt-main"),
          force: try boolArg(args, key: "force", defaultValue: false)
        )
        let result = try await sessionService.stop(request: request)
        return try successResult(message: "Stopped session: \(result.sessionId)", payload: result)

      default:
        return failureResult(
          ToolCallFailure(
            code: "unknown_tool",
            message: "Unknown tool: \(params.name)",
            data: ["name": .string(params.name)]
          )
        )
      }
    } catch {
      return failureResult(error)
    }
  }

  private func successResult<T: Codable>(message: String, payload: T) throws -> CallTool.Result {
    try .init(
      content: [.text(message)],
      structuredContent: payload,
      isError: false
    )
  }

  private func failureResult(_ error: any Error) -> CallTool.Result {
    let failure: ToolCallFailure
    if let typed = error as? ToolCallFailure {
      failure = typed
    } else {
      failure = ToolCallFailure(
        code: "internal_error",
        message: error.localizedDescription,
        data: nil
      )
    }

    var fields: [String: Value] = [
      "code": .string(failure.code),
      "message": .string(failure.message),
    ]
    if let data = failure.data {
      fields["data"] = .object(data)
    }

    return .init(
      content: [.text(failure.message)],
      structuredContent: .object(fields),
      isError: true
    )
  }

  private func validatedArguments(
    _ arguments: [String: Value]?,
    allowed: Set<String>
  ) throws -> [String: Value] {
    let args = arguments ?? [:]
    let unknownKeys = Set(args.keys).subtracting(allowed)
    if !unknownKeys.isEmpty {
      throw ToolCallFailure(
        code: "invalid_params",
        message: "Unknown arguments: \(unknownKeys.sorted().joined(separator: ", "))",
        data: ["unknownKeys": .array(unknownKeys.sorted().map(Value.string))]
      )
    }
    return args
  }

  private func requiredStringArg(_ arguments: [String: Value], key: String) throws -> String {
    guard let value = arguments[key] else {
      throw ToolCallFailure(
        code: "invalid_params",
        message: "Missing required argument: \(key)",
        data: ["argument": .string(key)]
      )
    }
    guard let stringValue = value.stringValue else {
      throw ToolCallFailure(
        code: "invalid_params",
        message: "Argument \(key) must be a string",
        data: ["argument": .string(key)]
      )
    }
    return stringValue
  }

  private func optionalStringArg(_ arguments: [String: Value], key: String) throws -> String? {
    guard let value = arguments[key] else {
      return nil
    }
    guard let stringValue = value.stringValue else {
      throw ToolCallFailure(
        code: "invalid_params",
        message: "Argument \(key) must be a string",
        data: ["argument": .string(key)]
      )
    }
    return stringValue
  }

  private func stringArg(_ arguments: [String: Value], key: String, defaultValue: String) throws -> String {
    if arguments[key] == nil {
      return defaultValue
    }
    return try requiredStringArg(arguments, key: key)
  }

  private func boolArg(_ arguments: [String: Value], key: String, defaultValue: Bool) throws -> Bool {
    guard let value = arguments[key] else {
      return defaultValue
    }
    guard let boolValue = value.boolValue else {
      throw ToolCallFailure(
        code: "invalid_params",
        message: "Argument \(key) must be a boolean",
        data: ["argument": .string(key)]
      )
    }
    return boolValue
  }

  private func intArg(
    _ arguments: [String: Value],
    key: String,
    defaultValue: Int,
    range: ClosedRange<Int>
  ) throws -> Int {
    let intValue: Int
    if let raw = arguments[key] {
      guard let typedInt = raw.intValue else {
        throw ToolCallFailure(
          code: "invalid_params",
          message: "Argument \(key) must be an integer",
          data: ["argument": .string(key)]
        )
      }
      intValue = typedInt
    } else {
      intValue = defaultValue
    }

    guard range.contains(intValue) else {
      throw ToolCallFailure(
        code: "invalid_params",
        message: "Argument \(key) must be in range \(range.lowerBound)...\(range.upperBound)",
        data: [
          "argument": .string(key),
          "minimum": .int(range.lowerBound),
          "maximum": .int(range.upperBound),
        ]
      )
    }

    return intValue
  }
}

extension SbtShellMCPServer: MCPServing {}

fileprivate struct ToolCallFailure: LocalizedError {
  let code: String
  let message: String
  let data: [String: Value]?

  var errorDescription: String? {
    message
  }
}
