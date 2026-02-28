import Subprocess
import Testing

@testable import SbtShellMCP

@Test func exitCode_mapsExitedStatus() {
  #expect(SubprocessCommandRunner.exitCode(from: .exited(7)) == 7)
}

@Test func exitCode_mapsUnhandledExceptionStatus() {
  #expect(SubprocessCommandRunner.exitCode(from: .unhandledException(9)) == 9)
}

@Test func run_capturesStdoutStderrAndExitCode() async throws {
  let runner = SubprocessCommandRunner()
  let result = try await runner.run(
    ShellCommand(
      executable: "bash",
      arguments: [
        "-lc",
        "printf 'out'; printf 'err' 1>&2; exit 7",
      ]
    )
  )

  #expect(result.exitCode == 7)
  #expect(result.stdout == "out")
  #expect(result.stderr == "err")
}

@Test func run_reportsSuccessForZeroExitCode() async throws {
  let runner = SubprocessCommandRunner()
  let result = try await runner.run(
    ShellCommand(
      executable: "bash",
      arguments: [
        "-lc",
        "printf 'ok'",
      ]
    )
  )

  #expect(result.isSuccess)
  #expect(result.stdout == "ok")
}
