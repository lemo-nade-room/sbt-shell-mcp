import Foundation
import Testing

@testable import SbtShellMCP

fileprivate struct TestCommandError: Error, Equatable {
  let message: String
}

fileprivate struct ScriptStep {
  let expected: ShellCommand
  let result: Result<CommandResponse, any Error>
}

private actor ScriptedCommandRunner: CommandRunning {
  private var scripts: [ScriptStep]

  init(_ scripts: [ScriptStep]) {
    self.scripts = scripts
  }

  func run(_ command: ShellCommand) async throws -> CommandResponse {
    guard !scripts.isEmpty else {
      throw TestCommandError(message: "Unexpected command: \(command)")
    }

    let step = scripts.removeFirst()
    guard command == step.expected else {
      throw TestCommandError(
        message: "Command mismatch. expected=\(step.expected) actual=\(command)"
      )
    }

    return try step.result.get()
  }

  func assertExhausted() throws {
    guard scripts.isEmpty else {
      throw TestCommandError(message: "Unconsumed scripted steps: \(scripts.count)")
    }
  }
}

fileprivate func tmuxStep(_ arguments: [String], _ result: Result<CommandResponse, any Error>) -> ScriptStep {
  ScriptStep(expected: ShellCommand(executable: "tmux", arguments: arguments), result: result)
}

fileprivate func ok(_ stdout: String = "", _ stderr: String = "") -> Result<CommandResponse, any Error> {
  .success(CommandResponse(exitCode: 0, stdout: stdout, stderr: stderr))
}

fileprivate func ng(
  _ code: Int32 = 1,
  _ stdout: String = "",
  _ stderr: String = ""
) -> Result<CommandResponse, any Error> {
  .success(CommandResponse(exitCode: code, stdout: stdout, stderr: stderr))
}

@Test func ensureSession_createsAndWaitsForPrompt() async throws {
  let runner = ScriptedCommandRunner([
    tmuxStep(["has-session", "-t", "sbt-main"], ng(1, "", "can't find session")),
    tmuxStep(["new-session", "-d", "-s", "sbt-main", "-c", "/tmp", "sbt"], ok()),
    tmuxStep(["list-panes", "-t", "sbt-main", "-F", "#{pane_current_command}\t#{pane_pid}"], ok("sbt\t1234\n")),
    tmuxStep(["capture-pane", "-p", "-t", "sbt-main", "-S", "-400"], ok("[info] compiling\n")),
    tmuxStep(["capture-pane", "-p", "-t", "sbt-main", "-S", "-800"], ok("[info] compiling\nsbt:demo>\n")),
  ])
  let service = SbtSessionService(runner: runner)

  let result = try await service.ensureSession(
    request: EnsureSessionRequest(
      sessionId: "sbt-main",
      workdir: "/tmp",
      startupCommand: "sbt",
      waitForPrompt: true,
      promptRegex: "sbt:[^>]*>",
      bootstrapTimeoutSec: 30
    )
  )

  #expect(result.sessionId == "sbt-main")
  #expect(result.created)
  #expect(result.status == .ready)
  #expect(result.paneCommand == "sbt")
  #expect(result.panePid == 1234)
  #expect(result.lastLines.contains("sbt:demo>"))
  try await runner.assertExhausted()
}

@Test func ensureSession_rejectsInvalidSessionId() async {
  let runner = ScriptedCommandRunner([])
  let service = SbtSessionService(runner: runner)

  await #expect(throws: SessionServiceError.self) {
    _ = try await service.ensureSession(
      request: EnsureSessionRequest(sessionId: "invalid session")
    )
  }
  try? await runner.assertExhausted()
}

