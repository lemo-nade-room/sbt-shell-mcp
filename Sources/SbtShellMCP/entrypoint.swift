import ArgumentParser
import Subprocess

protocol SessionListingService: Sendable {
  func listSessions(tailLines: Int) async throws -> ListSessionsResult
}

extension SbtSessionService: SessionListingService {}

protocol MCPServing: Sendable {
  func runStdio() async throws
}

private actor CLIHookStore {
  typealias ServerFactory = @Sendable () -> any MCPServing
  typealias SessionServiceFactory = @Sendable () -> any SessionListingService
  typealias LineWriter = @Sendable (String) -> Void
  typealias AttachExecutor = @Sendable (String) async throws -> Bool

  private var serverFactory: ServerFactory = {
    SbtShellMCPServer()
  }
  private var sessionServiceFactory: SessionServiceFactory = {
    SbtSessionService()
  }
  private var lineWriter: LineWriter = { line in
    print(line)
  }
  private var attachExecutor: AttachExecutor = {
    name in
    let result = try await Subprocess.run(
      .name("tmux"),
      arguments: ["attach", "-t", name],
      input: FileDescriptorInput.standardInput,
      output: FileDescriptorOutput.standardOutput,
      error: FileDescriptorOutput.standardError
    )
    return result.terminationStatus.isSuccess
  }

  func makeServer() -> any MCPServing {
    serverFactory()
  }

  func makeSessionService() -> any SessionListingService {
    sessionServiceFactory()
  }

  func write(_ line: String) {
    lineWriter(line)
  }

  func executeAttach(name: String) async throws -> Bool {
    try await attachExecutor(name)
  }

  func setSessionListingHooks(
    sessionServiceFactory: @escaping SessionServiceFactory,
    lineWriter: @escaping LineWriter
  ) {
    self.sessionServiceFactory = sessionServiceFactory
    self.lineWriter = lineWriter
  }

  func setServerFactory(_ factory: @escaping ServerFactory) {
    serverFactory = factory
  }

  func resetServerFactory() {
    serverFactory = {
      SbtShellMCPServer()
    }
  }

  func resetSessionListingHooks() {
    sessionServiceFactory = {
      SbtSessionService()
    }
    lineWriter = { line in
      print(line)
    }
  }

  func setAttachExecutor(_ executor: @escaping AttachExecutor) {
    attachExecutor = executor
  }

  func resetAttachExecutor() {
    attachExecutor = {
      name in
      let result = try await Subprocess.run(
        .name("tmux"),
        arguments: ["attach", "-t", name],
        input: FileDescriptorInput.standardInput,
        output: FileDescriptorOutput.standardOutput,
        error: FileDescriptorOutput.standardError
      )
      return result.terminationStatus.isSuccess
    }
  }
}

fileprivate let cliHooks = CLIHookStore()

@main
struct SbtShellMCP: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "sbt-shell-mcp",
    abstract: "CLI to control warm sbt sessions over MCP via tmux",
    subcommands: [Serve.self, Ls.self, Attach.self],
    defaultSubcommand: Serve.self
  )
}

extension SbtShellMCP {
  struct Serve: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
      commandName: "serve",
      abstract: "Start MCP server over stdio"
    )

    mutating func run() async throws {
      let server = await cliHooks.makeServer()
      try await server.runStdio()
    }
  }

  struct Ls: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
      commandName: "ls",
      abstract: "Show running tmux sessions and sbt status"
    )

    @Option(name: [.short, .long], help: "Tail line count (1-40)")
    var tailLines: Int = 5

    func validate() throws {
      guard (1 ... 40).contains(tailLines) else {
        throw ValidationError("--tail-lines must be between 1 and 40")
      }
    }

    mutating func run() async throws {
      let service = await cliHooks.makeSessionService()
      let result = try await service.listSessions(tailLines: tailLines)

      if result.sessions.isEmpty {
        await cliHooks.write("No tmux sessions found")
        return
      }

      await cliHooks.write("session\tpane\tis_sbt\tprompt_ready\tattach")
      for session in result.sessions {
        let pane = session.paneCommand ?? "-"
        let isSbt = session.isSbtProcess ? "yes" : "no"
        let promptReady = session.promptReady ? "yes" : "no"
        await cliHooks.write(
          "\(session.sessionId)\t\(pane)\t\(isSbt)\t\(promptReady)\ttmux attach -t \(session.sessionId)"
        )
      }
    }
  }

  struct Attach: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
      commandName: "attach",
      abstract: "Attach to a tmux session"
    )

    @Argument(help: "tmux session name")
    var name: String

    mutating func run() async throws {
      guard try await cliHooks.executeAttach(name: name) else {
        throw ExitCode.failure
      }
    }
  }
}

extension SbtShellMCP.Ls {
  static func setTestingHooks(
    sessionServiceFactory: @escaping @Sendable () -> any SessionListingService,
    lineWriter: @escaping @Sendable (String) -> Void
  ) async {
    await cliHooks.setSessionListingHooks(
      sessionServiceFactory: sessionServiceFactory,
      lineWriter: lineWriter
    )
  }

  static func resetTestingHooks() async {
    await cliHooks.resetSessionListingHooks()
  }
}

extension SbtShellMCP.Serve {
  static func setTestingServerFactory(
    _ factory: @escaping @Sendable () -> any MCPServing
  ) async {
    await cliHooks.setServerFactory(factory)
  }

  static func resetTestingServerFactory() async {
    await cliHooks.resetServerFactory()
  }
}

extension SbtShellMCP.Attach {
  static func setTestingAttachExecutor(
    _ executor: @escaping @Sendable (String) async throws -> Bool
  ) async {
    await cliHooks.setAttachExecutor(executor)
  }

  static func resetTestingAttachExecutor() async {
    await cliHooks.resetAttachExecutor()
  }
}
