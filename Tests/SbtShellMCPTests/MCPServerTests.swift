import Foundation
import MCP
import Testing

@testable import SbtShellMCP

@Test func new_returnsStructuredSuccessPayload() async throws {
  let runner = ScriptedCommandRunnerForMCP([
    tmuxStepForMCP(["has-session", "-t", "sbt-main"], .init(exitCode: 1, stdout: "", stderr: "missing")),
    tmuxStepForMCP(
      ["new-session", "-d", "-s", "sbt-main", "-c", "/tmp", "sbt"],
      .init(exitCode: 0, stdout: "", stderr: "")
    ),
    tmuxStepForMCP(
      ["list-panes", "-t", "sbt-main", "-F", "#{pane_current_command}\t#{pane_pid}"],
      .init(exitCode: 0, stdout: "sbt\t4242\n", stderr: "")
    ),
    tmuxStepForMCP(
      ["capture-pane", "-p", "-t", "sbt-main", "-S", "-400"],
      .init(exitCode: 0, stdout: "[info] boot\n", stderr: "")
    ),
    tmuxStepForMCP(
      ["capture-pane", "-p", "-t", "sbt-main", "-S", "-800"],
      .init(exitCode: 0, stdout: "[info] boot\nsbt:demo>\n", stderr: "")
    ),
  ])
  let server = SbtShellMCPServer(sessionService: SbtSessionService(runner: runner))

  let result = try await server.handleToolCall(
    .init(
      name: "new",
      arguments: [
        "workdir": .string("/tmp"),
        "waitForPrompt": .bool(true),
      ]
    )
  )

  #expect(result.isError == false)
  let data = successData(from: result)
  #expect(data?["sessionId"]?.stringValue == "sbt-main")
  #expect(data?["status"]?.stringValue == "ready")
  #expect(data?["created"]?.boolValue == true)
  #expect(data?["panePid"]?.intValue == 4242)
  try await runner.assertExhausted()
}

@Test func list_returnsStructuredSuccessPayload() async throws {
  let runner = ScriptedCommandRunnerForMCP([
    tmuxStepForMCP(["list-sessions", "-F", "#{session_name}"], .init(exitCode: 0, stdout: "sbt-main\n", stderr: "")),
    tmuxStepForMCP(
      ["list-panes", "-t", "sbt-main", "-F", "#{pane_current_command}\t#{pane_pid}"],
      .init(exitCode: 0, stdout: "sbt\t99\n", stderr: "")
    ),
    tmuxStepForMCP(
      ["capture-pane", "-p", "-t", "sbt-main", "-S", "-120"],
      .init(exitCode: 0, stdout: "[info] warm\nsbt:demo>\n", stderr: "")
    ),
  ])
  let server = SbtShellMCPServer(sessionService: SbtSessionService(runner: runner))

  let result = try await server.handleToolCall(.init(name: "list", arguments: ["tailLines": .int(4)]))

  #expect(result.isError == false)
  let data = successData(from: result)
  #expect(data?["count"]?.intValue == 1)
  #expect(data?["sessions"]?.arrayValue?.count == 1)
  try await runner.assertExhausted()
}

@Test func dispatch_returnsStructuredPayloadForSessionMissing() async throws {
  let runner = ScriptedCommandRunnerForMCP([
    tmuxStepForMCP(["has-session", "-t", "sbt-main"], .init(exitCode: 1, stdout: "", stderr: "missing"))
  ])
  let server = SbtShellMCPServer(sessionService: SbtSessionService(runner: runner))

  let result = try await server.handleToolCall(
    .init(name: "dispatch", arguments: ["commandBatch": .string("compile")])
  )

  #expect(result.isError == false)
  let data = successData(from: result)
  #expect(data?["exitState"]?.stringValue == "session_missing")
  #expect(data?["durationMs"]?.intValue == 0)
  try await runner.assertExhausted()
}

@Test func logs_returnsStructuredSuccessPayload() async throws {
  let runner = ScriptedCommandRunnerForMCP([
    tmuxStepForMCP(
      ["capture-pane", "-p", "-t", "sbt-main", "-S", "-1200"],
      .init(exitCode: 0, stdout: "a\nb\n", stderr: "")
    )
  ])
  let server = SbtShellMCPServer(sessionService: SbtSessionService(runner: runner))

  let result = try await server.handleToolCall(.init(name: "logs", arguments: [:]))

  #expect(result.isError == false)
  let data = successData(from: result)
  #expect(data?["lines"]?.arrayValue?.count == 2)
  try await runner.assertExhausted()
}

@Test func stop_returnsStructuredSuccessPayload() async throws {
  let runner = ScriptedCommandRunnerForMCP([
    tmuxStepForMCP(["has-session", "-t", "sbt-main"], .init(exitCode: 0, stdout: "", stderr: "")),
    tmuxStepForMCP(["kill-session", "-t", "sbt-main"], .init(exitCode: 0, stdout: "", stderr: "")),
    tmuxStepForMCP(["has-session", "-t", "sbt-main"], .init(exitCode: 1, stdout: "", stderr: "missing")),
  ])
  let server = SbtShellMCPServer(sessionService: SbtSessionService(runner: runner))

  let result = try await server.handleToolCall(
    .init(name: "stop", arguments: ["force": .bool(true)])
  )

  #expect(result.isError == false)
  let data = successData(from: result)
  #expect(data?["sessionId"]?.stringValue == "sbt-main")
  #expect(data?["hadSession"]?.boolValue == true)
  #expect(data?["stopped"]?.boolValue == true)
  try await runner.assertExhausted()
}