@Test func ensureSession_returnsErrorWhenPromptDoesNotAppear() async throws {
  let runner = ScriptedCommandRunner([
    tmuxStep(["has-session", "-t", "sbt-main"], ok()),
    tmuxStep(["list-panes", "-t", "sbt-main", "-F", "#{pane_current_command}\t#{pane_pid}"], ok("sbt\t111\n")),
    tmuxStep(["capture-pane", "-p", "-t", "sbt-main", "-S", "-400"], ok("[info] warm\n")),
    tmuxStep(["capture-pane", "-p", "-t", "sbt-main", "-S", "-800"], ok("[info] still starting\n")),
    tmuxStep(["capture-pane", "-p", "-t", "sbt-main", "-S", "-800"], ok("[info] still starting\n")),
    tmuxStep(["capture-pane", "-p", "-t", "sbt-main", "-S", "-800"], ok("[info] still starting\n")),
    tmuxStep(["capture-pane", "-p", "-t", "sbt-main", "-S", "-800"], ok("[info] still starting\n")),
    tmuxStep(["capture-pane", "-p", "-t", "sbt-main", "-S", "-800"], ok("[info] still starting\n")),
  ])
  let service = SbtSessionService(runner: runner)

  let result = try await service.ensureSession(
    request: EnsureSessionRequest(
      sessionId: "sbt-main",
      waitForPrompt: true,
      promptRegex: "sbt:[^>]*>",
      bootstrapTimeoutSec: 1
    )
  )

  #expect(!result.created)
  #expect(result.status == .error)
  try await runner.assertExhausted()
}

@Test func ensureSession_rejectsInvalidPromptRegex() async throws {
  let runner = ScriptedCommandRunner([
    tmuxStep(["has-session", "-t", "sbt-main"], ok()),
    tmuxStep(["list-panes", "-t", "sbt-main", "-F", "#{pane_current_command}\t#{pane_pid}"], ok("sbt\t111\n")),
    tmuxStep(["capture-pane", "-p", "-t", "sbt-main", "-S", "-400"], ok("[info] warm\n")),
    tmuxStep(["capture-pane", "-p", "-t", "sbt-main", "-S", "-800"], ok("[info] warm\n")),
  ])
  let service = SbtSessionService(runner: runner)

  await #expect(throws: SessionServiceError.self) {
    _ = try await service.ensureSession(
      request: EnsureSessionRequest(
        sessionId: "sbt-main",
        waitForPrompt: true,
        promptRegex: "(",
        bootstrapTimeoutSec: 1
      )
    )
  }
  try await runner.assertExhausted()
}

@Test func ensureSession_handlesDuplicateSessionRace() async throws {
  let runner = ScriptedCommandRunner([
    tmuxStep(["has-session", "-t", "sbt-main"], ng(1, "", "can't find session")),
    tmuxStep(
      ["new-session", "-d", "-s", "sbt-main", "-c", "/tmp", "sbt"],
      ng(1, "", "duplicate session: sbt-main")
    ),
    tmuxStep(["has-session", "-t", "sbt-main"], ok()),
    tmuxStep(["list-panes", "-t", "sbt-main", "-F", "#{pane_current_command}\t#{pane_pid}"], ok("sbt\t200\n")),
    tmuxStep(["capture-pane", "-p", "-t", "sbt-main", "-S", "-400"], ok("sbt:demo>\n")),
  ])
  let service = SbtSessionService(runner: runner)

  let result = try await service.ensureSession(
    request: EnsureSessionRequest(
      sessionId: "sbt-main",
      workdir: "/tmp",
      waitForPrompt: false
    )
  )

  #expect(!result.created)
  #expect(result.status == .ready)
  try await runner.assertExhausted()
}

@Test func dispatch_returnsSessionMissingWhenTmuxSessionIsAbsent() async throws {
  let runner = ScriptedCommandRunner([
    tmuxStep(["has-session", "-t", "sbt-main"], ng(1, "", "can't find session"))
  ])
  let service = SbtSessionService(runner: runner)

  let result = try await service.dispatch(
    request: DispatchRequest(
      sessionId: "sbt-main",
      commandBatch: "compile",
      maxCaptureCount: 5000
    )
  )

  #expect(result.exitState == .sessionMissing)
  try await runner.assertExhausted()
}

