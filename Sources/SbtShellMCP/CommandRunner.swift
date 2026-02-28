import Foundation
import Subprocess

struct ShellCommand: Equatable, Sendable {
  let executable: String
  let arguments: [String]
}

struct CommandResponse: Equatable, Sendable {
  let exitCode: Int32
  let stdout: String
  let stderr: String

  var isSuccess: Bool {
    exitCode == 0
  }
}

protocol CommandRunning: Sendable {
  func run(_ command: ShellCommand) async throws -> CommandResponse
}

struct SubprocessCommandRunner: CommandRunning {
  private let captureLimit: Int

  init(captureLimit: Int = 1_000_000) {
    self.captureLimit = captureLimit
  }

  func run(_ command: ShellCommand) async throws -> CommandResponse {
    let result = try await Subprocess.run(
      .name(command.executable),
      arguments: Arguments(command.arguments),
      output: .string(limit: captureLimit),
      error: .string(limit: captureLimit)
    )

    return CommandResponse(
      exitCode: Self.exitCode(from: result.terminationStatus),
      stdout: result.standardOutput ?? "",
      stderr: result.standardError ?? ""
    )
  }

  static func exitCode(from status: TerminationStatus) -> Int32 {
    switch status {
    case .exited(let code):
      return Int32(code)
    case .unhandledException(let code):
      return Int32(code)
    }
  }
}