@Test func dispatch_requiresCommandBatch() async throws {
  let server = SbtShellMCPServer(sessionService: SbtSessionService(runner: ScriptedCommandRunnerForMCP([])))

  let result = try await server.handleToolCall(.init(name: "dispatch", arguments: [:]))

  #expect(result.isError == true)
  #expect(errorCode(from: result) == "invalid_params")
  #expect(errorMessage(from: result)?.contains("Missing required argument") == true)
  #expect(errorData(from: result)?["argument"]?.stringValue == "commandBatch")
}

@Test func list_rejectsUnknownArguments() async throws {
  let server = SbtShellMCPServer(sessionService: SbtSessionService(runner: ScriptedCommandRunnerForMCP([])))

  let result = try await server.handleToolCall(
    .init(name: "list", arguments: ["unknown": .string("x")])
  )

  #expect(result.isError == true)
  #expect(errorCode(from: result) == "invalid_params")
  #expect(errorMessage(from: result)?.contains("Unknown arguments") == true)
  #expect(errorData(from: result)?["unknownKeys"]?.arrayValue?.count == 1)
}

@Test func dispatch_rejectsOutOfRangeMaxCaptureCount() async throws {
  let server = SbtShellMCPServer(sessionService: SbtSessionService(runner: ScriptedCommandRunnerForMCP([])))

  let result = try await server.handleToolCall(
    .init(
      name: "dispatch",
      arguments: [
        "commandBatch": .string("compile"),
        "maxCaptureCount": .int(0),
      ]
    )
  )

  #expect(result.isError == true)
  #expect(errorCode(from: result) == "invalid_params")
  #expect(errorData(from: result)?["minimum"]?.intValue == 1)
  #expect(errorData(from: result)?["maximum"]?.intValue == 200_000)
}

@Test func unknownTool_returnsUnknownToolError() async throws {
  let server = SbtShellMCPServer(sessionService: SbtSessionService(runner: ScriptedCommandRunnerForMCP([])))

  let result = try await server.handleToolCall(.init(name: "nope", arguments: [:]))

  #expect(result.isError == true)
  #expect(errorCode(from: result) == "unknown_tool")
}

@Test func new_rejectsInvalidWaitForPromptType() async throws {
  let server = SbtShellMCPServer(sessionService: SbtSessionService(runner: ScriptedCommandRunnerForMCP([])))

  let result = try await server.handleToolCall(
    .init(name: "new", arguments: ["waitForPrompt": .string("yes")])
  )

  #expect(result.isError == true)
  #expect(errorCode(from: result) == "invalid_params")
  #expect(errorData(from: result)?["argument"]?.stringValue == "waitForPrompt")
}

@Test func new_rejectsInvalidWorkdirType() async throws {
  let server = SbtShellMCPServer(sessionService: SbtSessionService(runner: ScriptedCommandRunnerForMCP([])))

  let result = try await server.handleToolCall(
    .init(name: "new", arguments: ["workdir": .int(1)])
  )

  #expect(result.isError == true)
  #expect(errorCode(from: result) == "invalid_params")
  #expect(errorData(from: result)?["argument"]?.stringValue == "workdir")
}

@Test func new_usesExplicitSessionIdAndStartupCommand() async throws {
  let runner = ScriptedCommandRunnerForMCP([
    tmuxStepForMCP(["has-session", "-t", "custom"], .init(exitCode: 1, stdout: "", stderr: "missing")),
    tmuxStepForMCP(
      ["new-session", "-d", "-s", "custom", "-c", "/tmp/custom", "sbt -batch"],
      .init(exitCode: 0, stdout: "", stderr: "")
    ),
    tmuxStepForMCP(
      ["list-panes", "-t", "custom", "-F", "#{pane_current_command}\t#{pane_pid}"],
      .init(exitCode: 0, stdout: "sbt\t10\n", stderr: "")
    ),
    tmuxStepForMCP(
      ["capture-pane", "-p", "-t", "custom", "-S", "-400"],
      .init(exitCode: 0, stdout: "booting\n", stderr: "")
    ),
  ])
  let server = SbtShellMCPServer(sessionService: SbtSessionService(runner: runner))

  let result = try await server.handleToolCall(
    .init(
      name: "new",
      arguments: [
        "sessionId": .string("custom"),
        "workdir": .string("/tmp/custom"),
        "startupCommand": .string("sbt -batch"),
        "waitForPrompt": .bool(false),
      ]
    )
  )

  #expect(result.isError == false)
  let data = successData(from: result)
  #expect(data?["sessionId"]?.stringValue == "custom")
  #expect(data?["status"]?.stringValue == "starting")
  try await runner.assertExhausted()
}