@Test func dispatch_detectsErrorMarkersOnlyInsideCurrentWindow() async throws {
  let runner = ScriptedCommandRunner([
    tmuxStep(["has-session", "-t", "sbt-main"], ok()),
    tmuxStep(["list-panes", "-t", "sbt-main", "-F", "#{pane_current_command}\t#{pane_pid}"], ok("sbt\t101\n")),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "!echo TOKEN__START"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-m"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "compile"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-m"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "!echo TOKEN__DONE"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-m"], ok()),
    tmuxStep(
      ["capture-pane", "-p", "-t", "sbt-main", "-S", "-1200"],
      ok("[error] old\nTOKEN__START\n[error] current\nTOKEN__DONE\n")
    ),
  ])
  let service = SbtSessionService(runner: runner)

  let result = try await service.dispatch(
    request: DispatchRequest(
      sessionId: "sbt-main",
      commandBatch: "compile",
      maxCaptureCount: 5000
    ),
    markerGenerator: { "TOKEN" },
    pollIntervalMs: 10,
    timeoutSec: 1
  )

  #expect(result.exitState == .error)
  try await runner.assertExhausted()
}

@Test func dispatch_waitsForMarkerOutputLine() async throws {
  let runner = ScriptedCommandRunner([
    tmuxStep(["has-session", "-t", "sbt-main"], ok()),
    tmuxStep(["list-panes", "-t", "sbt-main", "-F", "#{pane_current_command}\t#{pane_pid}"], ok("sbt\t101\n")),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "!echo TOKEN__START"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-m"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "compile"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-m"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "!echo TOKEN__DONE"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-m"], ok()),
    tmuxStep(["capture-pane", "-p", "-t", "sbt-main", "-S", "-1200"], ok("TOKEN__START\n!echo TOKEN__DONE\n")),
    tmuxStep(["capture-pane", "-p", "-t", "sbt-main", "-S", "-1200"], ok("TOKEN__START\n[success]\nTOKEN__DONE\n")),
  ])
  let service = SbtSessionService(runner: runner)

  let result = try await service.dispatch(
    request: DispatchRequest(
      sessionId: "sbt-main",
      commandBatch: "compile",
      maxCaptureCount: 5000
    ),
    markerGenerator: { "TOKEN" },
    pollIntervalMs: 1,
    timeoutSec: 1
  )

  #expect(result.exitState == .success)
  try await runner.assertExhausted()
}

@Test func dispatch_acceptsEchoMarkerWhenSuccessAppearsAfter() async throws {
  let runner = ScriptedCommandRunner([
    tmuxStep(["has-session", "-t", "sbt-main"], ok()),
    tmuxStep(["list-panes", "-t", "sbt-main", "-F", "#{pane_current_command}\t#{pane_pid}"], ok("sbt\t101\n")),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "!echo TOKEN__START"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-m"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "compile"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-m"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "!echo TOKEN__DONE"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-m"], ok()),
    tmuxStep(["capture-pane", "-p", "-t", "sbt-main", "-S", "-1200"], ok("TOKEN__START\n!echo TOKEN__DONE\n")),
    tmuxStep(
      ["capture-pane", "-p", "-t", "sbt-main", "-S", "-1200"],
      ok("TOKEN__START\n!echo TOKEN__DONE\n[success] Total time: 0 s\nsbt:demo>\n")
    ),
  ])
  let service = SbtSessionService(runner: runner)

  let result = try await service.dispatch(
    request: DispatchRequest(
      sessionId: "sbt-main",
      commandBatch: "compile",
      maxCaptureCount: 5000
    ),
    markerGenerator: { "TOKEN" },
    pollIntervalMs: 1,
    timeoutSec: 1
  )

  #expect(result.exitState == .success)
  try await runner.assertExhausted()
}

@Test func dispatch_returnsTimeoutWhenDoneMarkerNeverAppears() async throws {
  let runner = ScriptedCommandRunner([
    tmuxStep(["has-session", "-t", "sbt-main"], ok()),
    tmuxStep(["list-panes", "-t", "sbt-main", "-F", "#{pane_current_command}\t#{pane_pid}"], ok("sbt\t101\n")),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "!echo TOKEN__START"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-m"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "compile"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-m"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "!echo TOKEN__DONE"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-m"], ok()),
    tmuxStep(["capture-pane", "-p", "-t", "sbt-main", "-S", "-1200"], ok("TOKEN__START\nstill running\n")),
    tmuxStep(["capture-pane", "-p", "-t", "sbt-main", "-S", "-1200"], ok("TOKEN__START\nstill running\n")),
    tmuxStep(["capture-pane", "-p", "-t", "sbt-main", "-S", "-1200"], ok("TOKEN__START\nstill running\n")),
    tmuxStep(["capture-pane", "-p", "-t", "sbt-main", "-S", "-1200"], ok("TOKEN__START\nstill running\n")),
    tmuxStep(["capture-pane", "-p", "-t", "sbt-main", "-S", "-1200"], ok("TOKEN__START\nstill running\n")),
  ])
  let service = SbtSessionService(runner: runner)

  let result = try await service.dispatch(
    request: DispatchRequest(
      sessionId: "sbt-main",
      commandBatch: "compile",
      maxCaptureCount: 12
    ),
    markerGenerator: { "TOKEN" },
    pollIntervalMs: 250,
    timeoutSec: 1
  )

  #expect(result.exitState == .timeout)
  #expect(!result.outputTail.isEmpty)
  try await runner.assertExhausted()
}

