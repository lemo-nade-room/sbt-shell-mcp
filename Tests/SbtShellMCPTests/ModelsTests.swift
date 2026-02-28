import Testing

@testable import SbtShellMCP

@Test func invalidSessionId_errorDescriptionIncludesSessionId() {
  let error = SessionServiceError.invalidSessionId("bad id")
  #expect(error.errorDescription?.contains("bad id") == true)
}

@Test func invalidPromptRegex_errorDescriptionIncludesPattern() {
  let error = SessionServiceError.invalidPromptRegex("(")
  #expect(error.errorDescription?.contains("(") == true)
}

@Test func commandFailed_errorDescriptionIncludesCommandAndExitCode() {
  let command = ShellCommand(executable: "tmux", arguments: ["list-sessions"])
  let response = CommandResponse(exitCode: 2, stdout: "", stderr: "")
  let error = SessionServiceError.commandFailed(command: command, response: response)
  let description = error.errorDescription ?? ""

  #expect(description.contains("exit=2"))
  #expect(description.contains("tmux list-sessions"))
}

@Test func commandFailed_errorDescriptionIncludesTrimmedStderr() {
  let command = ShellCommand(executable: "tmux", arguments: ["capture-pane"])
  let response = CommandResponse(exitCode: 1, stdout: "", stderr: "  boom\n")
  let error = SessionServiceError.commandFailed(command: command, response: response)

  #expect(error.errorDescription?.contains("stderr=boom") == true)
}