@Test func logs_rejectsInvalidMaxCaptureCountType() async throws {
  let server = SbtShellMCPServer(sessionService: SbtSessionService(runner: ScriptedCommandRunnerForMCP([])))

  let result = try await server.handleToolCall(
    .init(name: "logs", arguments: ["maxCaptureCount": .string("a lot")])
  )

  #expect(result.isError == true)
  #expect(errorCode(from: result) == "invalid_params")
  #expect(errorData(from: result)?["argument"]?.stringValue == "maxCaptureCount")
}

@Test func stop_rejectsInvalidForceType() async throws {
  let server = SbtShellMCPServer(sessionService: SbtSessionService(runner: ScriptedCommandRunnerForMCP([])))

  let result = try await server.handleToolCall(
    .init(name: "stop", arguments: ["force": .int(1)])
  )

  #expect(result.isError == true)
  #expect(errorCode(from: result) == "invalid_params")
  #expect(errorData(from: result)?["argument"]?.stringValue == "force")
}

@Test func stop_usesDefaultForceFalseWhenOmitted() async throws {
  let runner = ScriptedCommandRunnerForMCP([
    tmuxStepForMCP(["has-session", "-t", "sbt-main"], .init(exitCode: 0, stdout: "", stderr: "")),
    tmuxStepForMCP(["send-keys", "-t", "sbt-main", "C-c"], .init(exitCode: 0, stdout: "", stderr: "")),
    tmuxStepForMCP(["has-session", "-t", "sbt-main"], .init(exitCode: 1, stdout: "", stderr: "missing")),
    tmuxStepForMCP(["has-session", "-t", "sbt-main"], .init(exitCode: 1, stdout: "", stderr: "missing")),
  ])
  let server = SbtShellMCPServer(sessionService: SbtSessionService(runner: runner))

  let result = try await server.handleToolCall(
    .init(name: "stop", arguments: [:])
  )

  #expect(result.isError == false)
  #expect(successData(from: result)?["stopped"]?.boolValue == true)
  try await runner.assertExhausted()
}

@Test func dispatch_rejectsNonStringCommandBatch() async throws {
  let server = SbtShellMCPServer(sessionService: SbtSessionService(runner: ScriptedCommandRunnerForMCP([])))

  let result = try await server.handleToolCall(
    .init(name: "dispatch", arguments: ["commandBatch": .int(1)])
  )

  #expect(result.isError == true)
  #expect(errorCode(from: result) == "invalid_params")
  #expect(errorData(from: result)?["argument"]?.stringValue == "commandBatch")
}

@Test func list_convertsUnexpectedErrorsToInternalErrorPayload() async throws {
  let server = SbtShellMCPServer(
    sessionService: SbtSessionService(runner: ThrowingCommandRunnerForMCP())
  )

  let result = try await server.handleToolCall(
    .init(name: "list", arguments: [:])
  )

  #expect(result.isError == true)
  #expect(errorCode(from: result) == "internal_error")
  #expect(errorMessage(from: result) == "boom")
}

fileprivate func errorCode(from result: CallTool.Result) -> String? {
  guard let structured = result.structuredContent else {
    return nil
  }
  return structured.objectValue?["code"]?.stringValue
}

fileprivate func errorMessage(from result: CallTool.Result) -> String? {
  guard let structured = result.structuredContent else {
    return nil
  }
  return structured.objectValue?["message"]?.stringValue
}

fileprivate func errorData(from result: CallTool.Result) -> [String: Value]? {
  guard let structured = result.structuredContent else {
    return nil
  }
  return structured.objectValue?["data"]?.objectValue
}

fileprivate func successData(from result: CallTool.Result) -> [String: Value]? {
  result.structuredContent?.objectValue
}

private actor ScriptedCommandRunnerForMCP: CommandRunning {
  private var scripts: [ScriptStepForMCP]

  init(_ scripts: [ScriptStepForMCP]) {
    self.scripts = scripts
  }

  func run(_ command: ShellCommand) async throws -> CommandResponse {
    guard !scripts.isEmpty else {
      throw TestCommandErrorForMCP()
    }
    let step = scripts.removeFirst()
    guard step.matches(command) else {
      throw TestCommandErrorForMCP()
    }
    return step.response
  }

  func assertExhausted() throws {
    guard scripts.isEmpty else {
      throw TestCommandErrorForMCP()
    }
  }
}

fileprivate struct ScriptStepForMCP {
  let matches: @Sendable (ShellCommand) -> Bool
  let response: CommandResponse
}

fileprivate struct TestCommandErrorForMCP: Error {}

fileprivate struct ThrowingCommandRunnerForMCP: CommandRunning {
  func run(_ command: ShellCommand) async throws -> CommandResponse {
    throw ThrowingError()
  }
}

fileprivate struct ThrowingError: LocalizedError {
  var errorDescription: String? {
    "boom"
  }
}

fileprivate func tmuxStepForMCP(_ arguments: [String], _ response: CommandResponse) -> ScriptStepForMCP {
  ScriptStepForMCP(
    matches: { command in
      command == ShellCommand(executable: "tmux", arguments: arguments)
    },
    response: response
  )
}