@Test func stop_respectsForceFlag() async throws {
  let runner = ScriptedCommandRunner([
    tmuxStep(["has-session", "-t", "sbt-main"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-c"], ok()),
    tmuxStep(["has-session", "-t", "sbt-main"], ok()),
    tmuxStep(["has-session", "-t", "sbt-main"], ok()),
    tmuxStep(["kill-session", "-t", "sbt-main"], ok()),
    tmuxStep(["has-session", "-t", "sbt-main"], ng(1)),
    tmuxStep(["has-session", "-t", "sbt-main"], ok()),
    tmuxStep(["kill-session", "-t", "sbt-main"], ok()),
    tmuxStep(["has-session", "-t", "sbt-main"], ng(1)),
  ])
  let service = SbtSessionService(runner: runner)

  let soft = try await service.stop(
    request: StopRequest(sessionId: "sbt-main", force: false),
    graceTimeoutSec: 1,
    pollIntervalMs: 1000
  )
  #expect(soft.hadSession)
  #expect(soft.stopped)

  let hard = try await service.stop(request: StopRequest(sessionId: "sbt-main", force: true))
  #expect(hard.hadSession)
  #expect(hard.stopped)
  try await runner.assertExhausted()
}

@Test func listSessions_collectsPaneInfoAndTailLines() async throws {
  let runner = ScriptedCommandRunner([
    tmuxStep(["list-sessions", "-F", "#{session_name}"], ok("sbt-main\nother\n")),
    tmuxStep(["list-panes", "-t", "sbt-main", "-F", "#{pane_current_command}\t#{pane_pid}"], ok("sbt\t101\n")),
    tmuxStep(["capture-pane", "-p", "-t", "sbt-main", "-S", "-120"], ok("[info] warm\nsbt:repo>\n")),
    tmuxStep(["list-panes", "-t", "other", "-F", "#{pane_current_command}\t#{pane_pid}"], ok("bash\t202\n")),
    tmuxStep(["capture-pane", "-p", "-t", "other", "-S", "-120"], ok("hello\n")),
  ])
  let service = SbtSessionService(runner: runner)

  let result = try await service.listSessions(tailLines: 1)

  #expect(result.count == 2)
  #expect(result.sessions[0].sessionId == "sbt-main")
  #expect(result.sessions[0].isSbtProcess)
  #expect(result.sessions[0].promptReady)
  #expect(result.sessions[0].lastLines == ["sbt:repo>"])
  #expect(result.sessions[1].sessionId == "other")
  #expect(!result.sessions[1].isSbtProcess)
  try await runner.assertExhausted()
}

@Test func ensureSession_createdWithoutPromptWait_isStarting() async throws {
  let runner = ScriptedCommandRunner([
    tmuxStep(["has-session", "-t", "sbt-main"], ng(1, "", "can't find session")),
    tmuxStep(["new-session", "-d", "-s", "sbt-main", "-c", "/tmp", "sbt"], ok()),
    tmuxStep(["list-panes", "-t", "sbt-main", "-F", "#{pane_current_command}\t#{pane_pid}"], ok("sbt\t123\n")),
    tmuxStep(["capture-pane", "-p", "-t", "sbt-main", "-S", "-400"], ok("booting\n")),
  ])
  let service = SbtSessionService(runner: runner)

  let result = try await service.ensureSession(
    request: EnsureSessionRequest(
      sessionId: "sbt-main",
      workdir: "/tmp",
      waitForPrompt: false
    )
  )

  #expect(result.created)
  #expect(result.status == .starting)
  try await runner.assertExhausted()
}

@Test func ensureSession_failsWhenListPanesCommandFails() async {
  let runner = ScriptedCommandRunner([
    tmuxStep(["has-session", "-t", "sbt-main"], ok()),
    tmuxStep(["list-panes", "-t", "sbt-main", "-F", "#{pane_current_command}\t#{pane_pid}"], ng(1, "", "boom")),
  ])
  let service = SbtSessionService(runner: runner)

  await #expect(throws: SessionServiceError.self) {
    _ = try await service.ensureSession(request: EnsureSessionRequest(sessionId: "sbt-main"))
  }
  try? await runner.assertExhausted()
}

@Test func ensureSession_handlesPaneInfoBoundaries() async throws {
  let runner = ScriptedCommandRunner([
    tmuxStep(["has-session", "-t", "sbt-empty"], ok()),
    tmuxStep(["list-panes", "-t", "sbt-empty", "-F", "#{pane_current_command}\t#{pane_pid}"], ok("\n")),
    tmuxStep(["capture-pane", "-p", "-t", "sbt-empty", "-S", "-400"], ok("sbt:empty>\n")),
    tmuxStep(["has-session", "-t", "sbt-nonint"], ok()),
    tmuxStep(["list-panes", "-t", "sbt-nonint", "-F", "#{pane_current_command}\t#{pane_pid}"], ok("sbt\tabc\n")),
    tmuxStep(["capture-pane", "-p", "-t", "sbt-nonint", "-S", "-400"], ok("sbt:nonint>\n")),
    tmuxStep(["has-session", "-t", "sbt-emptycmd"], ok()),
    tmuxStep(["list-panes", "-t", "sbt-emptycmd", "-F", "#{pane_current_command}\t#{pane_pid}"], ok("\t77\n")),
    tmuxStep(["capture-pane", "-p", "-t", "sbt-emptycmd", "-S", "-400"], ok("sbt:emptycmd>\n")),
    tmuxStep(["has-session", "-t", "sbt-notab"], ok()),
    tmuxStep(["list-panes", "-t", "sbt-notab", "-F", "#{pane_current_command}\t#{pane_pid}"], ok("sbt\n")),
    tmuxStep(["capture-pane", "-p", "-t", "sbt-notab", "-S", "-400"], ok("sbt:notab>\n")),
  ])
  let service = SbtSessionService(runner: runner)

  let empty = try await service.ensureSession(
    request: EnsureSessionRequest(sessionId: "sbt-empty", waitForPrompt: false)
  )
  #expect(empty.paneCommand == nil)
  #expect(empty.panePid == nil)

  let nonInt = try await service.ensureSession(
    request: EnsureSessionRequest(sessionId: "sbt-nonint", waitForPrompt: false)
  )
  #expect(nonInt.paneCommand == "sbt")
  #expect(nonInt.panePid == nil)

  let emptyCommand = try await service.ensureSession(
    request: EnsureSessionRequest(sessionId: "sbt-emptycmd", waitForPrompt: false)
  )
  #expect(emptyCommand.paneCommand == nil)
  #expect(emptyCommand.panePid == 77)

  let noTab = try await service.ensureSession(
    request: EnsureSessionRequest(sessionId: "sbt-notab", waitForPrompt: false)
  )
  #expect(noTab.paneCommand == "sbt")
  #expect(noTab.panePid == nil)

  try await runner.assertExhausted()
}

@Test func dispatch_isSerializedPerSession() async throws {
  let runner = ScriptedCommandRunner([
    tmuxStep(["has-session", "-t", "sbt-main"], ok()),
    tmuxStep(["list-panes", "-t", "sbt-main", "-F", "#{pane_current_command}\t#{pane_pid}"], ok("sbt\t101\n")),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "!echo TOKEN_A__START"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-m"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "compile"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-m"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "!echo TOKEN_A__DONE"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-m"], ok()),
    tmuxStep(["capture-pane", "-p", "-t", "sbt-main", "-S", "-1200"], ok("TOKEN_A__START\nrunning\n")),
    tmuxStep(
      ["capture-pane", "-p", "-t", "sbt-main", "-S", "-1200"],
      ok("TOKEN_A__START\n[success]\nTOKEN_A__DONE\n")
    ),
    tmuxStep(["has-session", "-t", "sbt-main"], ok()),
    tmuxStep(["list-panes", "-t", "sbt-main", "-F", "#{pane_current_command}\t#{pane_pid}"], ok("sbt\t101\n")),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "!echo TOKEN_B__START"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-m"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "test"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-m"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "!echo TOKEN_B__DONE"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-m"], ok()),
    tmuxStep(
      ["capture-pane", "-p", "-t", "sbt-main", "-S", "-1200"],
      ok("TOKEN_B__START\n[success]\nTOKEN_B__DONE\n")
    ),
  ])
  let service = SbtSessionService(runner: runner)

  let firstTask = Task {
    try await service.dispatch(
      request: DispatchRequest(sessionId: "sbt-main", commandBatch: "compile"),
      markerGenerator: { "TOKEN_A" },
      pollIntervalMs: 300,
      timeoutSec: 1
    )
  }
  try await Task.sleep(nanoseconds: 10_000_000)
  let secondTask = Task {
    try await service.dispatch(
      request: DispatchRequest(sessionId: "sbt-main", commandBatch: "test"),
      markerGenerator: { "TOKEN_B" },
      pollIntervalMs: 1,
      timeoutSec: 1
    )
  }

  let first = try await firstTask.value
  let second = try await secondTask.value
  #expect(first.exitState == .success)
  #expect(second.exitState == .success)

  try await runner.assertExhausted()
}

@Test func dispatch_returnsErrorWhenPaneIsNotSbt() async throws {
  let runner = ScriptedCommandRunner([
    tmuxStep(["has-session", "-t", "sbt-main"], ok()),
    tmuxStep(["list-panes", "-t", "sbt-main", "-F", "#{pane_current_command}\t#{pane_pid}"], ok("bash\t777\n")),
  ])
  let service = SbtSessionService(runner: runner)

  let result = try await service.dispatch(
    request: DispatchRequest(sessionId: "sbt-main", commandBatch: "compile")
  )

  #expect(result.exitState == .error)
  #expect(result.outputTail.first?.contains("not running sbt") == true)
  try await runner.assertExhausted()
}

@Test func dispatch_failsWhenSendKeysFails() async {
  let runner = ScriptedCommandRunner([
    tmuxStep(["has-session", "-t", "sbt-main"], ok()),
    tmuxStep(["list-panes", "-t", "sbt-main", "-F", "#{pane_current_command}\t#{pane_pid}"], ok("sbt\t101\n")),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "!echo TOKEN__START"], ng(1, "", "broken")),
  ])
  let service = SbtSessionService(runner: runner)

  await #expect(throws: SessionServiceError.self) {
    _ = try await service.dispatch(
      request: DispatchRequest(sessionId: "sbt-main", commandBatch: "compile"),
      markerGenerator: { "TOKEN" }
    )
  }
  try? await runner.assertExhausted()
}

