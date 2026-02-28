import Foundation

struct EnsureSessionRequest: Sendable {
  var sessionId: String = "sbt-main"
  var workdir: String?
  var startupCommand: String = "sbt"
  var waitForPrompt: Bool = true
  var promptRegex: String = "sbt:[^>]*>"
  var bootstrapTimeoutSec: Int = 180
}

enum EnsureSessionStatus: String, Codable, Sendable {
  case ready
  case starting
  case error
}

struct EnsureSessionResult: Codable, Equatable, Sendable {
  let sessionId: String
  let created: Bool
  let status: EnsureSessionStatus
  let paneCommand: String?
  let panePid: Int?
  let lastLines: [String]
}

struct SessionSummary: Codable, Equatable, Sendable {
  let sessionId: String
  let paneCommand: String?
  let isSbtProcess: Bool
  let promptReady: Bool
  let lastLines: [String]
}

struct ListSessionsResult: Codable, Equatable, Sendable {
  let sessions: [SessionSummary]
  let count: Int
}

struct DispatchRequest: Sendable {
  var sessionId: String = "sbt-main"
  var commandBatch: String
  var maxCaptureCount: Int = 5000
}

enum DispatchExitState: String, Codable, Sendable {
  case success
  case error
  case timeout
  case sessionMissing = "session_missing"
}

struct DispatchResult: Codable, Equatable, Sendable {
  let exitState: DispatchExitState
  let durationMs: Int
  let outputTail: [String]
}

struct LogsRequest: Sendable {
  var sessionId: String = "sbt-main"
  var maxCaptureCount: Int = 5000
}

struct LogsResult: Codable, Equatable, Sendable {
  let lines: [String]
}

struct StopRequest: Sendable {
  var sessionId: String = "sbt-main"
  var force: Bool = false
}

struct StopResult: Codable, Equatable, Sendable {
  let sessionId: String
  let hadSession: Bool
  let stopped: Bool
}

struct PaneInfo: Equatable, Sendable {
  let command: String?
  let pid: Int?
}

enum SessionServiceError: LocalizedError, Sendable {
  case invalidSessionId(String)
  case invalidPromptRegex(String)
  case commandFailed(command: ShellCommand, response: CommandResponse)

  var errorDescription: String? {
    switch self {
    case .invalidSessionId(let sessionId):
      return "Invalid sessionId: \(sessionId)"
    case .invalidPromptRegex(let pattern):
      return "Invalid prompt regex: \(pattern)"
    case .commandFailed(let command, let response):
      let stderr = response.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
      if stderr.isEmpty {
        return
          "Command failed (exit=\(response.exitCode)): \(command.executable) \(command.arguments.joined(separator: " "))"
      }
      return
        "Command failed (exit=\(response.exitCode)): \(command.executable) \(command.arguments.joined(separator: " ")) | stderr=\(stderr)"
    }
  }
}
