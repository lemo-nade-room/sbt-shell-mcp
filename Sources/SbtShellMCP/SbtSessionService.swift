import Foundation

actor SbtSessionService {
  private let runner: any CommandRunning
  private let defaultPromptRegex: String
  private var activeDispatchSessions: Set<String> = []
  private var dispatchWaiters: [String: [CheckedContinuation<Void, Never>]] = [:]

  init(
    runner: any CommandRunning = SubprocessCommandRunner(),
    defaultPromptRegex: String = "sbt:[^>]*>"
  ) {
    self.runner = runner
    self.defaultPromptRegex = defaultPromptRegex
  }

  func ensureSession(request: EnsureSessionRequest) async throws -> EnsureSessionResult {
    try validateSessionId(request.sessionId)

    let workdir = request.workdir ?? FileManager.default.currentDirectoryPath
    let hadSession = try await hasSession(request.sessionId)
    var created = false

    if !hadSession {
      let start = ShellCommand(
        executable: "tmux",
        arguments: [
          "new-session",
          "-d",
          "-s",
          request.sessionId,
          "-c",
          workdir,
          request.startupCommand,
        ]
      )
      let response = try await runner.run(start)
      if response.isSuccess {
        created = true
      } else {
        let stderr = response.stderr.lowercased()
        let duplicateSession = stderr.contains("duplicate session") || stderr.contains("session exists")
        guard duplicateSession, try await hasSession(request.sessionId) else {
          throw SessionServiceError.commandFailed(command: start, response: response)
        }
        created = false
      }
    }

    let pane = try await paneInfo(sessionId: request.sessionId)
    var capture = try await capturePane(sessionId: request.sessionId, historyLines: 400)

    let status: EnsureSessionStatus
    if request.waitForPrompt {
      let wait = try await waitUntil(
        sessionId: request.sessionId,
        timeoutSec: request.bootstrapTimeoutSec,
        pollIntervalMs: 250,
        historyLines: 800,
        matcher: { text in
          try self.matchesRegex(request.promptRegex, in: text)
        }
      )
      capture = wait.output
      status = wait.matched ? .ready : .error
    } else {
      status = created ? .starting : .ready
    }

    return EnsureSessionResult(
      sessionId: request.sessionId,
      created: created,
      status: status,
      paneCommand: pane.command,
      panePid: pane.pid,
      lastLines: Self.tailLines(from: capture, lineCount: 20)
    )
  }

  func listSessions(tailLines: Int) async throws -> ListSessionsResult {
    let normalizedTailLines = max(1, min(tailLines, 40))
    let sessionNames = try await sessionNames()
    var sessions: [SessionSummary] = []

    for sessionId in sessionNames {
      let pane = try await paneInfo(sessionId: sessionId)
      let logs = try await capturePane(sessionId: sessionId, historyLines: max(120, normalizedTailLines * 30))
      sessions.append(
        SessionSummary(
          sessionId: sessionId,
          paneCommand: pane.command,
          isSbtProcess: Self.isSbtProcess(command: pane.command),
          promptReady: try matchesRegex(defaultPromptRegex, in: logs),
          lastLines: Self.tailLines(from: logs, lineCount: normalizedTailLines)
        )
      )
    }

    return ListSessionsResult(sessions: sessions, count: sessions.count)
  }

  func dispatch(
    request: DispatchRequest,
    markerGenerator: @Sendable () -> String = {
      defaultMarkerBase()
    },
    pollIntervalMs: UInt64 = 250,
    timeoutSec: Int = 900
  ) async throws -> DispatchResult {
    try validateSessionId(request.sessionId)
    await enterDispatch(sessionId: request.sessionId)
    defer { leaveDispatch(sessionId: request.sessionId) }

    let startedAt = Date()

    guard try await hasSession(request.sessionId) else {
      return DispatchResult(exitState: .sessionMissing, durationMs: 0, outputTail: [])
    }

    let pane = try await paneInfo(sessionId: request.sessionId)
    guard Self.isSbtProcess(command: pane.command) else {
      return DispatchResult(
        exitState: .error,
        durationMs: Int(Date().timeIntervalSince(startedAt) * 1000),
        outputTail: [
          "Session \(request.sessionId) is not running sbt (pane command: \(pane.command ?? "unknown"))"
        ]
      )
    }

    let markerBase = markerGenerator()
    let startMarker = "\(markerBase)__START"
    let endMarker = "\(markerBase)__DONE"

    try await sendLine(sessionId: request.sessionId, line: "!echo \(startMarker)")
    try await sendLine(sessionId: request.sessionId, line: request.commandBatch)
    try await sendLine(sessionId: request.sessionId, line: "!echo \(endMarker)")

    let waited = try await waitUntil(
      sessionId: request.sessionId,
      timeoutSec: timeoutSec,
      pollIntervalMs: pollIntervalMs,
      historyLines: 1200,
      matcher: { text in
        try self.detectDoneSignal(marker: endMarker, in: text)
      }
    )

    let durationMs = Int(Date().timeIntervalSince(startedAt) * 1000)

    if !waited.matched {
      return DispatchResult(
        exitState: .timeout,
        durationMs: durationMs,
        outputTail: Self.trimmedLines(
          from: waited.output,
          maxCharacterCount: max(1, min(request.maxCaptureCount, 200_000))
        )
      )
    }

    let lines = Self.lines(from: waited.output)
    let markerIndex = lines.lastIndex(where: { $0 == endMarker }) ?? lines.endIndex
    let contextLines: [String]
    if let startIndex = lines.lastIndex(where: { $0 == startMarker }), startIndex < markerIndex {
      contextLines = Array(lines[(startIndex + 1) ..< markerIndex])
    } else {
      let contextStart = max(0, markerIndex - 200)
      contextLines = Array(lines[contextStart ..< markerIndex])
    }
    let hasError = contextLines.contains(where: { $0.lowercased().contains("[error]") })

    return DispatchResult(
      exitState: hasError ? .error : .success,
      durationMs: durationMs,
      outputTail: Self.trimmedLines(
        from: waited.output,
        maxCharacterCount: max(1, min(request.maxCaptureCount, 200_000))
      )
    )
  }

  func logs(request: LogsRequest) async throws -> LogsResult {
    try validateSessionId(request.sessionId)
    let output = try await capturePane(sessionId: request.sessionId, historyLines: 1200)
    return LogsResult(
      lines: Self.trimmedLines(
        from: output,
        maxCharacterCount: max(1, min(request.maxCaptureCount, 200_000))
      )
    )
  }

  func stop(
    request: StopRequest,
    graceTimeoutSec: Int = 3,
    pollIntervalMs: UInt64 = 200
  ) async throws -> StopResult {
    try validateSessionId(request.sessionId)
    let hadSession = try await hasSession(request.sessionId)

    if hadSession {
      if request.force {
        try await runAndRequireSuccess(
          ShellCommand(
            executable: "tmux",
            arguments: ["kill-session", "-t", request.sessionId]
          )
        )
      } else {
        _ = try? await runner.run(
          ShellCommand(
            executable: "tmux",
            arguments: ["send-keys", "-t", request.sessionId, "C-c"]
          )
        )
        let exitedGracefully = try await waitForSessionToDisappear(
          sessionId: request.sessionId,
          timeoutSec: graceTimeoutSec,
          pollIntervalMs: pollIntervalMs
        )

        if !exitedGracefully {
          try await runAndRequireSuccess(
            ShellCommand(
              executable: "tmux",
              arguments: ["kill-session", "-t", request.sessionId]
            )
          )
        }
      }
    }

    let stillAlive = hadSession ? (try await hasSession(request.sessionId)) : false
    return StopResult(sessionId: request.sessionId, hadSession: hadSession, stopped: hadSession && !stillAlive)
  }

  func sessionNames() async throws -> [String] {
    let response = try await runTmux(["list-sessions", "-F", "#{session_name}"])
    if response.isSuccess {
      return Self.lines(from: response.stdout).filter { !$0.isEmpty }
    }

    let message = response.stderr.lowercased()
    if message.contains("no server running") || message.contains("failed to connect to server") {
      return []
    }

    throw SessionServiceError.commandFailed(
      command: ShellCommand(executable: "tmux", arguments: ["list-sessions", "-F", "#{session_name}"]),
      response: response
    )
  }

  private func hasSession(_ sessionId: String) async throws -> Bool {
    let result = try await runTmux(["has-session", "-t", sessionId])
    return result.exitCode == 0
  }

  private func paneInfo(sessionId: String) async throws -> PaneInfo {
    let response = try await runAndRequireSuccess(
      ShellCommand(
        executable: "tmux",
        arguments: ["list-panes", "-t", sessionId, "-F", "#{pane_current_command}\t#{pane_pid}"]
      )
    )

    guard let first = Self.lines(from: response.stdout).first else {
      return PaneInfo(command: nil, pid: nil)
    }

    let parts = first.split(separator: "\t", maxSplits: 1, omittingEmptySubsequences: false)
    let command = parts.isEmpty ? nil : String(parts[0])
    let pid: Int?
    if parts.count > 1 {
      pid = Int(parts[1])
    } else {
      pid = nil
    }

    return PaneInfo(command: command?.isEmpty == true ? nil : command, pid: pid)
  }

  private func capturePane(sessionId: String, historyLines: Int) async throws -> String {
    let response = try await runAndRequireSuccess(
      ShellCommand(
        executable: "tmux",
        arguments: ["capture-pane", "-p", "-t", sessionId, "-S", "-\(max(1, historyLines))"]
      )
    )
    return response.stdout
  }

  private func sendLine(sessionId: String, line: String) async throws {
    try await runAndRequireSuccess(
      ShellCommand(
        executable: "tmux",
        arguments: ["send-keys", "-t", sessionId, "-l", line]
      )
    )

    try await runAndRequireSuccess(
      ShellCommand(
        executable: "tmux",
        arguments: ["send-keys", "-t", sessionId, "C-m"]
      )
    )
  }

  private func waitUntil(
    sessionId: String,
    timeoutSec: Int,
    pollIntervalMs: UInt64,
    historyLines: Int,
    matcher: (String) throws -> Bool
  ) async throws -> (matched: Bool, output: String) {
    let deadline = Date().addingTimeInterval(Double(max(1, timeoutSec)))
    var latestOutput = ""

    while Date() < deadline {
      latestOutput = try await capturePane(sessionId: sessionId, historyLines: historyLines)
      if try matcher(latestOutput) {
        return (true, latestOutput)
      }
      try await Task.sleep(nanoseconds: pollIntervalMs * 1_000_000)
    }

    latestOutput = try await capturePane(sessionId: sessionId, historyLines: historyLines)
    return (false, latestOutput)
  }

  private func waitForSessionToDisappear(
    sessionId: String,
    timeoutSec: Int,
    pollIntervalMs: UInt64
  ) async throws -> Bool {
    let deadline = Date().addingTimeInterval(Double(max(1, timeoutSec)))

    while Date() < deadline {
      if !(try await hasSession(sessionId)) {
        return true
      }
      try await Task.sleep(nanoseconds: pollIntervalMs * 1_000_000)
    }

    return !(try await hasSession(sessionId))
  }

  private func runTmux(_ arguments: [String]) async throws -> CommandResponse {
    try await runner.run(ShellCommand(executable: "tmux", arguments: arguments))
  }

  @discardableResult
  private func runAndRequireSuccess(_ command: ShellCommand) async throws -> CommandResponse {
    let response = try await runner.run(command)
    guard response.isSuccess else {
      throw SessionServiceError.commandFailed(command: command, response: response)
    }
    return response
  }

  private func validateSessionId(_ sessionId: String) throws {
    let range = sessionId.range(of: "^[A-Za-z0-9_.-]{1,64}$", options: .regularExpression)
    guard range != nil else {
      throw SessionServiceError.invalidSessionId(sessionId)
    }
  }

  private func enterDispatch(sessionId: String) async {
    if !activeDispatchSessions.contains(sessionId) {
      activeDispatchSessions.insert(sessionId)
      return
    }

    await withCheckedContinuation { continuation in
      dispatchWaiters[sessionId, default: []].append(continuation)
    }
  }

  private func leaveDispatch(sessionId: String) {
    guard activeDispatchSessions.contains(sessionId) else {
      return
    }

    if var waiters = dispatchWaiters[sessionId], !waiters.isEmpty {
      let next = waiters.removeFirst()
      dispatchWaiters[sessionId] = waiters.isEmpty ? nil : waiters
      next.resume()
      return
    }

    activeDispatchSessions.remove(sessionId)
    dispatchWaiters[sessionId] = nil
  }

  private func matchesRegex(_ pattern: String, in text: String) throws -> Bool {
    let regex: NSRegularExpression
    do {
      regex = try NSRegularExpression(pattern: pattern)
    } catch {
      throw SessionServiceError.invalidPromptRegex(pattern)
    }

    let range = NSRange(text.startIndex ..< text.endIndex, in: text)
    return regex.firstMatch(in: text, options: [], range: range) != nil
  }

  private static func lines(from text: String) -> [String] {
    var lines =
      text
      .replacingOccurrences(of: "\r", with: "")
      .split(separator: "\n", omittingEmptySubsequences: false)
      .map(String.init)

    while lines.last?.isEmpty == true {
      lines.removeLast()
    }

    return lines
  }

  private static func tailLines(from text: String, lineCount: Int) -> [String] {
    let all = lines(from: text)
    return Array(all.suffix(max(1, lineCount)))
  }

  private static func trimmedLines(from text: String, maxCharacterCount: Int) -> [String] {
    let normalized = text.replacingOccurrences(of: "\r", with: "")
    let suffix = suffix(of: normalized, maxCharacterCount: maxCharacterCount)
    return lines(from: suffix)
  }

  private static func suffix(of text: String, maxCharacterCount: Int) -> String {
    guard text.count > maxCharacterCount else {
      return text
    }

    let startIndex = text.index(text.endIndex, offsetBy: -maxCharacterCount)
    return String(text[startIndex...])
  }

  private static func isSbtProcess(command: String?) -> Bool {
    guard let command else {
      return false
    }

    let normalized = command.lowercased()
    return normalized == "sbt" || normalized == "java" || normalized.contains("sbt")
  }

  private func detectDoneSignal(marker: String, in text: String) throws -> Bool {
    let lines = Self.lines(from: text)
    if lines.contains(marker) {
      return true
    }

    for (index, line) in lines.enumerated() where line.contains("!echo \(marker)") {
      if line.contains("[success]") || line.lowercased().contains("[error]") {
        return true
      }

      if index + 1 < lines.count {
        let remaining = lines[(index + 1)...].joined(separator: "\n")
        if remaining.contains("[success]") || remaining.lowercased().contains("[error]") {
          return true
        }
        if try matchesRegex(defaultPromptRegex, in: remaining) {
          return true
        }
      }
    }

    return false
  }

  nonisolated static func defaultMarkerBase() -> String {
    let token = UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(10)
    return "__MCP_\(token)__"
  }
}