@Test func dispatch_treatsUppercaseErrorLineAsFailure() async throws {
  let runner = ScriptedCommandRunner([
    tmuxStep(["has-session", "-t", "sbt-main"], ok()),
    tmuxStep(["list-panes", "-t", "sbt-main", "-F", "#{pane_current_command}\t#{pane_pid}"], ok("sbt\t101\n")),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "!echo TOKEN__START"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-m"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "compile"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-m"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "!echo TOKEN__DONE"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-m"], ok()),
    tmuxStep(
      ["capture-pane", "-p", "-t", "sbt-main", "-S", "-1200"],
      ok("TOKEN__START\n[ERROR] broken\nTOKEN__DONE\n")
    ),
  ])
  let service = SbtSessionService(runner: runner)

  let result = try await service.dispatch(
    request: DispatchRequest(sessionId: "sbt-main", commandBatch: "compile"),
    markerGenerator: { "TOKEN" }
  )

  #expect(result.exitState == .error)
  try await runner.assertExhausted()
}

@Test func logs_failsWhenCapturePaneFails() async {
  let runner = ScriptedCommandRunner([
    tmuxStep(["capture-pane", "-p", "-t", "sbt-main", "-S", "-1200"], ng(1, "", "capture failed"))
  ])
  let service = SbtSessionService(runner: runner)

  await #expect(throws: SessionServiceError.self) {
    _ = try await service.logs(request: LogsRequest(sessionId: "sbt-main"))
  }
  try? await runner.assertExhausted()
}

