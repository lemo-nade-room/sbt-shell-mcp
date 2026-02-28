import ArgumentParser
import Foundation
import Testing

@testable import SbtShellMCP

@Suite(.serialized)
struct EntrypointTests {
  @Test func ls_validate_acceptsBoundaryValues() throws {
    var one = SbtShellMCP.Ls()
    one.tailLines = 1
    try one.validate()

    var forty = SbtShellMCP.Ls()
    forty.tailLines = 40
    try forty.validate()
  }

  @Test func ls_validate_rejectsOutOfRange() {
    var zero = SbtShellMCP.Ls()
    zero.tailLines = 0
    #expect(throws: ValidationError.self) {
      try zero.validate()
    }

    var over = SbtShellMCP.Ls()
    over.tailLines = 41
    #expect(throws: ValidationError.self) {
      try over.validate()
    }
  }

  @Test func ls_run_printsNoSessionMessageWhenEmpty() async throws {
    let output = OutputBuffer()

    try await withLsHooks(
      sessionServiceFactory: {
        StubSessionListingService(result: ListSessionsResult(sessions: [], count: 0))
      },
      lineWriter: { line in
        output.append(line)
      },
      operation: {
        var command = try SbtShellMCP.Ls.parse([])
        try await command.run()
      }
    )

    #expect(output.lines == ["No tmux sessions found"])
  }

  @Test func ls_run_printsTableForSessions() async throws {
    let output = OutputBuffer()

    try await withLsHooks(
      sessionServiceFactory: {
        StubSessionListingService(
          result: ListSessionsResult(
            sessions: [
              SessionSummary(
                sessionId: "sbt-main",
                paneCommand: "sbt",
                isSbtProcess: true,
                promptReady: true,
                lastLines: ["sbt:demo>"]
              ),
              SessionSummary(
                sessionId: "misc",
                paneCommand: nil,
                isSbtProcess: false,
                promptReady: false,
                lastLines: ["bash$"]
              ),
            ],
            count: 2
          )
        )
      },
      lineWriter: { line in
        output.append(line)
      },
      operation: {
        var command = try SbtShellMCP.Ls.parse([])
        try await command.run()
      }
    )

    #expect(output.lines.count == 3)
    #expect(output.lines[0] == "session\tpane\tis_sbt\tprompt_ready\tattach")
    #expect(output.lines[1].contains("sbt-main\tsbt\tyes\tyes\ttmux attach -t sbt-main"))
    #expect(output.lines[2].contains("misc\t-\tno\tno\ttmux attach -t misc"))
  }

  @Test func attach_run_throwsFailureWhenExecutorReturnsFalse() async throws {
    try await withAttachExecutor(
      { _ in false },
      operation: {
        var command = try SbtShellMCP.Attach.parse(["sbt-main"])
        await #expect(throws: ExitCode.self) {
          try await command.run()
        }
      }
    )
  }

  @Test func attach_run_succeedsWhenExecutorReturnsTrue() async throws {
    try await withAttachExecutor(
      { _ in true },
      operation: {
        var command = try SbtShellMCP.Attach.parse(["sbt-main"])
        try await command.run()
      }
    )
  }

  @Test func serve_run_invokesMcpServer() async throws {
    let probe = RunProbe()

    try await withServeFactory(
      {
        StubMCPServer {
          probe.markRan()
        }
      },
      operation: {
        var command = SbtShellMCP.Serve()
        try await command.run()
      }
    )

    #expect(probe.didRun)
  }
}

fileprivate func withLsHooks<T>(
  sessionServiceFactory: @escaping @Sendable () -> any SessionListingService,
  lineWriter: @escaping @Sendable (String) -> Void,
  operation: () async throws -> T
) async throws -> T {
  await SbtShellMCP.Ls.setTestingHooks(
    sessionServiceFactory: sessionServiceFactory,
    lineWriter: lineWriter
  )

  do {
    let value = try await operation()
    await SbtShellMCP.Ls.resetTestingHooks()
    return value
  } catch {
    await SbtShellMCP.Ls.resetTestingHooks()
    throw error
  }
}

fileprivate func withAttachExecutor<T>(
  _ executor: @escaping @Sendable (String) async throws -> Bool,
  operation: () async throws -> T
) async throws -> T {
  await SbtShellMCP.Attach.setTestingAttachExecutor(executor)

  do {
    let value = try await operation()
    await SbtShellMCP.Attach.resetTestingAttachExecutor()
    return value
  } catch {
    await SbtShellMCP.Attach.resetTestingAttachExecutor()
    throw error
  }
}

fileprivate func withServeFactory<T>(
  _ factory: @escaping @Sendable () -> any MCPServing,
  operation: () async throws -> T
) async throws -> T {
  await SbtShellMCP.Serve.setTestingServerFactory(factory)

  do {
    let value = try await operation()
    await SbtShellMCP.Serve.resetTestingServerFactory()
    return value
  } catch {
    await SbtShellMCP.Serve.resetTestingServerFactory()
    throw error
  }
}

fileprivate struct StubSessionListingService: SessionListingService {
  let result: ListSessionsResult

  func listSessions(tailLines: Int) async throws -> ListSessionsResult {
    result
  }
}

fileprivate final class OutputBuffer: @unchecked Sendable {
  private let lock = NSLock()
  private var storage: [String] = []

  var lines: [String] {
    lock.lock()
    defer { lock.unlock() }
    return storage
  }

  func append(_ line: String) {
    lock.lock()
    storage.append(line)
    lock.unlock()
  }
}

fileprivate struct StubMCPServer: MCPServing {
  let onRun: @Sendable () -> Void

  func runStdio() async throws {
    onRun()
  }
}

fileprivate final class RunProbe: @unchecked Sendable {
  private let lock = NSLock()
  private var ran = false

  var didRun: Bool {
    lock.lock()
    defer { lock.unlock() }
    return ran
  }

  func markRan() {
    lock.lock()
    ran = true
    lock.unlock()
  }
}