@Test func stop_softStopSkipsKillWhenSessionDisappears() async throws {
  let runner = ScriptedCommandRunner([
    tmuxStep(["has-session", "-t", "sbt-main"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-c"], ok()),
    tmuxStep(["has-session", "-t", "sbt-main"], ng(1)),
    tmuxStep(["has-session", "-t", "sbt-main"], ng(1)),
  ])
  let service = SbtSessionService(runner: runner)

  let result = try await service.stop(
    request: StopRequest(sessionId: "sbt-main", force: false),
    graceTimeoutSec: 1,
    pollIntervalMs: 1000
  )

  #expect(result.hadSession)
  #expect(result.stopped)
  try await runner.assertExhausted()
}

@Test func stop_forceStopThrowsWhenKillFails() async {
  let runner = ScriptedCommandRunner([
    tmuxStep(["has-session", "-t", "sbt-main"], ok()),
    tmuxStep(["kill-session", "-t", "sbt-main"], ng(1, "", "permission denied")),
  ])
  let service = SbtSessionService(runner: runner)

  await #expect(throws: SessionServiceError.self) {
    _ = try await service.stop(request: StopRequest(sessionId: "sbt-main", force: true))
  }
  try? await runner.assertExhausted()
}

@Test func listSessions_handlesNoServerRunningMessage() async throws {
  let runner = ScriptedCommandRunner([
    tmuxStep(["list-sessions", "-F", "#{session_name}"], ng(1, "", "no server running on /tmp/tmux-1000/default"))
  ])
  let service = SbtSessionService(runner: runner)

  let result = try await service.listSessions(tailLines: 5)
  #expect(result.count == 0)
  #expect(result.sessions.isEmpty)
  try await runner.assertExhausted()
}

@Test func listSessions_throwsWhenListSessionsFailsUnexpectedly() async {
  let runner = ScriptedCommandRunner([
    tmuxStep(["list-sessions", "-F", "#{session_name}"], ng(1, "", "permission denied"))
  ])
  let service = SbtSessionService(runner: runner)

  await #expect(throws: SessionServiceError.self) {
    _ = try await service.listSessions(tailLines: 5)
  }
  try? await runner.assertExhausted()
}

@Test func defaultMarkerBase_isShortAndStablePrefix() {
  let marker = SbtSessionService.defaultMarkerBase()
  #expect(marker.hasPrefix("__MCP_"))
  #expect(marker.hasSuffix("__"))
  #expect(marker.count <= 20)
}

@Test func ensureSession_throwsWhenNewSessionFailsWithoutDuplicate() async {
  let runner = ScriptedCommandRunner([
    tmuxStep(["has-session", "-t", "sbt-main"], ng(1, "", "can't find session")),
    tmuxStep(["new-session", "-d", "-s", "sbt-main", "-c", "/tmp", "sbt"], ng(1, "", "permission denied")),
  ])
  let service = SbtSessionService(runner: runner)

  await #expect(throws: SessionServiceError.self) {
    _ = try await service.ensureSession(
      request: EnsureSessionRequest(
        sessionId: "sbt-main",
        workdir: "/tmp"
      )
    )
  }
  try? await runner.assertExhausted()
}

@Test func dispatch_succeedsWithoutStartMarkerByUsingFallbackWindow() async throws {
  let runner = ScriptedCommandRunner([
    tmuxStep(["has-session", "-t", "sbt-main"], ok()),
    tmuxStep(["list-panes", "-t", "sbt-main", "-F", "#{pane_current_command}\t#{pane_pid}"], ok("sbt\t101\n")),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "!echo TOKEN__START"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-m"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "compile"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-m"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "!echo TOKEN__DONE"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-m"], ok()),
    tmuxStep(
      ["capture-pane", "-p", "-t", "sbt-main", "-S", "-1200"],
      ok("[info] compile\n[success] done\nTOKEN__DONE\n")
    ),
  ])
  let service = SbtSessionService(runner: runner)

  let result = try await service.dispatch(
    request: DispatchRequest(sessionId: "sbt-main", commandBatch: "compile"),
    markerGenerator: { "TOKEN" }
  )

  #expect(result.exitState == .success)
  try await runner.assertExhausted()
}

@Test func dispatch_acceptsPromptAfterEchoMarkerAsDone() async throws {
  let runner = ScriptedCommandRunner([
    tmuxStep(["has-session", "-t", "sbt-main"], ok()),
    tmuxStep(["list-panes", "-t", "sbt-main", "-F", "#{pane_current_command}\t#{pane_pid}"], ok("sbt\t101\n")),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "!echo TOKEN__START"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-m"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "compile"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-m"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "-l", "!echo TOKEN__DONE"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-m"], ok()),
    tmuxStep(
      ["capture-pane", "-p", "-t", "sbt-main", "-S", "-1200"],
      ok("TOKEN__START\n!echo TOKEN__DONE\nsbt:demo>\n")
    ),
  ])
  let service = SbtSessionService(runner: runner)

  let result = try await service.dispatch(
    request: DispatchRequest(sessionId: "sbt-main", commandBatch: "compile"),
    markerGenerator: { "TOKEN" }
  )

  #expect(result.exitState == .success)
  try await runner.assertExhausted()
}

@Test func stop_returnsNotStoppedWhenSessionMissing() async throws {
  let runner = ScriptedCommandRunner([
    tmuxStep(["has-session", "-t", "sbt-main"], ng(1, "", "missing"))
  ])
  let service = SbtSessionService(runner: runner)

  let result = try await service.stop(
    request: StopRequest(sessionId: "sbt-main", force: false)
  )

  #expect(result.hadSession == false)
  #expect(result.stopped == false)
  try await runner.assertExhausted()
}

@Test func stop_softStopContinuesWhenInterruptSendFails() async throws {
  let runner = ScriptedCommandRunner([
    tmuxStep(["has-session", "-t", "sbt-main"], ok()),
    tmuxStep(["send-keys", "-t", "sbt-main", "C-c"], ng(1, "", "failed")),
    tmuxStep(["has-session", "-t", "sbt-main"], ok()),
    tmuxStep(["has-session", "-t", "sbt-main"], ok()),
    tmuxStep(["kill-session", "-t", "sbt-main"], ok()),
    tmuxStep(["has-session", "-t", "sbt-main"], ng(1, "", "missing")),
  ])
  let service = SbtSessionService(runner: runner)

  let result = try await service.stop(
    request: StopRequest(sessionId: "sbt-main", force: false),
    graceTimeoutSec: 1,
    pollIntervalMs: 1000
  )

  #expect(result.hadSession)
  #expect(result.stopped)
  try await runner.assertExhausted()
}

@Test func listSessions_handlesFailedToConnectMessage() async throws {
  let runner = ScriptedCommandRunner([
    tmuxStep(
      ["list-sessions", "-F", "#{session_name}"],
      ng(1, "", "failed to connect to server")
    )
  ])
  let service = SbtSessionService(runner: runner)

  let result = try await service.listSessions(tailLines: 5)
  #expect(result.count == 0)
  #expect(result.sessions.isEmpty)
  try await runner.assertExhausted()
}

@Test func dispatch_rejectsInvalidSessionId() async {
  let service = SbtSessionService(runner: ScriptedCommandRunner([]))
  await #expect(throws: SessionServiceError.self) {
    _ = try await service.dispatch(
      request: DispatchRequest(sessionId: "invalid session", commandBatch: "compile")
    )
  }
}

@Test func logs_rejectsInvalidSessionId() async {
  let service = SbtSessionService(runner: ScriptedCommandRunner([]))
  await #expect(throws: SessionServiceError.self) {
    _ = try await service.logs(request: LogsRequest(sessionId: "invalid session"))
  }
}

@Test func stop_rejectsInvalidSessionId() async {
  let service = SbtSessionService(runner: ScriptedCommandRunner([]))
  await #expect(throws: SessionServiceError.self) {
    _ = try await service.stop(request: StopRequest(sessionId: "invalid session"))
  }
}
